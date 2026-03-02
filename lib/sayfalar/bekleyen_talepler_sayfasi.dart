import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/veri_servisi.dart';
import '../servisler/kimlik_servisi.dart';

class BekleyenTaleplerSayfasi extends StatefulWidget {
  const BekleyenTaleplerSayfasi({super.key});

  @override
  State<BekleyenTaleplerSayfasi> createState() => _BekleyenTaleplerSayfasiState();
}

class _BekleyenTaleplerSayfasiState extends State<BekleyenTaleplerSayfasi> {
  final VeriServisi _veriServisi = VeriServisi();
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);

  Future<void> _talebiOnayla(String talepId, String hastaUid) async {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid;
    if (doktorUid == null) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => Center(child: CircularProgressIndicator(color: anaRenk)),
      );

      await _veriServisi.talebiOnayla(talepId, doktorUid, hastaUid);

      if (mounted) {
        Navigator.pop(context); // Dialog'u kapat
        _mesajGoster('✅ Hasta başarıyla kabul edildi!');
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _mesajGoster('Hata: ${e.toString()}', hata: true);
      }
    }
  }

  Future<void> _talebiReddet(String talepId) async {
    final notKontrolcusu = TextEditingController();
    
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Talebi Reddet'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Hastaya gönderilecek red notunu yazın:'),
            const SizedBox(height: 12),
            TextField(
              controller: notKontrolcusu,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Örn: Kardiyoloji uzmanına başvurmanızı öneririm...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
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
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reddet'),
          ),
        ],
      ),
    );

    if (onay == true && mounted) {
      final redNotu = notKontrolcusu.text.trim();
      if (redNotu.isEmpty) {
        _mesajGoster('Lütfen bir red notu yazın', hata: true);
        return;
      }

      try {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (c) => Center(child: CircularProgressIndicator(color: anaRenk)),
        );

        await _veriServisi.talebiReddet(talepId, redNotu);

        if (mounted) {
          Navigator.pop(context); // Dialog'u kapat
          _mesajGoster('Talep reddedildi ve hasta bilgilendirildi');
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context);
          _mesajGoster('Hata: ${e.toString()}', hata: true);
        }
      }
    }
    
    notKontrolcusu.dispose();
  }

  Future<void> _hastaProfiliGoster(String hastaUid) async {
    final hastaBilgileri = await _veriServisi.hastaBilgileriniGetir(hastaUid);
    
    if (!mounted || hastaBilgileri == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hasta Profili'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _profilBilgi('Ad Soyad', '${hastaBilgileri['ad']} ${hastaBilgileri['soyad']}'),
              _profilBilgi('TC Kimlik No', hastaBilgileri['tcNo'] ?? ''),
              _profilBilgi('Telefon', hastaBilgileri['telefon'] ?? ''),
              _profilBilgi('E-posta', hastaBilgileri['eposta'] ?? ''),
              _profilBilgi('Doğum Tarihi', hastaBilgileri['dogumTarihi'] ?? ''),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  Widget _profilBilgi(String baslik, String deger) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            baslik,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            deger.isEmpty ? '-' : deger,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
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
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bekleyen Talepler'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Doktor Yönlendirmeleri
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('yonlendirmeler')
                  .where('aliciDoktorUid', isEqualTo: doktorUid)
                  .where('durum', isEqualTo: 'beklemede')
                  .snapshots(),
              builder: (context, yonlendirmeSnapshot) {
                if (yonlendirmeSnapshot.hasData && yonlendirmeSnapshot.data!.docs.isNotEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Doktor Yönlendirmeleri',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: anaRenk,
                          ),
                        ),
                      ),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: yonlendirmeSnapshot.data!.docs.length,
                        itemBuilder: (context, index) {
                          final doc = yonlendirmeSnapshot.data!.docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          return _yonlendirmeKarti(doc.id, data);
                        },
                      ),
                    ],
                  );
                }
                return const SizedBox.shrink();
              },
            ),

            // Hasta Talepleri
            StreamBuilder<QuerySnapshot>(
              stream: _veriServisi.bekleyenTalepleriGetir(doktorUid),
              builder: (context, snapshot) {
                print('🔵 Bekleyen talepler yükleniyor...'); // DEBUG
                print('🔵 Doktor UID: $doktorUid'); // DEBUG
                
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: anaRenk));
                }
                
                if (snapshot.hasError) {
                  print('❌ Bekleyen talepler hatası: ${snapshot.error}'); // DEBUG
                  return Center(
                    child: Text('Hata: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData) {
                  print('⚠️ Snapshot boş'); // DEBUG
                  return _bosListeGoster();
                }
                
                // Client-side filtreleme: sadece beklemede olanlar
                final bekleyenTalepler = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return data['durum'] == 'beklemede';
                }).toList();
                
                print('✅ Bulunan toplam talep: ${snapshot.data!.docs.length}'); // DEBUG
                print('✅ Beklemede olan talep: ${bekleyenTalepler.length}'); // DEBUG
                
                if (bekleyenTalepler.isEmpty) {
                  print('⚠️ Bekleyen talep bulunamadı'); // DEBUG
                  return _bosListeGoster();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Hasta Talepleri',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: anaRenk,
                        ),
                      ),
                    ),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: bekleyenTalepler.length,
                      itemBuilder: (context, index) {
                        final doc = bekleyenTalepler[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final hastaUid = data['hastaUid'] ?? '';
                        final hastaNotu = data['hastaNotu'] ?? ''; // Kronik hastalıklar
                        final talepId = doc.id;
                        
                        print('🔵 Talep $index: hastaUid=$hastaUid, hastaNotu=$hastaNotu'); // DEBUG

                        return FutureBuilder<Map<String, dynamic>?>(
                          future: _veriServisi.hastaBilgileriniGetir(hastaUid),
                          builder: (context, hastaSnapshot) {
                            if (!hastaSnapshot.hasData) {
                              return const SizedBox.shrink();
                            }

                            final hastaBilgileri = hastaSnapshot.data!;
                            return _talepKarti(talepId, hastaUid, hastaBilgileri, hastaNotu);
                          },
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _yonlendirmeKarti(String yonlendirmeId, Map<String, dynamic> data) {
    final hastaUid = data['hastaUid'] ?? '';
    final gonderenDoktorUid = data['gonderenDoktorUid'] ?? '';
    final uzmanlik = data['uzmanlik'] ?? '';
    final not = data['not'] ?? '';

    return FutureBuilder<List<Map<String, dynamic>?>>(
      future: Future.wait([
        _veriServisi.hastaBilgileriniGetir(hastaUid),
        FirebaseFirestore.instance.collection('kullanicilar').doc(gonderenDoktorUid).get().then((doc) => doc.data()),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final hastaBilgileri = snapshot.data![0] ?? {};
        final doktorBilgileri = snapshot.data![1] ?? {};

        final hastaAd = hastaBilgileri['ad'] ?? 'İsimsiz';
        final hastaSoyad = hastaBilgileri['soyad'] ?? '';
        final doktorUnvan = doktorBilgileri['unvan'] ?? 'Dr.';
        final doktorAd = doktorBilgileri['ad'] ?? '';
        final doktorSoyad = doktorBilgileri['soyad'] ?? '';

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.orange.shade200, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Yönlendirme başlığı
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.send, size: 16, color: Colors.orange.shade700),
                      const SizedBox(width: 6),
                      Text(
                        'DOKTOR YÖNLENDİRMESİ',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Hasta bilgisi
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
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
                          hastaAd.isNotEmpty ? hastaAd[0].toUpperCase() : 'H',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$hastaAd $hastaSoyad',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Uzmanlık: $uzmanlik',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Gönderen doktor bilgisi
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person, size: 16, color: Colors.blue.shade700),
                          const SizedBox(width: 6),
                          Text(
                            'Gönderen Doktor:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$doktorUnvan $doktorAd $doktorSoyad',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ],
                  ),
                ),

                // Yönlendirme notu
                if (not.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.note, size: 16, color: Colors.green.shade700),
                            const SizedBox(width: 6),
                            Text(
                              'Yönlendirme Notu:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          not,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),

                // Butonlar
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _yonlendirmeyiKabulEt(yonlendirmeId, hastaUid),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Kabul Et'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _yonlendirmeyiReddet(yonlendirmeId),
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Reddet'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _yonlendirmeyiKabulEt(String yonlendirmeId, String hastaUid) async {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid;
    if (doktorUid == null) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => Center(child: CircularProgressIndicator(color: anaRenk)),
      );

      print('🔵 Yönlendirme kabul ediliyor...');
      print('🔵 Doktor UID: $doktorUid');
      print('🔵 Hasta UID: $hastaUid');

      // Yönlendirmeyi kabul et
      await FirebaseFirestore.instance
          .collection('yonlendirmeler')
          .doc(yonlendirmeId)
          .update({'durum': 'kabul'});
      
      print('✅ Yönlendirme durumu güncellendi');

      // Doktora hastayı ekle
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(doktorUid)
          .set({
        'hastalar': FieldValue.arrayUnion([hastaUid])
      }, SetOptions(merge: true));
      
      print('✅ Doktorun hastalar listesi güncellendi');

      // Hastaya doktoru ekle
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(hastaUid)
          .set({
        'doktorlarim': FieldValue.arrayUnion([doktorUid])
      }, SetOptions(merge: true));
      
      print('✅ Hastanın doktorlarim listesi güncellendi');

      if (mounted) {
        Navigator.pop(context); // Dialog'u kapat
        _mesajGoster('✅ Yönlendirme kabul edildi ve hasta listenize eklendi!');
      }
    } catch (e, stackTrace) {
      print('❌ Yönlendirme kabul hatası: $e');
      print('❌ Stack trace: $stackTrace');
      if (mounted) {
        Navigator.pop(context);
        _mesajGoster('Hata: ${e.toString()}', hata: true);
      }
    }
  }

  Future<void> _yonlendirmeyiReddet(String yonlendirmeId) async {
    try {
      await FirebaseFirestore.instance
          .collection('yonlendirmeler')
          .doc(yonlendirmeId)
          .update({'durum': 'red'});

      if (mounted) {
        _mesajGoster('Yönlendirme reddedildi');
      }
    } catch (e) {
      if (mounted) {
        _mesajGoster('Hata: ${e.toString()}', hata: true);
      }
    }
  }


  Widget _talepKarti(String talepId, String hastaUid, Map<String, dynamic> hastaBilgileri, String hastaNotu) {
    final ad = hastaBilgileri['ad'] ?? 'İsimsiz';
    final soyad = hastaBilgileri['soyad'] ?? '';
    final dogumTarihi = hastaBilgileri['dogumTarihi'] ?? '';
    final telefon = hastaBilgileri['telefon'] ?? '';

    // Yaş hesaplama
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

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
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
                // Avatar
                Container(
                  width: 50,
                  height: 50,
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
                      ad.isNotEmpty ? ad[0].toUpperCase() : 'H',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                
                // Bilgiler
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$ad $soyad',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        yas > 0 ? '$yas Yaşında' : 'Yaş bilgisi yok',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      if (telefon.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          telefon,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            // Hasta notu (kronik hastalıklar)
            if (hastaNotu.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                        const SizedBox(width: 6),
                        Text(
                          'Hasta Notu:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hastaNotu,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Hasta hakkımda bilgisi
            if (hastaBilgileri['hakkimda'] != null && hastaBilgileri['hakkimda'].toString().trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.person_outline, size: 16, color: Colors.green.shade700),
                        const SizedBox(width: 6),
                        Text(
                          'Hasta Hakkında:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hastaBilgileri['hakkimda'],
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),

            // Butonlar
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _hastaProfiliGoster(hastaUid),
                    icon: const Icon(Icons.person, size: 18),
                    label: const Text('Profili Gör'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: anaRenk,
                      side: BorderSide(color: anaRenk),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _talebiOnayla(talepId, hastaUid),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Kabul Et'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _talebiReddet(talepId),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Reddet'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bosListeGoster() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Bekleyen talep bulunmuyor',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Hastalardan talep geldiğinde burada görüntülenecektir',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
