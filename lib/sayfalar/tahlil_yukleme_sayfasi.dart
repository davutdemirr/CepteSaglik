import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/kimlik_servisi.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class TahlilYuklemeSayfasi extends StatefulWidget {
  const TahlilYuklemeSayfasi({super.key});

  @override
  State<TahlilYuklemeSayfasi> createState() => _TahlilYuklemeSayfasiState();
}

class _TahlilYuklemeSayfasiState extends State<TahlilYuklemeSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  bool _yukleniyor = false;
  PlatformFile? _secilenDosya;

  @override
  Widget build(BuildContext context) {
    final uid = _kimlikServisi.mevcutKullanici?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Tahlil Yükleme"),
      ),
      body: Column(
        children: [
          // Dosya Seçme Bölümü
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_upload,
                      size: 60,
                      color: anaRenk,
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      "Tahlil Dosyası Yükle",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "PDF, JPG veya PNG formatında dosya seçebilirsiniz",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Seçilen Dosya Bilgisi
                    if (_secilenDosya != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _secilenDosya!.name,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    "${(_secilenDosya!.size / 1024).toStringAsFixed(1)} KB",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () {
                                setState(() {
                                  _secilenDosya = null;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    
                    const SizedBox(height: 20),
                    
                    // Dosya Seç Butonu
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _yukleniyor ? null : _dosyaSec,
                        icon: const Icon(Icons.folder_open),
                        label: const Text("Dosya Seç"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: anaRenk,
                          side: BorderSide(color: anaRenk),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 10),
                    
                    // Yükle Butonu
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: (_secilenDosya != null && !_yukleniyor)
                            ? _tahlilYukle
                            : null,
                        icon: _yukleniyor
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.upload),
                        label: Text(_yukleniyor ? "Yükleniyor..." : "Yükle"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: anaRenk,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // Yüklenmiş Tahliller Listesi
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('kullanicilar')
                  .doc(uid)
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
                        Icon(
                          Icons.description_outlined,
                          size: 80,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          "Henüz tahlil yüklenmemiş",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Client-side sorting by yuklemeTarihi (newest first)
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
                    final dosyaIcerik = data['dosyaIcerik'] ?? ''; // Base64 string
                    final yuklemeTarihi = data['yuklemeTarihi'] as Timestamp?;
                    final dosyaTuru = data['dosyaTuru'] ?? '';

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
                        title: Text(
                          dosyaAdi,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: yuklemeTarihi != null
                            ? Text(
                                DateFormat('dd.MM.yyyy HH:mm')
                                    .format(yuklemeTarihi.toDate()),
                              )
                            : null,
                        trailing: PopupMenuButton(
                          icon: const Icon(Icons.more_vert),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: const Row(
                                children: [
                                  Icon(Icons.visibility, size: 20),
                                  SizedBox(width: 10),
                                  Text("Görüntüle"),
                                ],
                              ),
                              onTap: () {
                                Future.delayed(Duration.zero, () {
                                  _dosyaGoruntule(dosyaAdi, dosyaIcerik, dosyaTuru);
                                });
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
                                _tahlilSil(doc.id);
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
          ),
        ],
      ),
    );
  }

  // Dosya görüntüleme dialogu
  void _dosyaGoruntule(String dosyaAdi, String base64String, String dosyaTuru) {
    print('🔍 Görüntüleme başlatıldı: $dosyaAdi');
    print('📝 Base64 uzunluğu: ${base64String.length}');
    print('📝 Dosya türü: $dosyaTuru');
    
    if (base64String.isEmpty) {
      print('❌ Base64 string boş!');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Dosya içeriği bulunamadı"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      print('🔄 Base64 decode ediliyor...');
      final bytes = base64Decode(base64String);
      print('✅ Decode başarılı! Byte sayısı: ${bytes.length}');
      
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
                                  print('❌ Resim yükleme hatası: $error');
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
      print('❌ Dosya görüntüleme hatası: $e');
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

  Future<void> _dosyaSec() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null) {
        setState(() {
          _secilenDosya = result.files.first;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Dosya seçme hatası: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _tahlilYukle() async {
    if (_secilenDosya == null) return;

    final uid = _kimlikServisi.mevcutKullanici?.uid;
    if (uid == null) return;

    setState(() {
      _yukleniyor = true;
    });

    try {
      // Dosya boyutu kontrolü (max 1MB = 1048576 bytes)
      if (_secilenDosya!.size > 1048576) {
        throw Exception('Dosya boyutu çok büyük! Maksimum 1MB olmalıdır.');
      }

      // Dosyayı base64'e çevir
      File dosya = File(_secilenDosya!.path!);
      final bytes = await dosya.readAsBytes();
      
      print('📁 Dosya boyutu: ${bytes.length} bytes');
      
      final base64String = base64Encode(bytes);
      
      print('📝 Base64 uzunluğu: ${base64String.length} karakterler');
      print('📝 İlk 100 karakter: ${base64String.substring(0, base64String.length > 100 ? 100 : base64String.length)}');

      // Firestore'a kaydet
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(uid)
          .collection('tahliller')
          .add({
        'dosyaAdi': _secilenDosya!.name,
        'dosyaIcerik': base64String,
        'dosyaTuru': _secilenDosya!.extension ?? '',
        'dosyaBoyutu': _secilenDosya!.size,
        'yuklemeTarihi': FieldValue.serverTimestamp(),
      });

      print('✅ Firestore\'a kaydedildi');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Tahlil başarıyla yüklendi"),
            backgroundColor: Colors.green,
          ),
        );
        
        setState(() {
          _secilenDosya = null;
        });
      }
    } catch (e) {
      print('❌ Yükleme hatası: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Yükleme hatası: ${e.toString()}"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _yukleniyor = false;
        });
      }
    }
  }

  Future<void> _tahlilSil(String docId) async {
    final uid = _kimlikServisi.mevcutKullanici?.uid;
    if (uid == null) return;

    try {
      // Sadece Firestore'dan sil (artık Storage kullanmıyoruz)
      await FirebaseFirestore.instance
          .collection('kullanicilar')
          .doc(uid)
          .collection('tahliller')
          .doc(docId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Tahlil silindi"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Silme hatası: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
