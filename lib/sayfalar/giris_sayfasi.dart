import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../servisler/kimlik_servisi.dart';
import 'kayit_sayfasi.dart';
import 'hasta_ana_sayfa.dart';
import 'doktor_ana_sayfa.dart';
import 'sifremi_unuttum_sayfasi.dart';

class GirisSayfasi extends StatefulWidget {
  const GirisSayfasi({super.key});

  @override
  State<GirisSayfasi> createState() => _GirisSayfasiState();
}

class _GirisSayfasiState extends State<GirisSayfasi> with SingleTickerProviderStateMixin {
  late TabController _sekmeKontrolcusu;
  final KimlikServisi _kimlikServisi = KimlikServisi();
  
  final Color anaRenk = const Color(0xFF67021D); // Logodaki ana bordo renk tonu 

  final _epostaKontrolcusu = TextEditingController();
  final _sifreKontrolcusu = TextEditingController();
  
  bool _beniHatirla = false;
  bool _yukleniyor = true;

  @override
  void initState() {
    super.initState();
    _sekmeKontrolcusu = TabController(length: 2, vsync: this);
    _kaydedilmisKullaniciKontrol();
  }

  Future<void> _kaydedilmisKullaniciKontrol() async {
    final prefs = await SharedPreferences.getInstance();
    final beniHatirla = prefs.getBool('beniHatirla') ?? false;
    
    if (beniHatirla && mounted) {
      final kullanici = _kimlikServisi.mevcutKullanici;
      if (kullanici != null) {
        final rol = prefs.getString('rol') ?? 'hasta';
        if (rol == 'doktor') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const DoktorAnaSayfa()));
        } else {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const HastaAnaSayfa()));
        }
        return;
      }
    }
    
    setState(() {
      _yukleniyor = false;
    });
  }

  @override
  void dispose() {
    _sekmeKontrolcusu.dispose();
    _epostaKontrolcusu.dispose();
    _sifreKontrolcusu.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_yukleniyor) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: anaRenk),
        ),
      );
    }

    var ekranBoyutu = MediaQuery.of(context).size;

    // Force light theme for login screen
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          seedColor: anaRenk,
          primary: anaRenk,
          brightness: Brightness.light,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          child: Column(
            children: [
              Stack(
                children: [
                  Container(
                    height: ekranBoyutu.height * 0.35,
                    decoration: BoxDecoration(
                      color: anaRenk,
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(50),
                        bottomRight: Radius.circular(50),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: anaRenk.withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Image.asset(
                              'assets/logo_beyaz.jpg',
                              height: 150,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: TabBar(
                  controller: _sekmeKontrolcusu,
                  indicator: UnderlineTabIndicator(
                    borderSide: BorderSide(color: anaRenk, width: 3),
                    insets: const EdgeInsets.symmetric(horizontal: 40),
                  ),
                  labelColor: anaRenk,
                  unselectedLabelColor: Colors.grey[600],
                  labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
                  dividerColor: Colors.transparent,
                  tabs: const [
                    Tab(text: "Hasta Girişi"),
                    Tab(text: "Doktor Girişi"),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                height: 500, 
                child: TabBarView(
                  controller: _sekmeKontrolcusu,
                  children: [
                    _girisFormuOlustur("Hasta"),
                    _girisFormuOlustur("Doktor"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _girisFormuOlustur(String kullaniciTipi) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          Text("$kullaniciTipi paneline hoş geldiniz", style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 25),
          
          TextField(
            controller: _epostaKontrolcusu,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              labelText: "E-posta Adresi",
              labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.email_outlined, color: Colors.grey),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.grey, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.grey, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          TextField(
            controller: _sifreKontrolcusu,
            obscureText: true,
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              labelText: "Şifre",
              labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.grey, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.grey, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
            ),
          ),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Checkbox(
                    value: _beniHatirla,
                    onChanged: (deger) {
                      setState(() {
                        _beniHatirla = deger ?? false;
                      });
                    },
                    activeColor: anaRenk,
                  ),
                  const Text("Beni Hatırla"),
                ],
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const SifremiUnuttumSayfasi()),
                  );
                },
                child: Text("Şifremi Unuttum", style: TextStyle(color: anaRenk)),
              ),
            ],
          ),
          
          const SizedBox(height: 10),
          
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _girisIslemiYap(kullaniciTipi),
              child: const Text("Giriş Yap", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Hesabınız yok mu?", style: TextStyle(color: Colors.grey[600])),
              TextButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const KayitSayfasi()));
                },
                child: Text("Kayıt Ol", style: TextStyle(color: anaRenk, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _girisIslemiYap(String kullaniciTipi) async {
    if (_epostaKontrolcusu.text.isEmpty || _sifreKontrolcusu.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen bilgileri eksiksiz girin.")));
      return;
    }

    try {
      showDialog(
        context: context, 
        barrierDismissible: false,
        builder: (c) => Center(child: CircularProgressIndicator(color: anaRenk))
      );

      final kullanici = await _kimlikServisi.girisYap(
        _epostaKontrolcusu.text.trim(),
        _sifreKontrolcusu.text.trim(),
      );

      if (mounted) Navigator.pop(context);

      if (kullanici != null) {
        String rol = await _kimlikServisi.kullaniciRolunuGetir(kullanici.uid);
        String beklenenRol = (kullaniciTipi == "Doktor") ? "doktor" : "hasta";
        
        if (rol != beklenenRol) {
           if(mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
               SnackBar(content: Text("Hata: Bu hesaba $kullaniciTipi girişinden erişilemez. Diğer sekmeyi deneyin."))
             );
             await _kimlikServisi.cikisYap();
           }
           return;
        }

        if (_beniHatirla) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('beniHatirla', true);
          await prefs.setString('eposta', _epostaKontrolcusu.text.trim());
          await prefs.setString('rol', beklenenRol);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Giriş Başarılı!")));
          
          if (beklenenRol == "doktor") {
             Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const DoktorAnaSayfa()));
          } else {
             Navigator.pushReplacement(context, MaterialPageRoute(builder: (c) => const HastaAnaSayfa()));
          }
        }
      }
    } catch (e) {
      if (mounted) {
        if (Navigator.canPop(context)) Navigator.pop(context);
        
        String hataMesaji = e.toString();
        
        if (hataMesaji.contains('user-not-found') || hataMesaji.contains('INVALID_LOGIN_CREDENTIALS')) {
          hataMesaji = "E-posta veya şifre hatalı. Lütfen tekrar deneyin.";
        } else if (hataMesaji.contains('wrong-password')) {
          hataMesaji = "Şifre hatalı. Lütfen tekrar deneyin.";
        } else if (hataMesaji.contains('invalid-email')) {
          hataMesaji = "Geçersiz e-posta adresi.";
        } else if (hataMesaji.contains('network')) {
          hataMesaji = "İnternet bağlantısı yok.";
        } else {
          hataMesaji = "Giriş başarısız. Lütfen bilgilerinizi kontrol edin.";
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(hataMesaji)),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          )
        );
      }
    }
  }
}