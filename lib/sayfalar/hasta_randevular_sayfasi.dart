import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../servisler/kimlik_servisi.dart';
import 'randevu_al_sayfasi.dart';

class HastaRandevularSayfasi extends StatefulWidget {
  const HastaRandevularSayfasi({super.key});

  @override
  State<HastaRandevularSayfasi> createState() => _HastaRandevularSayfasiState();
}

class _HastaRandevularSayfasiState extends State<HastaRandevularSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  String _filtre = 'tumu'; // 'tumu', 'gelecek', 'gecmis'

  @override
  Widget build(BuildContext context) {
    final uid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Randevularım"),
      ),
      body: Column(
        children: [
          // Filtre Chip'leri
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Tümü'),
                  selected: _filtre == 'tumu',
                  onSelected: (selected) {
                    if (selected) setState(() => _filtre = 'tumu');
                  },
                  selectedColor: anaRenk.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: _filtre == 'tumu' ? anaRenk : null,
                    fontWeight: _filtre == 'tumu' ? FontWeight.bold : null,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Gelecek'),
                  selected: _filtre == 'gelecek',
                  onSelected: (selected) {
                    if (selected) setState(() => _filtre = 'gelecek');
                  },
                  selectedColor: anaRenk.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: _filtre == 'gelecek' ? anaRenk : null,
                    fontWeight: _filtre == 'gelecek' ? FontWeight.bold : null,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Geçmiş'),
                  selected: _filtre == 'gecmis',
                  onSelected: (selected) {
                    if (selected) setState(() => _filtre = 'gecmis');
                  },
                  selectedColor: anaRenk.withOpacity(0.2),
                  labelStyle: TextStyle(
                    color: _filtre == 'gecmis' ? anaRenk : null,
                    fontWeight: _filtre == 'gecmis' ? FontWeight.bold : null,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('randevular')
                  .where('hastaUid', isEqualTo: uid)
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
                  Icon(Icons.calendar_today_outlined, size: 100, color: Colors.grey[300]),
                  const SizedBox(height: 20),
                  const Text(
                    "Henüz randevunuz yok",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Randevu almak için aşağıdaki butona tıklayın",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          // Randevuları tarihe göre sırala ve filtrele
          final simdi = DateTime.now();
          final docs = snapshot.data!.docs.where((doc) {
            if (_filtre == 'tumu') return true;
            
            final data = doc.data() as Map<String, dynamic>;
            final tarih = data['tarih'] as Timestamp?;
            if (tarih == null) return false;
            
            final randevuTarihi = tarih.toDate();
            if (_filtre == 'gelecek') {
              return randevuTarihi.isAfter(simdi);
            } else { // gecmis
              return randevuTarihi.isBefore(simdi);
            }
          }).toList();
          
          docs.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aTarih = aData['tarih'] as Timestamp?;
            final bTarih = bData['tarih'] as Timestamp?;
            
            if (aTarih == null || bTarih == null) return 0;
            return aTarih.compareTo(bTarih);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              return _randevuKarti(doc.id, data);
            },
          );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (c) => const RandevuAlSayfasi()),
          );
        },
        backgroundColor: anaRenk,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Randevu Al", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _randevuKarti(String randevuId, Map<String, dynamic> data) {
    final doktorAdi = data['doktorAdi'] ?? 'Doktor';
    final doktorUid = data['doktorUid'] ?? '';
    final tarih = data['tarih'] as Timestamp?;
    final saat = data['saat'] ?? '';
    final durum = data['durum'] ?? 'beklemede';
    final not = data['not'] ?? '';

    // Geçmiş randevu mu kontrol et
    final simdi = DateTime.now();
    final randevuTarihi = tarih?.toDate();
    final gecmisRandevu = randevuTarihi != null && randevuTarihi.isBefore(simdi);

    Color durumRengi = Colors.orange;
    IconData durumIkon = Icons.hourglass_empty;
    String durumMetni = 'Beklemede';

    if (durum == 'onaylandi') {
      durumRengi = Colors.green;
      durumIkon = Icons.check_circle;
      durumMetni = 'Onaylandı';
    } else if (durum == 'iptal') {
      durumRengi = Colors.red;
      durumIkon = Icons.cancel;
      durumMetni = 'İptal Edildi';
    }

    // Doktor bilgilerini çek
    return FutureBuilder<DocumentSnapshot>(
      future: doktorUid.isNotEmpty
          ? FirebaseFirestore.instance.collection('kullanicilar').doc(doktorUid).get()
          : null,
      builder: (context, doktorSnapshot) {
        String uzmanlik = '';
        if (doktorSnapshot.hasData && doktorSnapshot.data!.exists) {
          final doktorData = doktorSnapshot.data!.data() as Map<String, dynamic>?;
          uzmanlik = doktorData?['uzmanlik'] ?? '';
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
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: anaRenk.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.person, color: anaRenk),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doktorAdi,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (uzmanlik.isNotEmpty) ...[ 
                        const SizedBox(height: 4),
                        Text(
                          uzmanlik,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            tarih != null
                                ? DateFormat('dd.MM.yyyy').format(tarih.toDate())
                                : 'Tarih belirtilmemiş',
                            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                          ),
                          const SizedBox(width: 12),
                          Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            saat,
                            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Geçmiş randevular için silme butonu
                if (gecmisRandevu)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _randevuSil(randevuId),
                    tooltip: 'Sil',
                  ),
                // İptal edilmiş randevular için silme butonu
                if (durum == 'iptal')
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _randevuSil(randevuId),
                    tooltip: 'Sil',
                  ),
                // Gelecek randevular için iptal butonu
                if (!gecmisRandevu && durum != 'iptal')
                  IconButton(
                    icon: const Icon(Icons.cancel_outlined, color: Colors.orange),
                    onPressed: () => _randevuIptal(randevuId),
                    tooltip: 'İptal Et',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: durumRengi.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: durumRengi.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(durumIkon, size: 16, color: durumRengi),
                  const SizedBox(width: 6),
                  Text(
                    durumMetni,
                    style: TextStyle(
                      color: durumRengi,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (not.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.note, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        not,
                        style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
      },
    );
  }

  Future<void> _randevuSil(String randevuId) async {
    // Onay dialogu göster
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Randevuyu Sil'),
        content: const Text('Bu randevuyu silmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (onay != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('randevular')
          .doc(randevuId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Randevu silindi'),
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

  Future<void> _randevuIptal(String randevuId) async {
    // Onay dialogu göster
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Randevuyu İptal Et'),
        content: const Text('Bu randevuyu iptal etmek istediğinizden emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.orange),
            child: const Text('İptal Et'),
          ),
        ],
      ),
    );

    if (onay != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('randevular')
          .doc(randevuId)
          .update({'durum': 'iptal'});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Randevu iptal edildi'),
            backgroundColor: Colors.orange,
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
}
