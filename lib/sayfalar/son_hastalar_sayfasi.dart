import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/veri_servisi.dart';
import 'doktor_hasta_detay_sayfasi.dart';

class SonHastalarSayfasi extends StatefulWidget {
  const SonHastalarSayfasi({super.key});

  @override
  State<SonHastalarSayfasi> createState() => _SonHastalarSayfasiState();
}

class _SonHastalarSayfasiState extends State<SonHastalarSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final VeriServisi _veriServisi = VeriServisi();
  final Color anaRenk = const Color(0xFF800020);

  @override
  Widget build(BuildContext context) {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Son Kontrol Edilen Hastalar"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('randevular')
            .where('doktorUid', isEqualTo: doktorUid)
            .where('durum', isEqualTo: 'tamamlandi')
            .orderBy('tarih', descending: true)
            .limit(20)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: anaRenk));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline, size: 100, color: Colors.grey[300]),
                  const SizedBox(height: 20),
                  const Text(
                    "Henüz tamamlanmış randevu yok",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          // Hastaları grupla (aynı hasta birden fazla randevuya sahip olabilir)
          final Map<String, Map<String, dynamic>> hastalarMap = {};
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final hastaUid = data['hastaUid'] ?? '';
            final tarih = data['tarih'] as Timestamp?;
            
            if (!hastalarMap.containsKey(hastaUid) || 
                (tarih != null && hastalarMap[hastaUid]!['sonTarih'].compareTo(tarih) < 0)) {
              hastalarMap[hastaUid] = {
                'hastaUid': hastaUid,
                'sonTarih': tarih,
              };
            }
          }

          final hastalar = hastalarMap.values.toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: hastalar.length,
            itemBuilder: (context, index) {
              final hastaData = hastalar[index];
              final hastaUid = hastaData['hastaUid'];
              final sonTarih = hastaData['sonTarih'] as Timestamp?;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance
                    .collection('kullanicilar')
                    .doc(hastaUid)
                    .get(),
                builder: (context, hastaSnapshot) {
                  if (!hastaSnapshot.hasData) {
                    return const SizedBox();
                  }

                  final hasta = hastaSnapshot.data!.data() as Map<String, dynamic>?;
                  if (hasta == null) return const SizedBox();

                  final ad = hasta['ad'] ?? '';
                  final soyad = hasta['soyad'] ?? '';
                  final telefon = hasta['telefon'] ?? '';

                  String sonKontrolTarihi = "Bilinmiyor";
                  if (sonTarih != null) {
                    final dt = sonTarih.toDate();
                    sonKontrolTarihi = "${dt.day}.${dt.month}.${dt.year}";
                  }

                  // Hasta uyarılarını ve önemli durumunu kontrol et
                  return FutureBuilder<Map<String, dynamic>>(
                    future: _veriServisi.hastaUyarilariniKontrolEt(hastaUid),
                    builder: (context, uyariSnapshot) {
                      final uyarilar = uyariSnapshot.data ?? {};
                      final tansiyonUyarisi = uyarilar['tansiyon'] ?? false;
                      final sekerUyarisi = uyarilar['seker'] ?? false;
                      final hasWarning = tansiyonUyarisi || sekerUyarisi;

                      return FutureBuilder<bool>(
                        future: _veriServisi.hastaOnemliMi(doktorUid, hastaUid),
                        builder: (context, onemliSnapshot) {
                          final onemli = onemliSnapshot.data ?? false;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: hasWarning 
                                  ? BorderSide(color: Colors.red.shade300, width: 2)
                                  : BorderSide.none,
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: Stack(
                                children: [
                                  CircleAvatar(
                                    radius: 30,
                                    backgroundColor: anaRenk.withOpacity(0.1),
                                    child: Text(
                                      ad.isNotEmpty ? ad[0].toUpperCase() : '?',
                                      style: TextStyle(
                                        color: anaRenk,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (hasWarning)
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.warning,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      "$ad $soyad",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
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
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                                      const SizedBox(width: 5),
                                      Text(telefon),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                                      const SizedBox(width: 5),
                                      Text("Son Kontrol: $sonKontrolTarihi"),
                                    ],
                                  ),
                                  if (hasWarning) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.red.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          if (tansiyonUyarisi)
                                            Row(
                                              children: [
                                                const Icon(Icons.warning_amber, size: 16, color: Colors.red),
                                                const SizedBox(width: 5),
                                                Text(
                                                  'Yüksek Tansiyon: ${uyarilar['tansiyonDeger']}',
                                                  style: const TextStyle(
                                                    color: Colors.red,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          if (sekerUyarisi)
                                            Row(
                                              children: [
                                                const Icon(Icons.warning_amber, size: 16, color: Colors.red),
                                                const SizedBox(width: 5),
                                                Text(
                                                  'Anormal Şeker: ${uyarilar['sekerDeger']}',
                                                  style: const TextStyle(
                                                    color: Colors.red,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              trailing: Icon(Icons.arrow_forward_ios, color: anaRenk, size: 20),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (c) => DoktorHastaDetaySayfasi(
                                      hastaUid: hastaUid,
                                      hastaAdi: "$ad $soyad",
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
