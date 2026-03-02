import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/veri_servisi.dart';
import '../servisler/kimlik_servisi.dart';
import 'doktor_detay_sayfasi.dart';

class DoktorListesiSayfasi extends StatefulWidget {
  const DoktorListesiSayfasi({super.key});

  @override
  State<DoktorListesiSayfasi> createState() => _DoktorListesiSayfasiState();
}

class _DoktorListesiSayfasiState extends State<DoktorListesiSayfasi> {
  final VeriServisi _veriServisi = VeriServisi();
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  final TextEditingController _aramaKontrolcusu = TextEditingController();
  String _aramaMetni = '';
  String? _secilenUzmanlik;
  
  List<DocumentSnapshot> _tumDoktorlar = [];
  bool _yukleniyor = true;

  final List<String> _uzmanlikAlanlari = [
    'Tümü',
    'Kardiyoloji',
    'Nöroloji',
    'Ortopedi',
    'Dahiliye',
    'Pediatri',
    'Göz Hastalıkları',
    'KBB',
    'Dermatoloji',
    'Psikiyatri',
    'Üroloji',
    'Kadın Hastalıkları',
    'Genel Cerrahi',
  ];

  @override
  void initState() {
    super.initState();
    _doktorlariYukle();
  }

  Future<void> _doktorlariYukle() async {
    setState(() {
      _yukleniyor = true;
    });
    
    try {
      print('🔵 Doktorlar yükleniyor...'); // DEBUG
      
      final snapshot = await FirebaseFirestore.instance
          .collection('kullanicilar')
          .where('rol', isEqualTo: 'doktor')
          .get();
      
      print('✅ Bulunan doktor sayısı: ${snapshot.docs.length}'); // DEBUG
      
      if (snapshot.docs.isNotEmpty) {
        // İlk doktorun verilerini yazdır
        final ilkDoktor = snapshot.docs.first.data();
        print('🔵 İlk doktor verisi: $ilkDoktor'); // DEBUG
        print('🔵 İlk doktor unvan: ${ilkDoktor['unvan']}'); // DEBUG
        print('🔵 İlk doktor uzmanlik: ${ilkDoktor['uzmanlik']}'); // DEBUG
        print('🔵 İlk doktor uzmanlikAlanlari: ${ilkDoktor['uzmanlikAlanlari']}'); // DEBUG
      } else {
        print('⚠️ Hiç doktor bulunamadı!'); // DEBUG
      }
      
      if (mounted) {
        setState(() {
          _tumDoktorlar = snapshot.docs;
          _yukleniyor = false;
        });
      }
    } catch (e) {
      print('❌ Doktor yükleme hatası: $e'); // DEBUG
      print('❌ Hata detayı: ${e.runtimeType}'); // DEBUG
      if (mounted) {
        setState(() {
          _yukleniyor = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Doktorlar yüklenemedi: ${e.toString()}'),
            backgroundColor: Colors.red[700],
            action: SnackBarAction(
              label: 'Tekrar Dene',
              textColor: Colors.white,
              onPressed: _doktorlariYukle,
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _aramaKontrolcusu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Doktor Bul'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Arama ve Filtre Bölümü
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                // Arama Çubuğu
                TextField(
                  controller: _aramaKontrolcusu,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Doktor adı veya uzmanlık alanı ara...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: Icon(Icons.search, color: anaRenk),
                    suffixIcon: _aramaMetni.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _aramaKontrolcusu.clear();
                                _aramaMetni = '';
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: anaRenk, width: 2),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _aramaMetni = value;
                    });
                  },
                ),
                const SizedBox(height: 12),
                
                // Uzmanlık Filtresi
                SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _uzmanlikAlanlari.length,
                    itemBuilder: (context, index) {
                      final uzmanlik = _uzmanlikAlanlari[index];
                      final seciliMi = _secilenUzmanlik == uzmanlik || 
                                      (_secilenUzmanlik == null && uzmanlik == 'Tümü');
                      
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(uzmanlik),
                          selected: seciliMi,
                          onSelected: (selected) {
                            setState(() {
                              _secilenUzmanlik = uzmanlik == 'Tümü' ? null : uzmanlik;
                            });
                          },
                          selectedColor: anaRenk.withOpacity(0.2),
                          checkmarkColor: anaRenk,
                          labelStyle: TextStyle(
                            color: seciliMi ? anaRenk : Colors.grey[700],
                            fontWeight: seciliMi ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Doktor Listesi
          Expanded(
            child: _yukleniyor
                ? Center(child: CircularProgressIndicator(color: anaRenk))
                : _doktorListesiOlustur(),
          ),
        ],
      ),
    );
  }

