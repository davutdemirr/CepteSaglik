import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/kimlik_servisi.dart';

class IlacTakipSayfasi extends StatefulWidget {
  const IlacTakipSayfasi({super.key});

  @override
  State<IlacTakipSayfasi> createState() => _IlacTakipSayfasiState();
}

class _IlacTakipSayfasiState extends State<IlacTakipSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);

  @override
  Widget build(BuildContext context) {
    final uid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text("İlaç Takibi"),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('kullanicilar')
            .doc(uid)
            .collection('ilaclar')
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
                  Icon(Icons.medication_outlined, size: 100, color: Colors.grey[300]),
                  const SizedBox(height: 20),
                  const Text(
                    "Henüz ilaç kaydı yok",
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Sağ alttaki + butonuna tıklayarak\nilaç ekleyebilirsiniz",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          // Client-side sorting by eklenmeTarihi (newest first)
          final docs = snapshot.data!.docs.toList();
          try {
            docs.sort((a, b) {
              try {
                final aData = a.data() as Map<String, dynamic>;
                final bData = b.data() as Map<String, dynamic>;
                final aTime = aData['eklenmeTarihi'] as Timestamp?;
                final bTime = bData['eklenmeTarihi'] as Timestamp?;
                
                if (aTime == null && bTime == null) return 0;
                if (aTime == null) return 1;
                if (bTime == null) return -1;
                
                return bTime.compareTo(aTime); // descending order
              } catch (e) {
                return 0; // Keep original order if comparison fails
              }
            });
          } catch (e) {
            // If sorting fails, continue with unsorted list
            print('Sorting error: $e');
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final ilacAdi = data['ilacAdi'] ?? '';
              final doz = data['doz'] ?? '';
              final kullanimSikligi = data['kullanimSikligi'] ?? '';
              final aktif = data['aktif'] ?? true;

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
                      color: aktif ? anaRenk.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.medication,
                      color: aktif ? anaRenk : Colors.grey,
                    ),
                  ),
                  title: Text(
                    ilacAdi,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: aktif ? Theme.of(context).textTheme.bodyLarge?.color : Colors.grey,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 5),
                      Text("Doz: $doz"),
                      Text("Kullanım: $kullanimSikligi"),
                    ],
                  ),
                  trailing: PopupMenuButton(
                    icon: const Icon(Icons.more_vert),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: Row(
                          children: [
                            Icon(aktif ? Icons.pause : Icons.play_arrow, size: 20),
                            const SizedBox(width: 10),
                            Text(aktif ? "Pasif Yap" : "Aktif Yap"),
                          ],
                        ),
                        onTap: () {
                          _ilacDurumuDegistir(doc.id, !aktif);
                        },
                      ),
                      PopupMenuItem(
                        child: const Row(
                          children: [
                            Icon(Icons.delete, size: 20, color: Colors.red),
                            SizedBox(width: 10),
                            Text("Sil", style: TextStyle(color: Colors.red)),
                          ],
                        ),
                        onTap: () {
                          _ilacSil(doc.id);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ilacEkleDialog(),
        backgroundColor: anaRenk,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("İlaç Ekle", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Future<void> _ilacEkleDialog() async {
    final ilacAdiController = TextEditingController();
    final dozController = TextEditingController();
    final kullanimController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Yeni İlaç Ekle"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ilacAdiController,
                decoration: const InputDecoration(
                  labelText: "İlaç Adı",
                  hintText: "Örn: Aspirin",
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: dozController,
                decoration: const InputDecoration(
                  labelText: "Doz",
                  hintText: "Örn: 100mg",
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: kullanimController,
                decoration: const InputDecoration(
                  labelText: "Kullanım Sıklığı",
                  hintText: "Örn: Günde 2 kez",
                ),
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
              if (ilacAdiController.text.isNotEmpty) {
                await _ilacEkle(
                  ilacAdiController.text,
                  dozController.text,
                  kullanimController.text,
                );
                if (mounted) Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: anaRenk),
            child: const Text("Ekle", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _ilacEkle(String ilacAdi, String doz, String kullanimSikligi) async {
    final uid = _kimlikServisi.mevcutKullanici?.uid;
    if (uid == null) {
      _mesajGoster('Giriş yapmanız gerekiyor', hata: true);
      return;
    }

    try {
      print('🔵 İlaç ekleniyor: $ilacAdi, Doz: $doz, Kullanım: $kullanimSikligi'); // DEBUG
      print('🔵 Kullanıcı UID: $uid'); // DEBUG
      
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(uid)
          .collection('ilaclar')
          .add({
        'ilacAdi': ilacAdi,
        'doz': doz,
        'kullanimSikligi': kullanimSikligi,
        'aktif': true,
        'eklenmeTarihi': FieldValue.serverTimestamp(),
      });
      
      print('✅ İlaç başarıyla eklendi!'); // DEBUG
      
      if (mounted) {
        _mesajGoster('İlaç başarıyla eklendi');
      }
    } catch (e) {
      print('❌ İlaç ekleme hatası: $e'); // DEBUG
      print('❌ Hata detayı: ${e.runtimeType}'); // DEBUG
      if (mounted) {
        _mesajGoster('Hata: ${e.toString()}', hata: true);
      }
    }
  }

  void _mesajGoster(String mesaj, {bool hata = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: hata ? Colors.red[700] : Colors.green[700],
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _ilacDurumuDegistir(String docId, bool yeniDurum) async {
    final uid = _kimlikServisi.mevcutKullanici?.uid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(uid)
          .collection('ilaclar')
          .doc(docId)
          .update({'aktif': yeniDurum});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Hata: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _ilacSil(String docId) async {
    final uid = _kimlikServisi.mevcutKullanici?.uid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(uid)
          .collection('ilaclar')
          .doc(docId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("İlaç silindi"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Hata: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
