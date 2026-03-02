import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/tema_servisi.dart';
import 'giris_sayfasi.dart';
import 'profil_duzenle_sayfasi.dart';

class AyarlarSayfasi extends StatefulWidget {
  const AyarlarSayfasi({super.key});

  @override
  State<AyarlarSayfasi> createState() => _AyarlarSayfasiState();
}

class _AyarlarSayfasiState extends State<AyarlarSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  bool _bildirimler = true;
  bool _sesliUyarilar = false;

  @override
  void initState() {
    super.initState();
    _ayarlariYukle();
  }

  Future<void> _ayarlariYukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bildirimler = prefs.getBool('bildirimler') ?? true;
      _sesliUyarilar = prefs.getBool('sesliUyarilar') ?? false;
    });
  }

  Future<void> _ayarKaydet(String anahtar, bool deger) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(anahtar, deger);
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
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (c) => const GirisSayfasi()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final temaServisi = Provider.of<TemaServisi>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ayarlar"),
      ),
      body: ListView(
        children: [
          // Görünüm Bölümü
          _baslikWidget("Görünüm"),
          _ayarTile(
            baslik: "Koyu Tema",
            altBaslik: "Karanlık mod kullan",
            ikon: Icons.dark_mode,
            deger: temaServisi.isDark,
            onChanged: (deger) {
              temaServisi.temaDegistir(deger);
            },
          ),

          const Divider(height: 30),

          // Bildirimler Bölümü
          _baslikWidget("Bildirimler"),
          _ayarTile(
            baslik: "Bildirimler",
            altBaslik: "Ölçüm hatırlatıcıları ve uyarılar",
            ikon: Icons.notifications,
            deger: _bildirimler,
            onChanged: (deger) {
              setState(() => _bildirimler = deger);
              _ayarKaydet('bildirimler', deger);
            },
          ),
          _ayarTile(
            baslik: "Sesli Uyarılar",
            altBaslik: "Kritik değerler için sesli uyarı",
            ikon: Icons.volume_up,
            deger: _sesliUyarilar,
            onChanged: (deger) {
              setState(() => _sesliUyarilar = deger);
              _ayarKaydet('sesliUyarilar', deger);
            },
          ),

          const Divider(height: 30),

          // Uygulama Bölümü
          _baslikWidget("Uygulama"),
          _menuTile(
            baslik: "Gizlilik Politikası",
            ikon: Icons.privacy_tip,
            onTap: () {
              _gizlilikPolitikasiGoster();
            },
          ),
          _menuTile(
            baslik: "Kullanım Koşulları",
            ikon: Icons.description,
            onTap: () {
              _kullanimKosullariGoster();
            },
          ),
          _menuTile(
            baslik: "Hakkında",
            ikon: Icons.info,
            onTap: () {
              _hakkindaGoster();
            },
          ),

          const Divider(height: 30),

          // Hesap Bölümü
          _baslikWidget("Hesap"),
          _menuTile(
            baslik: "Çıkış Yap",
            ikon: Icons.logout,
            onTap: _cikisYap,
            renkli: true,
          ),

          const SizedBox(height: 20),

          // Versiyon Bilgisi
          Center(
            child: Text(
              "Versiyon 1.0.0",
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _baslikWidget(String baslik) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Text(
        baslik,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: anaRenk,
        ),
      ),
    );
  }

  Widget _ayarTile({
    required String baslik,
    required String altBaslik,
    required IconData ikon,
    required bool deger,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Icon(ikon, color: anaRenk),
      title: Text(baslik),
      subtitle: Text(altBaslik, style: const TextStyle(fontSize: 12)),
      trailing: Switch(
        value: deger,
        onChanged: onChanged,
        activeColor: anaRenk,
      ),
    );
  }

  Widget _menuTile({
    required String baslik,
    required IconData ikon,
    required VoidCallback onTap,
    bool renkli = false,
  }) {
    return ListTile(
      leading: Icon(ikon, color: renkli ? anaRenk : Colors.grey[700]),
      title: Text(
        baslik,
        style: TextStyle(
          color: renkli ? anaRenk : null, // null kullanarak tema rengini al
          fontWeight: renkli ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
      onTap: onTap,
    );
  }

  void _gizlilikPolitikasiGoster() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Gizlilik Politikası"),
        content: const SingleChildScrollView(
          child: Text(
            "Bu uygulama, sağlık verilerinizi güvenli bir şekilde saklar ve işler. "
            "Verileriniz Firebase güvenli sunucularında şifrelenerek saklanır. "
            "Verileriniz üçüncü şahıslarla paylaşılmaz.\n\n"
            "Doktorunuz, size atanan hasta olarak verilerinizi görüntüleyebilir.",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tamam"),
          ),
        ],
      ),
    );
  }

  void _kullanimKosullariGoster() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Kullanım Koşulları"),
        content: const SingleChildScrollView(
          child: Text(
            "Bu uygulama, kronik hastaların sağlık verilerini takip etmek için tasarlanmıştır. "
            "Uygulama, tıbbi tavsiye yerine geçmez. "
            "Acil durumlarda lütfen 112'yi arayın.\n\n"
            "Uygulamayı kullanarak bu koşulları kabul etmiş olursunuz.",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tamam"),
          ),
        ],
      ),
    );
  }

  void _hakkindaGoster() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hakkında"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite, size: 60, color: anaRenk),
            const SizedBox(height: 20),
            const Text(
              "Cep Sağlık",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              "Versiyon 1.0.0",
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            const Text(
              "Kronik hastaların sağlık verilerini takip etmek için geliştirilmiş bir uygulamadır.",
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tamam"),
          ),
        ],
      ),
    );
  }
}
