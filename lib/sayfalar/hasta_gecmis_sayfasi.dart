import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/veri_servisi.dart';

class HastaGecmisSayfasi extends StatefulWidget {
  const HastaGecmisSayfasi({super.key});

  @override
  State<HastaGecmisSayfasi> createState() => _HastaGecmisSayfasiState();
}

class _HastaGecmisSayfasiState extends State<HastaGecmisSayfasi> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final VeriServisi _veriServisi = VeriServisi();
  final Color anaRenk = const Color(0xFF800020);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Geçmiş Kayıtlar"),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: anaRenk,
          labelColor: anaRenk,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: "Tansiyon", icon: Icon(Icons.favorite)),
            Tab(text: "Şeker", icon: Icon(Icons.water_drop)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _tansiyonGecmisi(uid),
          _sekerGecmisi(uid),
        ],
      ),
    );
  }

  Widget _tansiyonGecmisi(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: _veriServisi.sonTansiyonOlcumleriniGetir(uid, limit: 100),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.favorite_border, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 20),
                const Text(
                  "Henüz tansiyon kaydı yok",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final buyuk = data['buyukTansiyon'] ?? 0;
            final kucuk = data['kucukTansiyon'] ?? 0;
            final tarih = data['tarih'] as Timestamp?;

            String tarihStr = "Bilinmiyor";
            if (tarih != null) {
              final dt = tarih.toDate();
              tarihStr = "${dt.day}.${dt.month}.${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
            }

            // Tansiyon değerlendirmesi
            Color durumRengi = Colors.green;
            String durumMetni = "Normal";
            if (buyuk > 140 || kucuk > 90) {
              durumRengi = Colors.red;
              durumMetni = "Yüksek";
            } else if (buyuk < 90 || kucuk < 60) {
              durumRengi = Colors.orange;
              durumMetni = "Düşük";
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: durumRengi.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite, color: durumRengi),
                ),
                title: Row(
                  children: [
                    Text(
                      "$buyuk/$kucuk",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: durumRengi,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: durumRengi.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        durumMetni,
                        style: TextStyle(
                          fontSize: 12,
                          color: durumRengi,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    tarihStr,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sekerGecmisi(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: _veriServisi.sonSekerOlcumleriniGetir(uid, limit: 100),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.water_drop_outlined, size: 80, color: Colors.grey[300]),
                const SizedBox(height: 20),
                const Text(
                  "Henüz şeker kaydı yok",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final deger = data['deger'] ?? 0;
            final tarih = data['tarih'] as Timestamp?;

            String tarihStr = "Bilinmiyor";
            if (tarih != null) {
              final dt = tarih.toDate();
              tarihStr = "${dt.day}.${dt.month}.${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
            }

            // Şeker değerlendirmesi
            Color durumRengi = Colors.green;
            String durumMetni = "Normal";
            if (deger > 140) {
              durumRengi = Colors.red;
              durumMetni = "Yüksek";
            } else if (deger < 70) {
              durumRengi = Colors.orange;
              durumMetni = "Düşük";
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: durumRengi.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.water_drop, color: durumRengi),
                ),
                title: Row(
                  children: [
                    Text(
                      "$deger mg/dL",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: durumRengi,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: durumRengi.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        durumMetni,
                        style: TextStyle(
                          fontSize: 12,
                          color: durumRengi,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    tarihStr,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
