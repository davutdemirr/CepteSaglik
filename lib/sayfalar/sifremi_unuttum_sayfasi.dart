import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SifremiUnuttumSayfasi extends StatefulWidget {
  const SifremiUnuttumSayfasi({super.key});

  @override
  State<SifremiUnuttumSayfasi> createState() => _SifremiUnuttumSayfasiState();
}

class _SifremiUnuttumSayfasiState extends State<SifremiUnuttumSayfasi> {
  final _epostaKontrolcusu = TextEditingController();
  final _formAnahtari = GlobalKey<FormState>();
  final Color anaRenk = const Color(0xFF800020);
  bool _yukleniyor = false;

  @override
  void dispose() {
    _epostaKontrolcusu.dispose();
    super.dispose();
  }

  Future<void> _sifreSifirlamaMailiGonder() async {
    if (!_formAnahtari.currentState!.validate()) return;

    setState(() => _yukleniyor = true);

    try {
      print('🔄 Şifre sıfırlama e-postası gönderiliyor: ${_epostaKontrolcusu.text.trim()}');
      
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: _epostaKontrolcusu.text.trim(),
      );

      print('✅ Şifre sıfırlama e-postası başarıyla gönderildi');

      if (mounted) {
        setState(() => _yukleniyor = false);
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 10),
                const Text("Başarılı"),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Şifre sıfırlama bağlantısı ${_epostaKontrolcusu.text.trim()} adresine gönderildi.",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Lütfen e-postanızı kontrol edin. E-posta gelmezse spam klasörünüzü kontrol etmeyi unutmayın.",
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text("Tamam"),
              ),
            ],
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      print('❌ Firebase Auth hatası: ${e.code} - ${e.message}');
      setState(() => _yukleniyor = false);
      
      String hataMesaji = "Bir hata oluştu.";
      if (e.code == 'user-not-found') {
        hataMesaji = "Bu e-posta adresi ile kayıtlı kullanıcı bulunamadı.";
      } else if (e.code == 'invalid-email') {
        hataMesaji = "Geçersiz e-posta adresi.";
      } else if (e.code == 'too-many-requests') {
        hataMesaji = "Çok fazla deneme yaptınız. Lütfen daha sonra tekrar deneyin.";
      }

      if (mounted) {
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
          ),
        );
      }
    } catch (e) {
      print('❌ Genel hata: $e');
      setState(() => _yukleniyor = false);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                const Expanded(child: Text("Bir hata oluştu. Lütfen tekrar deneyin.")),
              ],
            ),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Force light theme for password reset screen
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
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: anaRenk,
          elevation: 0,
          iconTheme: IconThemeData(color: anaRenk),
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Şifremi Unuttum"),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formAnahtari,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                
                // İkon
                Center(
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: anaRenk.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_reset,
                      size: 50,
                      color: anaRenk,
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Başlık
                const Text(
                  "Şifrenizi mi unuttunuz?",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                // Açıklama
                Text(
                  "E-posta adresinizi girin, size şifre sıfırlama bağlantısı gönderelim.",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),

                const SizedBox(height: 30),

                // E-posta Input
                TextFormField(
                  controller: _epostaKontrolcusu,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: "E-posta Adresi",
                    prefixIcon: Icon(Icons.email, color: anaRenk),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: anaRenk, width: 2),
                    ),
                  ),
                  validator: (deger) {
                    if (deger == null || deger.isEmpty) {
                      return "E-posta adresi boş bırakılamaz";
                    }
                    if (!deger.contains('@')) {
                      return "Geçerli bir e-posta adresi girin";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 30),

                // Gönder Butonu
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _yukleniyor ? null : _sifreSifirlamaMailiGonder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: anaRenk,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _yukleniyor
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            "Sıfırlama Bağlantısı Gönder",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 20),

                // Geri Dön
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "Giriş sayfasına dön",
                      style: TextStyle(color: anaRenk),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
