import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../servisler/veri_servisi.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class DoktorHastaDetaySayfasi extends StatefulWidget {
  final String hastaAdi;
  final String hastaUid;
  
  const DoktorHastaDetaySayfasi({
    super.key, 
    required this.hastaAdi,
    this.hastaUid = '',
  });

  @override
  State<DoktorHastaDetaySayfasi> createState() => _DoktorHastaDetaySayfasiState();
}

class _DoktorHastaDetaySayfasiState extends State<DoktorHastaDetaySayfasi> {
  final Color anaRenk = const Color(0xFF800020);
  final VeriServisi _veriServisi = VeriServisi();
  int _aktifSekmeIndex = 0;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6, // Changed from 5 to 6 for Notes tab
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.hastaAdi),
          actions: [
            IconButton(
              icon: const Icon(Icons.send),
              tooltip: 'Başka Doktora Yönlendir',
              onPressed: () => _yonlendirmeDialog(),
            ),
          ],
          bottom: TabBar(
            onTap: (index) {
              setState(() {
                _aktifSekmeIndex = index;
              });
            },
            indicatorColor: anaRenk,
            labelColor: anaRenk,
            unselectedLabelColor: Colors.grey,
            isScrollable: true,
            tabs: const [
              Tab(icon: Icon(Icons.show_chart), text: "Grafikler"),
              Tab(icon: Icon(Icons.science), text: "Tahliller"),
              Tab(icon: Icon(Icons.medication), text: "İlaçlar"),
              Tab(icon: Icon(Icons.event), text: "Randevular"),
              Tab(icon: Icon(Icons.person), text: "Profil"),
              Tab(icon: Icon(Icons.note), text: "Notlar"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // 1. GRAFİK SEKMESİ
            widget.hastaUid.isEmpty
                ? const Center(child: Text("Hasta bilgisi bulunamadı"))
                : Column(
                    children: [
                      // Uyarı banner'ı
                      FutureBuilder<Map<String, dynamic>>(
                        future: _veriServisi.hastaUyarilariniKontrolEt(widget.hastaUid),
                        builder: (context, uyariSnapshot) {
                          if (!uyariSnapshot.hasData) return const SizedBox.shrink();
                          
                          final uyarilar = uyariSnapshot.data!;
                          final tansiyonUyarisi = uyarilar['tansiyon'] ?? false;
                          final sekerUyarisi = uyarilar['seker'] ?? false;
                          
                          if (!tansiyonUyarisi && !sekerUyarisi) {
                            return const SizedBox.shrink();
                          }
                          
                          return Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade300, width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.warning, color: Colors.red.shade700, size: 24),
                                    const SizedBox(width: 8),
                                    Text(
                                      'DİKKAT: Referans Dışı Değerler',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (tansiyonUyarisi)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: [
                                        Icon(Icons.favorite, color: Colors.red.shade600, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Yüksek Tansiyon: ${uyarilar['tansiyonDeger']} (Normal: <140/90)',
                                            style: TextStyle(
                                              color: Colors.red.shade900,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (sekerUyarisi)
                                  Row(
                                    children: [
                                      Icon(Icons.water_drop, color: Colors.red.shade600, size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Anormal Kan Şekeri: ${uyarilar['sekerDeger']} (Normal: 70-180 mg/dL)',
                                          style: TextStyle(
                                            color: Colors.red.shade900,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      // Hasta bilgileri kartı
                      _hastaBilgileriKarti(),
                      Expanded(child: _grafikSekmesi()),
                    ],
                  ),

            // 2. TAHLİLLER SEKMESİ
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('kullanicilar')
                  .doc(widget.hastaUid)
                  .collection('tahliller')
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
                        Icon(Icons.description_outlined, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        Text(
                          "Henüz tahlil yüklenmemiş",
                          style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                // Sort by date (newest first)
                final docs = snapshot.data!.docs.toList();
                docs.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aTime = aData['yuklemeTarihi'] as Timestamp?;
                  final bTime = bData['yuklemeTarihi'] as Timestamp?;
                  
                  if (aTime == null && bTime == null) return 0;
                  if (aTime == null) return 1;
                  if (bTime == null) return -1;
                  
                  return bTime.compareTo(aTime);
                });

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final dosyaAdi = data['dosyaAdi'] ?? '';
                    final dosyaTuru = data['dosyaTuru'] ?? '';
                    final dosyaIcerik = data['dosyaIcerik'] ?? ''; // Base64 content
                    final yuklemeTarihi = data['yuklemeTarihi'] as Timestamp?;
                    
                    String tarihStr = 'Tarih belirtilmemiş';
                    if (yuklemeTarihi != null) {
                      final dt = yuklemeTarihi.toDate();
                      tarihStr = "${dt.day}.${dt.month}.${dt.year}";
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _dosyaGoruntule(dosyaAdi, dosyaIcerik, dosyaTuru),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: anaRenk.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  dosyaTuru.toLowerCase().contains('pdf')
                                      ? Icons.picture_as_pdf
                                      : Icons.image,
                                  color: anaRenk,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dosyaAdi,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      tarihStr,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.visibility, color: anaRenk, size: 20),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // 3. İLAÇLAR SEKMESİ
            _ilaclarSekmesi(),

            // 4. RANDEVULAR SEKMESİ
            _randevularSekmesi(),

            // 5. PROFİL SEKMESİ
            _profilSekmesi(),

            // 6. NOTLAR SEKMESİ
            _notlarSekmesi(),
          ],
        ),
        floatingActionButton: _aktifSekmeIndex == 5
            ? FloatingActionButton.extended(
                onPressed: () => _notEkleDialog(),
                backgroundColor: anaRenk,
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text(
                  'Not Ekle',
                  style: TextStyle(color: Colors.white),
                ),
              )
            : null,
      ),
    );
  }

  Widget _grafikSekmesi() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // TANSİYON GRAFİĞİ
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.favorite, color: anaRenk),
                    const SizedBox(width: 8),
                    const Text(
                      "Tansiyon Grafiği",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _tansiyonGrafigi(),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // ŞEKER GRAFİĞİ
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.water_drop, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    const Text(
                      "Kan Şekeri Grafiği",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _sekerGrafigi(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _tansiyonGrafigi() {
    return StreamBuilder<QuerySnapshot>(
      stream: _veriServisi.sonTansiyonOlcumleriniGetir(widget.hastaUid, limit: 7),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text("Henüz tansiyon ölçümü bulunmuyor.",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        final olcumler = snapshot.data!.docs.reversed.toList();
        List<FlSpot> spots = [];
        
        for (int i = 0; i < olcumler.length; i++) {
          final data = olcumler[i].data() as Map<String, dynamic>;
          final buyuk = (data['buyukTansiyon'] ?? 120) / 10.0;
          spots.add(FlSpot(i.toDouble(), buyuk));
        }

        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const Text("Son 7 Günlük Tansiyon Değişimi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              
              // GRAFİK ALANI
              SizedBox(
                height: 300,
                child: LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: true, drawVerticalLine: false),
                    titlesData: const FlTitlesData(
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: true, border: Border.all(color: const Color(0xff37434d), width: 1)),
                    minX: 0,
                    maxX: (olcumler.length - 1).toDouble(),
                    minY: 0,
                    maxY: 20,
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: anaRenk,
                        barWidth: 4,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(show: true, color: anaRenk.withOpacity(0.2)),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 20),
              const Divider(),
              SizedBox(
                height: 200,
                child: ListView.builder(
                  itemCount: olcumler.length,
                  itemBuilder: (context, index) {
                    final data = olcumler[index].data() as Map<String, dynamic>;
                    final buyuk = data['buyukTansiyon'] ?? 0;
                    final kucuk = data['kucukTansiyon'] ?? 0;
                    final tarih = data['tarih'] as Timestamp?;
                    
                    String tarihStr = "Bilinmiyor";
                    if (tarih != null) {
                      final dt = tarih.toDate();
                      tarihStr = "${dt.day}.${dt.month}.${dt.year}";
                    }

                    final yuksekMi = buyuk > 140 || kucuk > 90;

                    return ListTile(
                      title: Text(tarihStr),
                      trailing: Text(
                        "$buyuk/$kucuk${yuksekMi ? ' (Yüksek)' : ''}",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: yuksekMi ? Colors.red : Colors.black,
                        ),
                      ),
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _sekerGrafigi() {
    return StreamBuilder<QuerySnapshot>(
      stream: _veriServisi.sonSekerOlcumleriniGetir(widget.hastaUid, limit: 7),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text("Henüz kan şekeri ölçümü bulunmuyor.",
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        final olcumler = snapshot.data!.docs.reversed.toList();
        List<FlSpot> spots = [];
        
        for (int i = 0; i < olcumler.length; i++) {
          final data = olcumler[i].data() as Map<String, dynamic>;
          final deger = (data['deger'] ?? 100) / 10.0;
          spots.add(FlSpot(i.toDouble(), deger));
        }

        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const Text("Son 7 Günlük Kan Şekeri Değişimi", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              
              // GRAFİK ALANI
              SizedBox(
                height: 300,
                child: LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: true, drawVerticalLine: false),
                    titlesData: const FlTitlesData(
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: true, border: Border.all(color: const Color(0xff37434d), width: 1)),
                    minX: 0,
                    maxX: (olcumler.length - 1).toDouble(),
                    minY: 0,
                    maxY: 30,
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: Colors.blue.shade700,
                        barWidth: 4,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(show: true, color: Colors.blue.shade200.withOpacity(0.3)),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 20),
              const Divider(),
              SizedBox(
                height: 200,
                child: ListView.builder(
                  itemCount: olcumler.length,
                  itemBuilder: (context, index) {
                    final data = olcumler[index].data() as Map<String, dynamic>;
                    final deger = data['deger'] ?? 0;
                    final tarih = data['tarih'] as Timestamp?;
                    
                    String tarihStr = "Bilinmiyor";
                    if (tarih != null) {
                      final dt = tarih.toDate();
                      tarihStr = "${dt.day}.${dt.month}.${dt.year}";
                    }

                    final anormalMi = deger < 70 || deger > 180;

                    return ListTile(
                      title: Text(tarihStr),
                      trailing: Text(
                        "$deger mg/dL${anormalMi ? ' (Anormal)' : ''}",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: anormalMi ? Colors.red : Colors.black,
                        ),
                      ),
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }

  Widget _tahlilKarti(String ad, String tarih, String tur) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(tur == "PDF" ? Icons.picture_as_pdf : Icons.image, color: anaRenk),
        title: Text(ad),
        subtitle: Text(tarih),
        trailing: OutlinedButton(
          onPressed: () {},
          style: OutlinedButton.styleFrom(foregroundColor: anaRenk, side: BorderSide(color: anaRenk)),
          child: const Text("İncele"),
        ),
      ),
    );
  }

  Widget _hastaBilgileriKarti() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _veriServisi.hastaBilgileriniGetir(widget.hastaUid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        
        final hastaBilgileri = snapshot.data!;
        final hakkimda = hastaBilgileri['hakkimda'] ?? '';
        
        if (hakkimda.toString().trim().isEmpty) return const SizedBox.shrink();
        
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.person, color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  Text(
                    'Hasta Hakkında',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                hakkimda,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Colors.blue.shade900,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // İLAÇLAR SEKMESİ
  Widget _ilaclarSekmesi() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(widget.hastaUid)
          .collection('ilaclar')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                "Henüz ilaç kaydı bulunmuyor.",
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final ilacAdi = data['ilacAdi'] ?? 'İsimsiz İlaç';
            final doz = data['doz'] ?? '';
            final siklik = data['siklik'] ?? '';
            final baslangicTarihi = data['baslangicTarihi'] ?? '';
            final notlar = data['notlar'] ?? '';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  backgroundColor: Colors.green.shade100,
                  child: Icon(Icons.medication, color: Colors.green.shade700),
                ),
                title: Text(
                  ilacAdi,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 5),
                    if (doz.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.local_pharmacy, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 5),
                          Text("Doz: $doz"),
                        ],
                      ),
                    if (siklik.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 5),
                          Text(
                            siklik.contains('defa') || siklik.contains('kez') 
                                ? siklik 
                                : "Günde $siklik defa",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                    if (baslangicTarihi.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 5),
                          Text("Başlangıç: $baslangicTarihi"),
                        ],
                      ),
                    ],
                    if (notlar.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        "Not: $notlar",
                        style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // RANDEVULAR SEKMESİ
  Widget _randevularSekmesi() {
    final mevcutDoktorUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('randevular')
          .where('hastaUid', isEqualTo: widget.hastaUid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                "Henüz randevu kaydı bulunmuyor.",
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final doktorUid = data['doktorUid'] ?? '';
            final tarih = data['tarih'] as Timestamp?;
            final baslangicSaati = data['baslangicSaati'] ?? '';
            final bitisSaati = data['bitisSaati'] ?? '';
            final durum = data['durum'] ?? 'beklemede';
            final notlar = data['notlar'] ?? '';

            String tarihStr = 'Tarih belirtilmemiş';
            if (tarih != null) {
              final dt = tarih.toDate();
              tarihStr = "${dt.day}.${dt.month}.${dt.year}";
            }

            Color durumRengi;
            IconData durumIkon;
            String durumMetin;

            switch (durum) {
              case 'onaylandi':
                durumRengi = Colors.green;
                durumIkon = Icons.check_circle;
                durumMetin = 'Onaylandı';
                break;
              case 'tamamlandi':
                durumRengi = Colors.blue;
                durumIkon = Icons.done_all;
                durumMetin = 'Tamamlandı';
                break;
              case 'iptal':
                durumRengi = Colors.red;
                durumIkon = Icons.cancel;
                durumMetin = 'İptal Edildi';
                break;
              default:
                durumRengi = Colors.orange;
                durumIkon = Icons.pending;
                durumMetin = 'Beklemede';
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  backgroundColor: durumRengi.withOpacity(0.2),
                  child: Icon(durumIkon, color: durumRengi),
                ),
                title: Text(
                  tarihStr,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 5),
                    // Doktor bilgisi (eğer randevu başka bir doktora aitse)
                    if (doktorUid.isNotEmpty && doktorUid != mevcutDoktorUid) ...[
                      FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance.collection('kullanicilar').doc(doktorUid).get(),
                        builder: (context, doktorSnapshot) {
                          if (doktorSnapshot.hasData && doktorSnapshot.data!.exists) {
                            final doktorBilgi = doktorSnapshot.data!.data() as Map<String, dynamic>;
                            final doktorAdi = '${doktorBilgi['unvan'] ?? 'Dr.'} ${doktorBilgi['ad'] ?? ''} ${doktorBilgi['soyad'] ?? ''}';
                            final uzmanlik = doktorBilgi['uzmanlik'] ?? '';
                            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Row(
                                children: [
                                  Icon(Icons.medical_services, size: 16, color: Colors.blue[700]),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      '$doktorAdi${uzmanlik.isNotEmpty ? ' • $uzmanlik' : ''}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.blue[700],
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ],
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 5),
                        Text("$baslangicSaati - $bitisSaati"),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: durumRengi.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: durumRengi),
                      ),
                      child: Text(
                        durumMetin,
                        style: TextStyle(
                          color: durumRengi,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (notlar.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        "Not: $notlar",
                        style: TextStyle(fontSize: 12, color: Colors.grey[600], fontStyle: FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // PROFİL SEKMESİ
  Widget _profilSekmesi() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _veriServisi.hastaBilgileriniGetir(widget.hastaUid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                "Hasta bilgileri yüklenemedi.",
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          );
        }

        final hastaBilgileri = snapshot.data!;
        final ad = hastaBilgileri['ad'] ?? '';
        final soyad = hastaBilgileri['soyad'] ?? '';
        final telefon = hastaBilgileri['telefon'] ?? '';
        final dogumTarihi = hastaBilgileri['dogumTarihi'] ?? '';
        final tc = hastaBilgileri['tc'] ?? '';
        final email = hastaBilgileri['email'] ?? '';
        final hakkimda = hastaBilgileri['hakkimda'] ?? '';

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Profil Kartı
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: anaRenk.withOpacity(0.1),
                      child: Text(
                        ad.isNotEmpty ? ad[0].toUpperCase() : '?',
                        style: TextStyle(
                          color: anaRenk,
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "$ad $soyad",
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Kişisel Bilgiler
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, color: anaRenk),
                        const SizedBox(width: 8),
                        const Text(
                          "Kişisel Bilgiler",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    _profilBilgiSatiri(Icons.phone, "Telefon", telefon),
                    const SizedBox(height: 12),
                    _profilBilgiSatiri(Icons.cake, "Doğum Tarihi", dogumTarihi),
                    const SizedBox(height: 12),
                    _profilBilgiSatiri(Icons.badge, "TC Kimlik No", tc),
                  ],
                ),
              ),
            ),

            // Hakkımda
            if (hakkimda.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.person, color: anaRenk),
                          const SizedBox(width: 8),
                          const Text(
                            "Hakkımda",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Text(
                        hakkimda,
                        style: const TextStyle(fontSize: 14, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _profilBilgiSatiri(IconData icon, String baslik, String deger) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                baslik,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                deger.isEmpty ? "Belirtilmemiş" : deger,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // NOTLAR SEKMESİ
  Widget _notlarSekmesi() {
    return StreamBuilder<QuerySnapshot>(
      stream: _veriServisi.hastaNotlariniGetir(widget.hastaUid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: anaRenk));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.note_outlined, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  "Henüz not eklenmemiş",
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  "Sağ alttaki butona tıklayarak not ekleyebilirsiniz",
                  style: TextStyle(color: Colors.grey[500], fontSize: 14),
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
            final doktorAdi = data['doktorAdi'] ?? 'Bilinmeyen Doktor';
            final not = data['not'] ?? '';
            final tarih = data['tarih'] as Timestamp?;

            String tarihStr = 'Tarih belirtilmemiş';
            if (tarih != null) {
              final dt = tarih.toDate();
              tarihStr = "${dt.day}.${dt.month}.${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: anaRenk.withOpacity(0.1),
                          child: Icon(Icons.person, color: anaRenk, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doktorAdi,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    tarihStr,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    Text(
                      not,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // NOT EKLEME DİALOGU
  void _notEkleDialog() {
    final notKontrolcusu = TextEditingController();
    final formAnahtari = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.note_add, color: anaRenk),
            const SizedBox(width: 8),
            const Text('Yeni Not Ekle'),
          ],
        ),
        content: Form(
          key: formAnahtari,
          child: TextFormField(
            controller: notKontrolcusu,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'Notunuzu buraya yazın...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
            ),
            validator: (deger) {
              if (deger == null || deger.trim().isEmpty) {
                return 'Not boş olamaz';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formAnahtari.currentState!.validate()) {
                try {
                  // Mevcut doktor bilgilerini al
                  final doktorUid = FirebaseAuth.instance.currentUser?.uid;
                  if (doktorUid == null) {
                    throw Exception('Doktor girişi yapılmamış');
                  }

                  final doktorBilgileri = await _veriServisi.doktorBilgileriniGetir(doktorUid);
                  final doktorAdi = '${doktorBilgileri?['ad'] ?? ''} ${doktorBilgileri?['soyad'] ?? ''}'.trim();

                  // Notu kaydet
                  await _veriServisi.doktorNotuEkle(
                    hastaUid: widget.hastaUid,
                    doktorUid: doktorUid,
                    doktorAdi: doktorAdi.isEmpty ? 'Doktor' : doktorAdi,
                    not: notKontrolcusu.text.trim(),
                  );

                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Not başarıyla eklendi'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Hata: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: anaRenk),
            child: const Text('Kaydet', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Dosya görüntüleme dialogu
  void _dosyaGoruntule(String dosyaAdi, String base64String, String dosyaTuru) {
    print('🔍 [DOKTOR] Görüntüleme başlatıldı: $dosyaAdi');
    print('📝 [DOKTOR] Base64 uzunluğu: ${base64String.length}');
    print('📝 [DOKTOR] Dosya türü: $dosyaTuru');
    
    if (base64String.isEmpty) {
      print('❌ [DOKTOR] Base64 string boş!');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Dosya içeriği bulunamadı"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      print('🔄 [DOKTOR] Base64 decode ediliyor...');
      final bytes = base64Decode(base64String);
      print('✅ [DOKTOR] Decode başarılı! Byte sayısı: ${bytes.length}');
      
      showDialog(
        context: context,
        builder: (context) => Dialog(
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.8,
            child: Column(
              children: [
                AppBar(
                  title: Text(dosyaAdi, style: const TextStyle(fontSize: 16)),
                  leading: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  automaticallyImplyLeading: false,
                ),
                Expanded(
                  child: dosyaTuru.toLowerCase().contains('pdf')
                      ? SfPdfViewer.memory(
                          Uint8List.fromList(bytes),
                          key: Key('pdf_viewer_${dosyaAdi}'),
                        )
                      : Container(
                          color: Colors.black,
                          child: InteractiveViewer(
                            child: Center(
                              child: Image.memory(
                                bytes,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  print('❌ [DOKTOR] Resim yükleme hatası: $error');
                                  return Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.error, size: 64, color: Colors.red),
                                        const SizedBox(height: 16),
                                        Text(
                                          'Resim yüklenemedi\n${error.toString()}',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(color: Colors.white),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e, stackTrace) {
      print('❌ [DOKTOR] Dosya görüntüleme hatası: $e');
      print('Stack trace: $stackTrace');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Dosya görüntüleme hatası: ${e.toString()}"),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _yonlendirmeDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _YonlendirmeDialog(hastaUid: widget.hastaUid, anaRenk: anaRenk),
    );

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Yönlendirme başarıyla oluşturuldu'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}

class _YonlendirmeDialog extends StatefulWidget {
  final String hastaUid;
  final Color anaRenk;

  const _YonlendirmeDialog({
    required this.hastaUid,
    required this.anaRenk,
  });

  @override
  State<_YonlendirmeDialog> createState() => _YonlendirmeDialogState();
}

class _YonlendirmeDialogState extends State<_YonlendirmeDialog> {
  String? secilenUzmanlik;
  String? secilenDoktorUid;
  final notController = TextEditingController();

  final uzmanliklar = [
    'Kardiyoloji',
    'Nöroloji',
    'Ortopedi',
    'Dermatoloji',
    'Göz Hastalıkları',
    'KBB',
    'Üroloji',
    'Kadın Hastalıkları ve Doğum',
    'Çocuk',
    'Dahiliye',
    'Genel Cerrahi',
    'Psikiyatri',
  ];

  @override
  void dispose() {
    notController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Doktora Yönlendir'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Uzmanlık Alanı:'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: secilenUzmanlik,
              hint: const Text('Uzmanlık seçin'),
              items: uzmanliklar.map((uzmanlik) {
                return DropdownMenuItem(
                  value: uzmanlik,
                  child: Text(uzmanlik),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  secilenUzmanlik = value;
                  secilenDoktorUid = null;
                });
              },
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Doktor:'),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: secilenUzmanlik == null
                  ? const Stream.empty()
                  : FirebaseFirestore.instance
                      .collection('kullanicilar')
                      .where('rol', isEqualTo: 'doktor')
                      .where('uzmanlik', isEqualTo: secilenUzmanlik)
                      .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || secilenUzmanlik == null) {
                  return DropdownButtonFormField<String>(
                    value: null,
                    hint: const Text('Önce uzmanlık seçin'),
                    items: const [],
                    onChanged: null,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  );
                }

                final doktorlar = snapshot.data!.docs;
                if (doktorlar.isEmpty) {
                  return const Text('Bu uzmanlıkta doktor bulunamadı');
                }

                return DropdownButtonFormField<String>(
                  value: secilenDoktorUid,
                  hint: const Text('Doktor seçin'),
                  items: doktorlar.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final unvan = data['unvan'] ?? 'Dr.';
                    final ad = data['ad'] ?? '';
                    final soyad = data['soyad'] ?? '';
                    return DropdownMenuItem(
                      value: doc.id,
                      child: Text('$unvan $ad $soyad'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      secilenDoktorUid = value;
                    });
                  },
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            const Text('Not (opsiyonel):'),
            const SizedBox(height: 8),
            TextField(
              controller: notController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Yönlendirme sebebi...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: secilenDoktorUid == null
              ? null
              : () async {
                  try {
                    final doktorUid = FirebaseAuth.instance.currentUser?.uid;
                    if (doktorUid == null) return;

                    await FirebaseFirestore.instance.collection('yonlendirmeler').add({
                      'gonderenDoktorUid': doktorUid,
                      'aliciDoktorUid': secilenDoktorUid,
                      'hastaUid': widget.hastaUid,
                      'uzmanlik': secilenUzmanlik,
                      'not': notController.text.trim(),
                      'olusturmaTarihi': FieldValue.serverTimestamp(),
                      'durum': 'beklemede',
                    });

                    if (mounted) {
                      Navigator.pop(context, {'success': true});
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Hata: ${e.toString()}'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.anaRenk,
            foregroundColor: Colors.white,
          ),
          child: const Text('Gönder'),
        ),
      ],
    );
  }
}
