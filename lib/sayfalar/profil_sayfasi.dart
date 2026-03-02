import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../servisler/kimlik_servisi.dart';
import 'ayarlar_sayfasi.dart';
import 'profil_duzenle_sayfasi.dart';

class ProfilSayfasi extends StatefulWidget {
  const ProfilSayfasi({super.key});

  @override
  State<ProfilSayfasi> createState() => _ProfilSayfasiState();
}

class _ProfilSayfasiState extends State<ProfilSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  Map<String, dynamic>? _kullaniciBilgileri;
  bool _yukleniyor = true;

  @override
  void initState() {
    super.initState();
    _bilgileriYukle();
  }

  Future<void> _bilgileriYukle() async {
    try {
      final uid = _kimlikServisi.mevcutKullanici?.uid;
      if (uid != null) {
        final bilgiler = await _kimlikServisi.kullaniciBilgileriniGetir(uid);
        if (mounted) {
          setState(() {
            _kullaniciBilgileri = bilgiler;
            _yukleniyor = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _yukleniyor = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_yukleniyor) {
      return Scaffold(
        appBar: AppBar(title: const Text("Profil")),
        body: Center(child: CircularProgressIndicator(color: anaRenk)),
      );
    }

    final ad = _kullaniciBilgileri?['ad'] ?? '';
    final soyad = _kullaniciBilgileri?['soyad'] ?? '';
    final eposta = _kullaniciBilgileri?['eposta'] ?? '';
    final telefon = _kullaniciBilgileri?['telefon'] ?? '';
    final tcNo = _kullaniciBilgileri?['tcNo'] ?? '';
    final dogumTarihi = _kullaniciBilgileri?['dogumTarihi'] ?? '';
    final rol = _kullaniciBilgileri?['rol'] ?? 'hasta';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profil"),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const AyarlarSayfasi()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profil Kartı
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [anaRenk, anaRenk.withOpacity(0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              child: Column(
                children: [
                  // Profil Fotoğrafı
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: Center(
                      child: Text(
                        ad.isNotEmpty ? ad[0].toUpperCase() : '?',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: anaRenk,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  // Ad Soyad
                  Text(
                    "$ad $soyad",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 5),
                  // Rol
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      rol == 'doktor' ? 'Doktor' : 'Hasta',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bilgiler Listesi
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Kişisel Bilgiler",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  _bilgiKarti("E-posta", eposta, Icons.email),
                  _bilgiKarti("Telefon", telefon, Icons.phone),
                  _bilgiKarti("TC Kimlik No", tcNo, Icons.badge),
                  _bilgiKarti("Doğum Tarihi", dogumTarihi, Icons.cake),
                  
                  if (rol == 'doktor') ...[
                    const SizedBox(height: 20),
                    const Text(
                      "Mesleki Bilgiler",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 15),
                    _bilgiKarti(
                      "Uzmanlık",
                      _kullaniciBilgileri?['uzmanlik'] ?? '',
                      Icons.medical_services,
                    ),
                    _bilgiKarti(
                      "Diploma No",
                      _kullaniciBilgileri?['diplomaNo'] ?? '',
                      Icons.school,
                    ),
                  ],

                  const SizedBox(height: 20),
                  
                  // Hakkımda Bölümü
                  const Text(
                    "Hakkımda",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200),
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
                                child: Icon(Icons.info_outline, color: anaRenk, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _kullaniciBilgileri?['hakkimda']?.toString().isEmpty ?? true
                                      ? 'Henüz hakkımda bilgisi eklenmemiş'
                                      : _kullaniciBilgileri!['hakkimda'],
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _kullaniciBilgileri?['hakkimda']?.toString().isEmpty ?? true
                                        ? Colors.grey[600]
                                        : Theme.of(context).textTheme.bodyMedium?.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                  
                  // Düzenle Butonu
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (c) => const ProfilDuzenleSayfasi()),
                        );
                        // Profil düzenlemeden döndükten sonra bilgileri yenile
                        _bilgileriYukle();
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text("Profili Düzenle"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: anaRenk,
                        side: BorderSide(color: anaRenk),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bilgiKarti(String baslik, String deger, IconData ikon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: anaRenk.withOpacity(0.1),
          child: Icon(ikon, color: anaRenk, size: 20),
        ),
        title: Text(
          baslik,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        subtitle: Text(
          deger.isEmpty ? 'Belirtilmemiş' : deger,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ),
    );
  }
}
