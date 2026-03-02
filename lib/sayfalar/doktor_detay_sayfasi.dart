import 'package:flutter/material.dart';
import '../servisler/veri_servisi.dart';
import '../servisler/kimlik_servisi.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DoktorDetaySayfasi extends StatefulWidget {
  final String doktorUid;

  const DoktorDetaySayfasi({super.key, required this.doktorUid});

  @override
  State<DoktorDetaySayfasi> createState() => _DoktorDetaySayfasiState();
}

class _DoktorDetaySayfasiState extends State<DoktorDetaySayfasi> {
  final VeriServisi _veriServisi = VeriServisi();
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  Map<String, dynamic>? _doktorBilgileri;
  bool _yukleniyor = true;
  
  // Talep durumu için cache
  Map<String, dynamic>? _talepDurumu;
  bool _talepYukleniyor = true;

  @override
  void initState() {
    super.initState();
    _doktorBilgileriniYukle();
    _talepDurumuYukle();
  }

  Future<void> _doktorBilgileriniYukle() async {
    final bilgiler = await _veriServisi.doktorBilgileriniGetir(widget.doktorUid);
    if (mounted) {
      setState(() {
        _doktorBilgileri = bilgiler;
        _yukleniyor = false;
      });
    }
  }
  
  Future<void> _talepDurumuYukle() async {
    final uid = _kimlikServisi.mevcutKullanici?.uid;
    if (uid == null) {
      setState(() {
        _talepYukleniyor = false;
      });
      return;
    }
    
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('doktorTalepleri')
          .where('hastaUid', isEqualTo: uid)
          .where('doktorUid', isEqualTo: widget.doktorUid)
          .get();
      
      if (mounted) {
        setState(() {
          if (snapshot.docs.isNotEmpty) {
            _talepDurumu = snapshot.docs.first.data();
          } else {
            _talepDurumu = null;
          }
          _talepYukleniyor = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _talepYukleniyor = false;
        });
      }
    }
  }

  Future<void> _talepGonder() async {
    final hastaUid = _kimlikServisi.mevcutKullanici?.uid;
    if (hastaUid == null) {
      _mesajGoster('Giriş yapmanız gerekiyor', hata: true);
      return;
    }

    // Not alanı için dialog göster
    final notController = TextEditingController();
    
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Doktora Talep Gönder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kronik hastalıklarınız, alçi durumunuz ve doktorun bilmesi gereken önemli bilgileri aşağıya yazın:',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Örn: Diyabet, hipertansiyon, kalp hastalığı...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: anaRenk, width: 2),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: anaRenk),
              child: const Text('Gönder', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );

    if (onay != true) {
      notController.dispose();
      return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => Center(child: CircularProgressIndicator(color: anaRenk)),
      );

      await _veriServisi.doktorTalebiGonder(
        hastaUid, 
        widget.doktorUid,
        not: notController.text.trim(),
      );

      notController.dispose();

      if (mounted) {
        Navigator.pop(context); // Dialog'u kapat
        _mesajGoster('✅ Talep başarıyla gönderildi!');
        _talepDurumuYukle(); // Talep durumunu yenile
      }
    } catch (e) {
      notController.dispose();
      if (mounted) {
        Navigator.pop(context); // Dialog'u kapat
        _mesajGoster(e.toString().replaceAll('Exception: ', ''), hata: true);
      }
    }
  }

  void _mesajGoster(String mesaj, {bool hata = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: hata ? Colors.red[700] : Colors.green[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_yukleniyor) {
      return Scaffold(
        appBar: AppBar(title: const Text('Doktor Profili')),
        body: Center(child: CircularProgressIndicator(color: anaRenk)),
      );
    }

    if (_doktorBilgileri == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Doktor Profili')),
        body: const Center(child: Text('Doktor bilgileri bulunamadı')),
      );
    }

    final ad = _doktorBilgileri!['ad'] ?? 'İsimsiz';
    final soyad = _doktorBilgileri!['soyad'] ?? '';
    final unvan = _doktorBilgileri!['unvan'] ?? 'Dr.';
    final uzmanlik = _doktorBilgileri!['uzmanlik'] ?? ''; // Tek alan
    final diplomaNo = _doktorBilgileri!['diplomaNo'] ?? '';
    final telefon = _doktorBilgileri!['telefon'] ?? '';
    final eposta = _doktorBilgileri!['eposta'] ?? '';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [anaRenk, anaRenk.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Text(
                            ad.isNotEmpty ? ad[0].toUpperCase() : 'D',
                            style: TextStyle(
                              color: anaRenk,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '$unvan $ad $soyad',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // İçerik
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Uzmanlık Alanı
                  if (uzmanlik.isNotEmpty) ...[
                    const Text(
                      'Uzmanlık Alanı',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [anaRenk.withOpacity(0.1), anaRenk.withOpacity(0.05)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: anaRenk.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.medical_services, size: 20, color: anaRenk),
                          const SizedBox(width: 8),
                          Text(
                            uzmanlik,
                            style: TextStyle(
                              color: anaRenk,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Hakkımda Bölümü
                  if (_doktorBilgileri!['hakkimda'] != null && 
                      _doktorBilgileri!['hakkimda'].toString().trim().isNotEmpty) ...[
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info_outline, color: anaRenk),
                                const SizedBox(width: 8),
                                const Text(
                                  'Hakkımda',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _doktorBilgileri!['hakkimda'],
                              style: const TextStyle(fontSize: 14, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Bilgiler Kartı
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'İletişim Bilgileri',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          _bilgiSatiri(Icons.badge, 'Diploma No', diplomaNo),
                          if (telefon.isNotEmpty) _bilgiSatiri(Icons.phone, 'Telefon', telefon),
                          if (eposta.isNotEmpty) _bilgiSatiri(Icons.email, 'E-posta', eposta),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Talep durumu - StreamBuilder yerine state kullan
                  _talepYukleniyor
                      ? Center(child: CircularProgressIndicator(color: anaRenk))
                      : _talepDurumuWidget(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bilgiSatiri(IconData ikon, String baslik, String deger) {
    if (deger.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(ikon, size: 20, color: anaRenk),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                Text(
                  deger,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _talepDurumuWidget() {
    if (_talepDurumu == null) {
      // Talep yok - Talep gönder butonu göster
      return _talepGonderButonu();
    }

    final durum = _talepDurumu!['durum'] ?? 'beklemede';
    final redNotu = _talepDurumu!['redNotu'];

    if (durum == 'beklemede') {
      return _durumKarti(
        'Talep Beklemede',
        'Doktor talebinizi inceliyor...',
        Icons.hourglass_empty,
        Colors.orange,
      );
    } else if (durum == 'onaylandi') {
      return _durumKarti(
        'Talep Onaylandı',
        'Doktor sizi hasta olarak kabul etti!',
        Icons.check_circle,
        Colors.green,
      );
    } else if (durum == 'reddedildi') {
      return Column(
        children: [
          _durumKarti(
            'Talep Reddedildi',
            redNotu ?? 'Doktor talebinizi reddetti.',
            Icons.cancel,
            Colors.red,
          ),
          const SizedBox(height: 16),
          _talepGonderButonu(tekrarGonder: true),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _talepGonderButonu({bool tekrarGonder = false}) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _talepGonder,
        icon: const Icon(Icons.person_add),
        label: Text(
          tekrarGonder ? 'Tekrar Talep Gönder' : 'Doktoruma Talep Gönder',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: anaRenk,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _durumKarti(String baslik, String aciklama, IconData ikon, Color renk) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: renk.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: renk.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(ikon, color: renk, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  baslik,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: renk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  aciklama,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
