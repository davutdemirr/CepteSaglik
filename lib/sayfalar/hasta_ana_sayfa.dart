import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/veri_servisi.dart';
import 'giris_sayfasi.dart';
import 'hasta_veri_giris_sayfasi.dart';
import 'hasta_gecmis_sayfasi.dart';
import 'profil_sayfasi.dart';
import 'ilac_takip_sayfasi.dart';
import 'doktor_listesi_sayfasi.dart';
import 'hastanin_doktorlari_sayfasi.dart';
import 'tahlil_yukleme_sayfasi.dart';
import 'hasta_randevular_sayfasi.dart';
import 'randevu_al_sayfasi.dart';
import 'ayarlar_sayfasi.dart';

class HastaAnaSayfa extends StatefulWidget {
  const HastaAnaSayfa({super.key});

  @override
  State<HastaAnaSayfa> createState() => _HastaAnaSayfaState();
}

class _HastaAnaSayfaState extends State<HastaAnaSayfa> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final VeriServisi _veriServisi = VeriServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  String _kullaniciAdi = "Kullanıcı";
  bool _yukleniyor = true;

  @override
  void initState() {
    super.initState();
    _kullaniciBilgileriniYukle();
  }

  Future<void> _kullaniciBilgileriniYukle() async {
    try {
      final uid = _kimlikServisi.mevcutKullanici?.uid;
      if (uid != null) {
        final bilgiler = await _kimlikServisi.kullaniciBilgileriniGetir(uid);
        if (bilgiler != null && mounted) {
          setState(() {
            _kullaniciAdi = "${bilgiler['ad'] ?? ''} ${bilgiler['soyad'] ?? ''}".trim();
            if (_kullaniciAdi.isEmpty) _kullaniciAdi = "Kullanıcı";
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

  Future<void> _cikisYap() async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Çıkış Yap"),
        content: const Text("Çıkış yapmak istediğinizden emin misiniz?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("İptal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text("Çıkış Yap", style: TextStyle(color: anaRenk)),
          ),
        ],
      ),
    );

    if (onay == true && mounted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('beniHatirla');
      await prefs.remove('eposta');
      await prefs.remove('rol');
      
      await _kimlikServisi.cikisYap();
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (c) => const GirisSayfasi()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _kimlikServisi.mevcutKullanici?.uid ?? '';
    
    return Scaffold(
      appBar: AppBar(
        title: _yukleniyor
            ? const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Merhaba,", style: TextStyle(fontSize: 14, color: Colors.grey)),
                  Text("Yükleniyor...", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Merhaba,", style: TextStyle(fontSize: 14, color: Colors.grey)),
                  Text(_kullaniciAdi, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Çıkış Yap',
            onPressed: _cikisYap,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.1,
          children: [
            _menuKarti(
              baslik: "Tansiyon\nEkle",
              ikon: Icons.favorite,
              tiklandiginda: () => _veriGirisSayfasinaGit("Tansiyon"),
            ),
            _menuKarti(
              baslik: "Şeker\nEkle",
              ikon: Icons.water_drop,
              tiklandiginda: () => _veriGirisSayfasinaGit("Şeker"),
            ),
            _menuKarti(
              baslik: "Doktor\nBul",
              ikon: Icons.search,
              tiklandiginda: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const DoktorListesiSayfasi()));
              },
            ),
            _menuKarti(
              baslik: "Doktorlarım",
              ikon: Icons.medical_services,
              tiklandiginda: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const HastaninDoktorlariSayfasi()));
              },
            ),
            _menuKarti(
              baslik: "Tahlil\nYükle",
              ikon: Icons.file_upload,
              tiklandiginda: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const TahlilYuklemeSayfasi()));
              },
            ),
            _menuKarti(
              baslik: "İlaç\nTakibi",
              ikon: Icons.medication,
              tiklandiginda: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const IlacTakipSayfasi()));
              },
            ),
            _menuKarti(
              baslik: "Randevu\nlarım",
              ikon: Icons.calendar_today,
              tiklandiginda: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const HastaRandevularSayfasi()));
              },
            ),
            _menuKarti(
              baslik: "Randevu\nAl",
              ikon: Icons.add_circle,
              tiklandiginda: () {
                Navigator.push(context, MaterialPageRoute(builder: (c) => const RandevuAlSayfasi()));
              },
            ),
          ],
        ),
      ),
      // Alt Navigasyon
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: anaRenk,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const HastaGecmisSayfasi()));
          } else if (index == 2) {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const ProfilSayfasi()));
          } else if (index == 3) {
            Navigator.push(context, MaterialPageRoute(builder: (c) => const AyarlarSayfasi()));
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Ana Sayfa"),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: "Geçmiş"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profil"),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Ayarlar"),
        ],
      ),
    );
  }

  Widget _menuKarti({required String baslik, required IconData ikon, required VoidCallback tiklandiginda}) {
    return InkWell(
      onTap: tiklandiginda,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(ikon, size: 40, color: anaRenk),
            const SizedBox(height: 10),
            Text(
              baslik,
              textAlign: TextAlign.center,
              style: TextStyle(color: anaRenk, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  void _veriGirisSayfasinaGit(String tur) {
    Navigator.push(context, MaterialPageRoute(builder: (c) => HastaVeriGirisSayfasi(veriTuru: tur)));
  }
}