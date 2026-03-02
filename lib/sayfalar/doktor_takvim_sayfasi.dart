import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/veri_servisi.dart';
import 'doktor_hasta_detay_sayfasi.dart';

class DoktorTakvimSayfasi extends StatefulWidget {
  const DoktorTakvimSayfasi({super.key});

  @override
  State<DoktorTakvimSayfasi> createState() => _DoktorTakvimSayfasiState();
}

class _DoktorTakvimSayfasiState extends State<DoktorTakvimSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final VeriServisi _veriServisi = VeriServisi();
  final Color anaRenk = const Color(0xFF800020);

  DateTime _seciliGun = DateTime.now();
  DateTime _odakliGun = DateTime.now();
  CalendarFormat _takvimFormati = CalendarFormat.month;

  @override
  Widget build(BuildContext context) {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Randevu Takvimi"),
      ),
      body: Column(
        children: [
          // Takvim Widget
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _odakliGun,
            selectedDayPredicate: (day) => isSameDay(_seciliGun, day),
            calendarFormat: _takvimFormati,
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _seciliGun = selectedDay;
                _odakliGun = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() {
                _takvimFormati = format;
              });
            },
            onPageChanged: (focusedDay) {
              _odakliGun = focusedDay;
            },
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: anaRenk.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: anaRenk,
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
            ),
            headerStyle: HeaderStyle(
              formatButtonTextStyle: TextStyle(color: anaRenk),
              formatButtonDecoration: BoxDecoration(
                border: Border.all(color: anaRenk),
                borderRadius: BorderRadius.circular(12),
              ),
              titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),

          const Divider(height: 1),

          // Seçili günün randevuları (Sadece Onaylananlar)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('randevular')
                  .where('doktorUid', isEqualTo: doktorUid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: anaRenk));
                }

                if (!snapshot.hasData) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_busy, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 20),
                        Text(
                          "${_seciliGun.day}/${_seciliGun.month}/${_seciliGun.year}",
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          "Bu gün için randevu yok",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                // Client-side filtreleme: Sadece seçili gün ve onaylanan randevular
                final gunlukRandevular = snapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final tarih = data['tarih'] as Timestamp?;
                  final durum = data['durum'] ?? '';
                  
                  if (tarih == null || durum != 'onaylandi') return false;
                  
                  final randevuGunu = tarih.toDate();
                  return randevuGunu.year == _seciliGun.year &&
                         randevuGunu.month == _seciliGun.month &&
                         randevuGunu.day == _seciliGun.day;
                }).toList();

                if (gunlukRandevular.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_busy, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 20),
                        Text(
                          "${_seciliGun.day}/${_seciliGun.month}/${_seciliGun.year}",
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          "Bu gün için onaylanmış randevu yok",
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: gunlukRandevular.length,
                  itemBuilder: (context, index) {
                    final doc = gunlukRandevular[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final hastaUid = data['hastaUid'] ?? '';
                    final baslangicSaati = data['baslangicSaati'] ?? '';
                    final bitisSaati = data['bitisSaati'] ?? '';
                    final durum = data['durum'] ?? 'beklemede';
                    final notlar = data['notlar'] ?? '';

                    return FutureBuilder<Map<String, dynamic>?>(
                      future: _veriServisi.hastaBilgileriniGetir(hastaUid),
                      builder: (context, hastaSnapshot) {
                        if (!hastaSnapshot.hasData) {
                          return const SizedBox();
                        }

                        final hasta = hastaSnapshot.data!;
                        final hastaAd = "${hasta['ad']} ${hasta['soyad']}";
                        final telefon = hasta['telefon'] ?? '';
                        final dogumTarihi = hasta['dogumTarihi'] ?? '';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              backgroundColor: anaRenk.withOpacity(0.1),
                              child: Text(
                                hastaAd[0],
                                style: TextStyle(color: anaRenk, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text(
                              hastaAd,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                                    const SizedBox(width: 5),
                                    Text("$baslangicSaati - $bitisSaati"),
                                  ],
                                ),
                                if (telefon.isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      Icon(Icons.phone, size: 16, color: Colors.grey[600]),
                                      const SizedBox(width: 5),
                                      Text(telefon),
                                    ],
                                  ),
                                ],
                                if (notlar.isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Text("Not: $notlar", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                ],
                              ],
                            ),
                            trailing: Icon(Icons.arrow_forward_ios, color: anaRenk, size: 20),
                            onTap: () {
                              // Hasta detay sayfasına yönlendir
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (c) => DoktorHastaDetaySayfasi(
                                    hastaUid: hastaUid,
                                    hastaAdi: hastaAd,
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
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _randevuEkleDialog(),
        backgroundColor: anaRenk,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Randevu Ekle", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Future<void> _randevuEkleDialog() async {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid;
    if (doktorUid == null) return;

    // Kabul edilmiş hastaları getir
    final hastalarSnapshot = await FirebaseFirestore.instance
        .collection('kullanicilar')
        .where('rol', isEqualTo: 'hasta')
        .where('doktorlarim', arrayContains: doktorUid)
        .get();

    if (hastalarSnapshot.docs.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Henüz kabul edilmiş hastanız yok")),
        );
      }
      return;
    }

    String? secilenHastaUid;
    final baslangicSaatiController = TextEditingController(text: "09:00");
    final bitisSaatiController = TextEditingController(text: "09:30");
    final notlarController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Yeni Randevu Ekle"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: secilenHastaUid,
                    decoration: const InputDecoration(
                      labelText: "Hasta Seçin",
                      border: OutlineInputBorder(),
                    ),
                    items: hastalarSnapshot.docs.map((doc) {
                      final data = doc.data();
                      return DropdownMenuItem(
                        value: doc.id,
                        child: Text("${data['ad']} ${data['soyad']}"),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        secilenHastaUid = value;
                      });
                    },
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: baslangicSaatiController,
                    decoration: const InputDecoration(
                      labelText: "Başlangıç Saati",
                      hintText: "09:00",
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: bitisSaatiController,
                    decoration: const InputDecoration(
                      labelText: "Bitiş Saati",
                      hintText: "09:30",
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: notlarController,
                    decoration: const InputDecoration(
                      labelText: "Notlar (Opsiyonel)",
                      hintText: "Randevu notları",
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("İptal"),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (secilenHastaUid != null) {
                    await _randevuEkle(
                      secilenHastaUid!,
                      baslangicSaatiController.text,
                      bitisSaatiController.text,
                      notlarController.text,
                    );
                    if (mounted) Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: anaRenk),
                child: const Text("Ekle", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _randevuEkle(String hastaUid, String baslangicSaati, String bitisSaati, String notlar) async {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid;
    if (doktorUid == null) return;

    try {
      // Doktor bilgilerini al
      final doktorDoc = await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(doktorUid)
          .get();
      
      String doktorAdi = 'Doktor';
      if (doktorDoc.exists) {
        final doktorBilgi = doktorDoc.data() as Map<String, dynamic>;
        final unvan = doktorBilgi['unvan'] ?? 'Dr.';
        final ad = doktorBilgi['ad'] ?? '';
        final soyad = doktorBilgi['soyad'] ?? '';
        doktorAdi = '$unvan $ad $soyad';
      }

      await FirebaseFirestore.instance.collection('randevular').add({
        'doktorUid': doktorUid,
        'doktorAdi': doktorAdi,
        'hastaUid': hastaUid,
        'tarih': Timestamp.fromDate(DateTime(_seciliGun.year, _seciliGun.month, _seciliGun.day)),
        'baslangicSaati': baslangicSaati,
        'bitisSaati': bitisSaati,
        'durum': 'onaylandi',
        'notlar': notlar,
        'olusturulmaTarihi': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Randevu başarıyla eklendi"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: ${e.toString()}"), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _randevuDurumuGuncelle(String randevuId, String yeniDurum) async {
    try {
      await FirebaseFirestore.instance.collection('randevular').doc(randevuId).update({
        'durum': yeniDurum,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Randevu durumu güncellendi"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: ${e.toString()}"), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _randevuSil(String randevuId) async {
    try {
      await FirebaseFirestore.instance.collection('randevular').doc(randevuId).delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Randevu silindi"), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: ${e.toString()}"), backgroundColor: Colors.red),
        );
      }
    }
  }
}