  Widget _doktorListesiOlustur() {
    if (_tumDoktorlar.isEmpty) {
      return _bosListeGoster();
    }

    // Client-side filtreleme
    var filtrelenmisDoktorlar = _tumDoktorlar.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final ad = (data['ad'] ?? '').toString().toLowerCase();
      final soyad = (data['soyad'] ?? '').toString().toLowerCase();
      
      // Backward compatibility: yeni uzmanlik veya eski uzmanlikAlanlari
      final uzmanlik = data['uzmanlik'] ?? ''; // Yeni format
      final uzmanlikAlanlari = data['uzmanlikAlanlari'] as List<dynamic>?; // Eski format
      
      // Arama filtresi
      if (_aramaMetni.isNotEmpty) {
        final aramaKucuk = _aramaMetni.toLowerCase();
        bool adEslesti = ad.contains(aramaKucuk) || soyad.contains(aramaKucuk);
        bool uzmanlikEslesti = false;
        
        // Yeni format kontrolü
        if (uzmanlik.toString().toLowerCase().contains(aramaKucuk)) {
          uzmanlikEslesti = true;
        }
        
        // Eski format kontrolü
        if (!uzmanlikEslesti && uzmanlikAlanlari != null) {
          uzmanlikEslesti = uzmanlikAlanlari.any(
            (u) => u.toString().toLowerCase().contains(aramaKucuk)
          );
        }
        
        if (!adEslesti && !uzmanlikEslesti) return false;
      }
      
      // Uzmanlık filtresi
      if (_secilenUzmanlik != null) {
        // Yeni format kontrolü
        if (uzmanlik == _secilenUzmanlik) {
          return true;
        }
        // Eski format kontrolü
        if (uzmanlikAlanlari != null && uzmanlikAlanlari.contains(_secilenUzmanlik)) {
          return true;
        }
        return false;
      }
      
      return true;
    }).toList();

    if (filtrelenmisDoktorlar.isEmpty) {
      return _bosListeGoster(aramaYapildi: true);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filtrelenmisDoktorlar.length,
      itemBuilder: (context, index) {
        final doc = filtrelenmisDoktorlar[index];
        final data = doc.data() as Map<String, dynamic>;
        return _doktorKarti(doc.id, data);
      },
    );
  }

  Widget _doktorKarti(String doktorUid, Map<String, dynamic> data) {
    final ad = data['ad'] ?? 'İsimsiz';
    final soyad = data['soyad'] ?? '';
    final unvan = data['unvan'] ?? 'Dr.';
    
    // Backward compatibility: yeni uzmanlik veya eski uzmanlikAlanlari
    final uzmanlik = data['uzmanlik'] ?? '';
    final uzmanlikAlanlari = data['uzmanlikAlanlari'] as List<dynamic>?;
    final uzmanlikGoster = uzmanlik.isNotEmpty 
        ? uzmanlik 
        : (uzmanlikAlanlari != null && uzmanlikAlanlari.isNotEmpty 
            ? uzmanlikAlanlari.first.toString() 
            : '');
    
    final diplomaNo = data['diplomaNo'] ?? '';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (c) => DoktorDetaySayfasi(doktorUid: doktorUid),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [anaRenk, anaRenk.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    ad.isNotEmpty ? ad[0].toUpperCase() : 'D',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              
              // Bilgiler
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$unvan $ad $soyad',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (uzmanlikGoster.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: anaRenk.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          uzmanlikGoster,
                          style: TextStyle(
                            fontSize: 12,
                            color: anaRenk,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    if (diplomaNo.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Diploma No: $diplomaNo',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              
              // Ok İkonu
              Icon(Icons.arrow_forward_ios, size: 16, color: anaRenk),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bosListeGoster({bool aramaYapildi = false}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              aramaYapildi ? Icons.search_off : Icons.medical_services_outlined,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              aramaYapildi 
                  ? 'Aradığınız kriterlere uygun doktor bulunamadı'
                  : 'Henüz kayıtlı doktor bulunmuyor',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            if (aramaYapildi) ...[
              const SizedBox(height: 8),
              Text(
                'Farklı arama kriterleri deneyebilirsiniz',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[500],
                ),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _doktorlariYukle,
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: const Text('Yenile', style: TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: anaRenk,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
