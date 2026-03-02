import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/kimlik_servisi.dart';

class DoktorRandevularSayfasi extends StatefulWidget {
  const DoktorRandevularSayfasi({super.key});

  @override
  State<DoktorRandevularSayfasi> createState() => _DoktorRandevularSayfasiState();
}

class _DoktorRandevularSayfasiState extends State<DoktorRandevularSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  String _filtre = 'tumu'; // 'tumu', 'gelecek', 'gecmis'

  @override
  Widget build(BuildContext context) {
    final doktorUid = _kimlikServisi.mevcutKullanici?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Randevularım'),
      ),
      body: doktorUid == null
          ? const Center(child: Text('Kullanıcı bilgisi bulunamadı'))
          : Column(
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
                          .where('doktorUid', isEqualTo: doktorUid)
                          .snapshots(),
                      builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: anaRenk));
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 60, color: Colors.red[300]),
                        const SizedBox(height: 16),
                        Text('Hata: ${snapshot.error}'),
                      ],
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_today_outlined, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text(
                          'Henüz randevunuz yok',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Hastalarınız randevu oluşturduğunda burada görünecek',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                final simdi = DateTime.now();
                final tumRandevular = snapshot.data!.docs;
                
                // Filtreleme
                final randevular = tumRandevular.where((doc) {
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

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: randevular.length,
                  itemBuilder: (context, index) {
                    final doc = randevular[index];
                    final data = doc.data() as Map<String, dynamic>;
                    
                    return _randevuKarti(doc.id, data);
                  },
                );
                      },
                    ),
                  ),
                ],
              ),
    );
  }

  Widget _randevuKarti(String randevuId, Map<String, dynamic> data) {
    final hastaUid = data['hastaUid'] ?? '';
    final doktorUid = data['doktorUid'] ?? '';
    final tarih = data['tarih'] as Timestamp?;
    final saat = data['saat'] ?? '';
    final not = data['not'] ?? '';
    final durum = data['durum'] ?? 'beklemede';

    // Mevcut doktor UID'sini al
    final mevcutDoktorUid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    String tarihStr = 'Bilinmiyor';
    if (tarih != null) {
      final dt = tarih.toDate();
      tarihStr = '${dt.day}/${dt.month}/${dt.year}';
    }

    // Geçmiş randevu mu kontrol et
    final simdi = DateTime.now();
    final randevuTarihi = tarih?.toDate();
    final gecmisRandevu = randevuTarihi != null && randevuTarihi.isBefore(simdi);

    Color durumRengi;
    IconData durumIkon;
    String durumMetin;

    switch (durum) {
      case 'onaylandi':
        durumRengi = Colors.green;
        durumIkon = Icons.check_circle;
        durumMetin = 'Onaylandı';
        break;
      case 'iptal':
        durumRengi = Colors.red;
        durumIkon = Icons.cancel;
        durumMetin = 'İptal';
        break;
      case 'tamamlandi':
        durumRengi = Colors.blue;
        durumIkon = Icons.done_all;
        durumMetin = 'Tamamlandı';
        break;
      default:
        durumRengi = Colors.orange;
        durumIkon = Icons.pending;
        durumMetin = 'Beklemede';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hasta bilgisi
            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance.collection('kullanicilar').doc(hastaUid).get(),
              builder: (context, hastaSnapshot) {
                String hastaAdi = 'Yükleniyor...';
                if (hastaSnapshot.hasData && hastaSnapshot.data!.exists) {
                  final hastaBilgi = hastaSnapshot.data!.data() as Map<String, dynamic>;
                  hastaAdi = '${hastaBilgi['ad'] ?? ''} ${hastaBilgi['soyad'] ?? ''}';
                }

                return Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: anaRenk.withOpacity(0.1),
                      child: Icon(Icons.person, color: anaRenk),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hastaAdi,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          // Eğer randevu başka bir doktora aitse, doktor bilgisini göster
                          if (doktorUid.isNotEmpty && doktorUid != mevcutDoktorUid) ...[
                            FutureBuilder<DocumentSnapshot>(
                              future: FirebaseFirestore.instance.collection('kullanicilar').doc(doktorUid).get(),
                              builder: (context, doktorSnapshot) {
                                if (doktorSnapshot.hasData && doktorSnapshot.data!.exists) {
                                  final doktorBilgi = doktorSnapshot.data!.data() as Map<String, dynamic>;
                                  final doktorAdi = '${doktorBilgi['unvan'] ?? 'Dr.'} ${doktorBilgi['ad'] ?? ''} ${doktorBilgi['soyad'] ?? ''}';
                                  final uzmanlik = doktorBilgi['uzmanlik'] ?? '';
                                  
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        Icon(Icons.medical_services, size: 14, color: Colors.blue[700]),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            '$doktorAdi${uzmanlik.isNotEmpty ? ' • $uzmanlik' : ''}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.blue[700],
                                              fontWeight: FontWeight.w500,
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
                              Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(tarihStr, style: TextStyle(color: Colors.grey[600])),
                              const SizedBox(width: 12),
                              Icon(Icons.access_time, size: 14, color: Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text(saat, style: TextStyle(color: Colors.grey[600])),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            // Not
            if (not.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.note, size: 16, color: Colors.grey[700]),
                        const SizedBox(width: 6),
                        Text(
                          'Not:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(not, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            // Durum ve aksiyonlar
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: durumRengi.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: durumRengi),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(durumIkon, size: 16, color: durumRengi),
                      const SizedBox(width: 6),
                      Text(
                        durumMetin,
                        style: TextStyle(
                          color: durumRengi,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Geçmiş randevular için silme butonu
                if (gecmisRandevu)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _randevuSil(randevuId),
                    color: Colors.red,
                    tooltip: 'Sil',
                  ),
                // İptal edilmiş randevular için silme butonu
                if (durum == 'iptal')
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _randevuSil(randevuId),
                    color: Colors.red,
                    tooltip: 'Sil',
                  ),
                // Gelecek randevular için durum butonları
                if (!gecmisRandevu && durum != 'iptal') ...[
                  if (durum == 'beklemede') ...[
                    TextButton.icon(
                      onPressed: () => _durumGuncelle(randevuId, 'onaylandi'),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Onayla'),
                      style: TextButton.styleFrom(foregroundColor: Colors.green),
                    ),
                    TextButton.icon(
                      onPressed: () => _durumGuncelle(randevuId, 'iptal'),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('İptal'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                  ],
                  if (durum == 'onaylandi') ...[
                    TextButton.icon(
                      onPressed: () => _durumGuncelle(randevuId, 'tamamlandi'),
                      icon: const Icon(Icons.done_all, size: 18),
                      label: const Text('Tamamla'),
                      style: TextButton.styleFrom(foregroundColor: Colors.blue),
                    ),
                    TextButton.icon(
                      onPressed: () => _durumGuncelle(randevuId, 'iptal'),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('İptal'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                    ),
                  ],
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _durumGuncelle(String randevuId, String yeniDurum) async {
    try {
      await FirebaseFirestore.instance
          .collection('randevular')
          .doc(randevuId)
          .update({'durum': yeniDurum});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Randevu durumu güncellendi: $yeniDurum'),
            backgroundColor: Colors.green[700],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: ${e.toString()}'),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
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
}
