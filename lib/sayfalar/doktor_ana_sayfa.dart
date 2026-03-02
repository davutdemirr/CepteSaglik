import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/veri_servisi.dart';
import 'giris_sayfasi.dart';
import 'doktor_hasta_detay_sayfasi.dart';
import 'bekleyen_talepler_sayfasi.dart';
import 'ayarlar_sayfasi.dart';
import 'son_hastalar_sayfasi.dart';
import 'doktor_takvim_sayfasi.dart';
import 'doktor_randevular_sayfasi.dart';
import 'profil_sayfasi.dart';

class DoktorAnaSayfa extends StatefulWidget {
  const DoktorAnaSayfa({super.key});

  @override
  State<DoktorAnaSayfa> createState() => _DoktorAnaSayfaState();
}

class _DoktorAnaSayfaState extends State<DoktorAnaSayfa> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final VeriServisi _veriServisi = VeriServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  String _doktorAdi = "Doktor";
  bool _yukleniyor = true;
  int _bekleyenTalepSayisi = 0;
  bool _taleplerYukleniyor = true;
  bool _sadeceonemliHastalar = false; // Önemli hasta filtresi

  @override
  void initState() {
    super.initState();
    _doktorBilgileriniYukle();
    _bekleyenTalepleriYukle();
  }

  Future<void> _doktorBilgileriniYukle() async {
    try {
      final uid = _kimlikServisi.mevcutKullanici?.uid;
      if (uid != null) {
        final bilgiler = await _kimlikServisi.kullaniciBilgileriniGetir(uid);
        if (bilgiler != null && mounted) {
          setState(() {
            _doktorAdi = "Dr. ${bilgiler['ad'] ?? ''} ${bilgiler['soyad'] ?? ''}".trim();
            if (_doktorAdi == "Dr.") _doktorAdi = "Doktor";
            _yukleniyor = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _yukleniyor = false);
      }
    }
  }
  
  Future<void> _bekleyenTalepleriYukle() async {
    try {
      final uid = _kimlikServisi.mevcutKullanici?.uid;
      if (uid != null) {
        // Hasta taleplerini say
        final talepSnapshot = await FirebaseFirestore.instance
            .collection('doktorTalepleri')
            .where('doktorUid', isEqualTo: uid)
            .get();
        
        // Client-side filtreleme: sadece beklemede olanları say
        final bekleyenTalepSayisi = talepSnapshot.docs.where((doc) {
          final data = doc.data();
          return data['durum'] == 'beklemede';
        }).length;
        
        // Yönlendirmeleri say
        final yonlendirmeSnapshot = await FirebaseFirestore.instance
            .collection('yonlendirmeler')
            .where('aliciDoktorUid', isEqualTo: uid)
            .where('durum', isEqualTo: 'beklemede')
            .get();
        
        final yonlendirmeSayisi = yonlendirmeSnapshot.docs.length;
        
        if (mounted) {
          setState(() {
            _bekleyenTalepSayisi = bekleyenTalepSayisi + yonlendirmeSayisi;
            _taleplerYukleniyor = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _taleplerYukleniyor = false);
      }
    }
  }

  Future<void> _cikisYap() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Çıkış Yap"),
        content: const Text("Çıkış yapmak istediğinizden emin misiniz?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("İptal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("Çıkış Yap", style: TextStyle(color: anaRenk)),
          ),
        ],
      ),
    );

    if (onay == true && mounted) {
      // SharedPreferences'ı temizle
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('beniHatirla');
      await prefs.remove('eposta');
      await prefs.remove('rol');
      
      // Firebase'den çıkış yap
      await _kimlikServisi.cikisYap();
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (c) => const GirisSayfasi()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _yukleniyor 
            ? const Text("Yükleniyor...")
            : Text(_doktorAdi),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'Profilim',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const ProfilSayfasi()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Çıkış Yap',
            onPressed: _cikisYap,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. ÖZET KARTLAR
            Row(
              children: [
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _veriServisi.doktorunKabulEdilmisHastalariniGetir(_kimlikServisi.mevcutKullanici?.uid ?? ''),
                    builder: (context, snapshot) {
                      int toplamHasta = snapshot.hasData ? snapshot.data!.docs.length : 0;
                      return _ozetKart("Hastalarım", "$toplamHasta", renkliMi: true);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (c) => const BekleyenTaleplerSayfasi()));
                      // Sayfadan dönünce talepleri yenile
                      _bekleyenTalepleriYukle();
                    },
                    child: _ozetKart(
                      "Bekleyen Talepler", 
                      "$_bekleyenTalepSayisi", 
                      renkliMi: false, 
                      vurguMu: _bekleyenTalepSayisi > 0,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // 2. ARAMA VE LİSTE
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Hasta Listesi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                FilterChip(
                  label: Text(_sadeceonemliHastalar ? "Tüm Hastalar" : "Sadece Önemli"),
                  selected: _sadeceonemliHastalar,
                  onSelected: (value) {
                    setState(() {
                      _sadeceonemliHastalar = value;
                    });
                  },
                  selectedColor: anaRenk.withOpacity(0.2),
                  checkmarkColor: anaRenk,
                  labelStyle: TextStyle(
                    color: _sadeceonemliHastalar ? anaRenk : Colors.grey[700],
                    fontWeight: _sadeceonemliHastalar ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              decoration: InputDecoration(
                hintText: "Hasta adı ile arayın...",
                prefixIcon: const Icon(Icons.search),
                fillColor: Colors.white,
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              ),
            ),
            
            const SizedBox(height: 15),

            // 3. HASTA LİSTESİ (Sadece Kabul Edilmiş Hastalar)
            StreamBuilder<QuerySnapshot>(
              stream: _veriServisi.doktorunKabulEdilmisHastalariniGetir(_kimlikServisi.mevcutKullanici?.uid ?? ''),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: CircularProgressIndicator(color: anaRenk),
                  ));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text("Henüz hasta kaydı bulunmuyor.",
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  );
                }

                final doktorUid = _kimlikServisi.mevcutKullanici?.uid ?? '';
                final hastalar = snapshot.data!.docs;

                return Column(
                  children: hastalar.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final ad = data['ad'] ?? 'İsimsiz';
                    final soyad = data['soyad'] ?? '';
                    final dogumTarihi = data['dogumTarihi'] ?? '';
                    final hastaUid = doc.id;
                    
                    // Yaş hesaplama (basit)
                    int yas = 0;
                    if (dogumTarihi.isNotEmpty) {
                      try {
                        final parts = dogumTarihi.split('/');
                        if (parts.length == 3) {
                          final yil = int.parse(parts[2]);
                          yas = DateTime.now().year - yil;
                        }
                      } catch (e) {
                        yas = 0;
                      }
                    }

                    return FutureBuilder<bool>(
                      future: _veriServisi.hastaOnemliMi(doktorUid, hastaUid),
                      builder: (context, onemliSnapshot) {
                        final onemli = onemliSnapshot.data ?? false;
                        
                        // Filtre: Sadece önemli hastalar seçiliyse ve hasta önemli değilse gösterme
                        if (_sadeceonemliHastalar && !onemli) {
                          return const SizedBox.shrink();
                        }

                        return _hastaKarti(
                          "$ad $soyad",
                          yas > 0 ? yas : null,
                          "Kronik Hasta",
                          riskli: false,
                          hastaUid: hastaUid,
                          onemli: onemli,
                        );
                      },
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
      // Alt Navigasyon
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: anaRenk,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const DoktorTakvimSayfasi()));
          } else if (index == 2) {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const DoktorRandevularSayfasi()));
          } else if (index == 3) {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const AyarlarSayfasi()));
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Ana Sayfa"),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: "Takvim"),
          BottomNavigationBarItem(icon: Icon(Icons.event_note), label: "Randevular"),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Ayarlar"),
        ],
      ),
    );
  }

  Widget _ozetKart(String baslik, String sayi, {required bool renkliMi, bool vurguMu = false}) {
    return Container(
      height: 100,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: renkliMi ? anaRenk : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: renkliMi ? null : Border.all(color: vurguMu ? Colors.orange : Colors.grey.shade300, width: vurguMu ? 2 : 1),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(baslik, style: TextStyle(color: renkliMi ? Colors.white : Colors.black87, fontSize: 13)),
          const SizedBox(height: 5),
          Row(
            children: [
              Text(sayi, style: TextStyle(color: renkliMi ? Colors.white : (vurguMu ? Colors.orange : anaRenk), fontSize: 24, fontWeight: FontWeight.bold)),
              if (vurguMu && sayi != "0") ...[
                const SizedBox(width: 8),
                const Icon(Icons.notifications_active, color: Colors.orange, size: 20),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _hastaKarti(String ad, int? yas, String tani, {required bool riskli, required String hastaUid, bool onemli = false}) {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid ?? '';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (c) => DoktorHastaDetaySayfasi(hastaAdi: ad, hastaUid: hastaUid)));
        },
        leading: CircleAvatar(
          backgroundColor: Colors.grey[200],
          child: Text(ad.isNotEmpty ? ad[0] : '?', style: TextStyle(color: anaRenk, fontWeight: FontWeight.bold)),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(ad, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            IconButton(
              icon: Icon(
                onemli ? Icons.star : Icons.star_border,
                color: onemli ? Colors.amber : Colors.grey,
              ),
              onPressed: () async {
                await _veriServisi.hastayiOnemliIsaretle(
                  doktorUid,
                  hastaUid,
                  !onemli,
                );
                setState(() {}); // Refresh UI
              },
            ),
          ],
        ),
        subtitle: Text(yas != null ? "$yas Yaşında • $tani" : tani),
        trailing: riskli 
          ? const Icon(Icons.warning_amber_rounded, color: Colors.red) 
          : const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      ),
    );
  }
}