import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/doktor_dogrulama_servisi.dart';
import '../utils/validators.dart';
import '../widgets/sifre_gucu_gostergesi.dart';

class KayitSayfasi extends StatefulWidget {
  const KayitSayfasi({super.key});

  @override
  State<KayitSayfasi> createState() => _KayitSayfasiState();
}

class _KayitSayfasiState extends State<KayitSayfasi> with SingleTickerProviderStateMixin {
  late TabController _sekmeKontrolcusu;
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final DoktorDogrulamaServisi _doktorDogrulamaServisi = DoktorDogrulamaServisi();
  final _formAnahtari = GlobalKey<FormState>();

  final _adKontrolcusu = TextEditingController();
  final _soyadKontrolcusu = TextEditingController();
  final _tcKontrolcusu = TextEditingController();
  final _telefonKontrolcusu = TextEditingController();
  final _epostaKontrolcusu = TextEditingController();
  final _sifreKontrolcusu = TextEditingController();
  final _dogumTarihiKontrolcusu = TextEditingController();
  final _diplomaKontrolcusu = TextEditingController();

  String _mevcutSifre = '';
  final Color anaRenk = const Color(0xFF800020);

  // Ünvan listesi
  final List<String> _unvanlar = [
    'Uzman',
    'Doçent',
    'Profesör',
  ];
  String? _secilenUnvan;

  // Uzmanlık alanları listesi
  final List<String> _uzmanlikAlanlari = [
    'Kardiyoloji',
    'Nöroloji',
    'Ortopedi',
    'Dahiliye',
    'Pediatri',
    'Göz Hastalıkları',
    'KBB',
    'Dermatoloji',
    'Psikiyatri',
    'Üroloji',
    'Kadın Hastalıkları',
    'Genel Cerrahi',
  ];

  String? _secilenUzmanlik;

  @override
  void initState() {
    super.initState();
    _sekmeKontrolcusu = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _sekmeKontrolcusu.dispose();
    _adKontrolcusu.dispose(); 
    _soyadKontrolcusu.dispose();
    _tcKontrolcusu.dispose(); 
    _telefonKontrolcusu.dispose();
    _epostaKontrolcusu.dispose(); 
    _sifreKontrolcusu.dispose();
    _dogumTarihiKontrolcusu.dispose(); 
    _diplomaKontrolcusu.dispose();
    super.dispose();
  }

  Future<void> _tarihSec(BuildContext context) async {
    final DateTime? secilen = await showDatePicker(
      context: context,
      initialDate: DateTime(1990),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: ColorScheme.light(primary: anaRenk)),
          child: child!,
        );
      },
    );
    if (secilen != null) {
      setState(() {
        _dogumTarihiKontrolcusu.text = "${secilen.day}/${secilen.month}/${secilen.year}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Force light theme for register screen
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
          title: const Text("Yeni Hesap Oluştur"),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade300, width: 1),
                  ),
                ),
                child: TabBar(
                  controller: _sekmeKontrolcusu,
                  indicatorColor: anaRenk,
                  indicatorWeight: 3,
                  labelColor: anaRenk,
                  unselectedLabelColor: Colors.grey[600],
                  labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
                  tabs: const [
                    Tab(text: "Hasta Kaydı"),
                    Tab(text: "Doktor Kaydı"),
                  ],
                ),
              ),
              
              Expanded(
                child: Form(
                  key: _formAnahtari,
                  child: TabBarView(
                    controller: _sekmeKontrolcusu,
                    children: [
                      _formIcerigiOlustur(doktorMu: false),
                      _formIcerigiOlustur(doktorMu: true),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formIcerigiOlustur({required bool doktorMu}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _girdiAlani(_adKontrolcusu, "Ad", Icons.person)),
              const SizedBox(width: 10),
              Expanded(child: _girdiAlani(_soyadKontrolcusu, "Soyad", Icons.person_outline)),
            ],
          ),
          const SizedBox(height: 15),
          
          // TC Kimlik No with validator
          TextFormField(
            controller: _tcKontrolcusu,
            keyboardType: TextInputType.number,
            inputFormatters: [TcKimlikNoInputFormatter()],
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              labelText: "TC Kimlik No",
              labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: Icon(Icons.badge, color: anaRenk),
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.redAccent, width: 1),
              ),
            ),
            validator: Validators.tcKimlikNoValidator,
          ),
          const SizedBox(height: 15),
          
          TextFormField(
            controller: _dogumTarihiKontrolcusu,
            readOnly: true,
            onTap: () => _tarihSec(context),
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              labelText: "Doğum Tarihi",
              labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: Icon(Icons.calendar_today, color: anaRenk),
              suffixIcon: Icon(Icons.arrow_drop_down, color: Colors.grey[600]),
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
            ),
            validator: (v) => v!.isEmpty ? "Zorunlu alan" : null,
          ),
          const SizedBox(height: 15),

          // Telefon with +90 prefix
          TextFormField(
            controller: _telefonKontrolcusu,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              TelefonInputFormatter(),
            ],
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              labelText: "Telefon",
              labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: Icon(Icons.phone, color: anaRenk),
              prefixText: "+90 ",
              prefixStyle: const TextStyle(color: Colors.black87, fontSize: 16),
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.redAccent, width: 1),
              ),
            ),
            validator: Validators.telefonValidator,
          ),
          const SizedBox(height: 15),
          
          if (doktorMu) ...[
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: anaRenk.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: anaRenk.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Mesleki Bilgiler", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _girdiAlani(_diplomaKontrolcusu, "Diploma No", Icons.school, sayisalMi: true),
                  const SizedBox(height: 15),
                  
                  // Ünvan Seçici
                  DropdownButtonFormField<String>(
                    value: _secilenUnvan,
                    style: const TextStyle(color: Colors.black87),
                    dropdownColor: Colors.white,
                    decoration: InputDecoration(
                      labelText: "Ünvan",
                      labelStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: Icon(Icons.workspace_premium, color: anaRenk),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: anaRenk, width: 2),
                      ),
                    ),
                    items: _unvanlar.map((unvan) {
                      return DropdownMenuItem(value: unvan, child: Text(unvan, style: const TextStyle(color: Colors.black87)));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _secilenUnvan = value;
                      });
                    },
                    validator: (v) => v == null ? "Ünvan seçiniz" : null,
                  ),
                  const SizedBox(height: 15),
                  
                  // Uzmanlık Alanı Seçici
                  DropdownButtonFormField<String>(
                    value: _secilenUzmanlik,
                    style: const TextStyle(color: Colors.black87),
                    dropdownColor: Colors.white,
                    decoration: InputDecoration(
                      labelText: "Uzmanlık Alanı",
                      labelStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: Icon(Icons.medical_services, color: anaRenk),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: anaRenk, width: 2),
                      ),
                    ),
                    items: _uzmanlikAlanlari.map((uzmanlik) {
                      return DropdownMenuItem(value: uzmanlik, child: Text(uzmanlik, style: const TextStyle(color: Colors.black87)));
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _secilenUzmanlik = value;
                      });
                    },
                    validator: (v) => v == null ? "Uzmanlık alanı seçiniz" : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
          ],

          // E-posta with validator
          TextFormField(
            controller: _epostaKontrolcusu,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              labelText: "E-posta",
              labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: Icon(Icons.email, color: anaRenk),
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.redAccent, width: 1),
              ),
            ),
            validator: Validators.emailValidator,
          ),
          const SizedBox(height: 15),
          
          // Şifre with strength indicator
          TextFormField(
            controller: _sifreKontrolcusu,
            obscureText: true,
            style: const TextStyle(color: Colors.black87),
            decoration: InputDecoration(
              labelText: "Şifre",
              labelStyle: const TextStyle(color: Colors.grey),
              prefixIcon: Icon(Icons.lock, color: anaRenk),
              filled: true,
              fillColor: Colors.grey[50],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: anaRenk, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.redAccent, width: 1),
              ),
            ),
            onChanged: (value) {
              setState(() {
                _mevcutSifre = value;
              });
            },
            validator: Validators.passwordValidator,
          ),
          
          // Password strength indicator
          SifreGucuGostergesi(password: _mevcutSifre),


          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _kayitIsleminiTamamla(doktorMu),
              child: Text(
                doktorMu ? "Doktor Olarak Kayıt Ol" : "Hasta Olarak Kayıt Ol",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _girdiAlani(TextEditingController controller, String etiket, IconData ikon, 
      {bool sifreMi = false, bool sayisalMi = false, int? maxKarakter}) {
    return TextFormField(
      controller: controller,
      obscureText: sifreMi,
      keyboardType: sayisalMi ? TextInputType.number : TextInputType.text,
      maxLength: maxKarakter,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        labelText: etiket,
        labelStyle: const TextStyle(color: Colors.grey),
        prefixIcon: Icon(ikon, color: anaRenk),
        counterText: "",
        counterStyle: TextStyle(color: Colors.grey[600]),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: anaRenk, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
      ),
      validator: (deger) {
        if (deger == null || deger.isEmpty) return "$etiket boş bırakılamaz";
        if (sayisalMi && maxKarakter != null && deger.length != maxKarakter) return "$maxKarakter haneli olmalı";
        return null;
      },
    );
  }

  void _kayitIsleminiTamamla(bool doktorMu) async {
    if (_formAnahtari.currentState!.validate()) {
      try {
        showDialog(
          context: context, 
          barrierDismissible: false,
          builder: (c) => Center(child: CircularProgressIndicator(color: anaRenk))
        );

        Map<String, dynamic> veriler = {
          'ad': _adKontrolcusu.text.trim(),
          'soyad': _soyadKontrolcusu.text.trim(),
          'tcNo': _tcKontrolcusu.text.trim(),
          'telefon': '+90${_telefonKontrolcusu.text.trim().replaceAll(' ', '')}',
          'dogumTarihi': _dogumTarihiKontrolcusu.text.trim(),
        };

        if (doktorMu) {
          // Doktor kayıt öncesi dataset doğrulaması
          print('🔍 Doktor bilgileri dataset ile kontrol ediliyor...');
          
          final dogrulamaYaniti = await _doktorDogrulamaServisi.doktorDogrula(
            diplomaNo: _diplomaKontrolcusu.text.trim(),
            ad: _adKontrolcusu.text.trim(),
            soyad: _soyadKontrolcusu.text.trim(),
            tcKimlikNo: _tcKontrolcusu.text.trim(),
            unvan: _secilenUnvan!,
            uzmanlik: _secilenUzmanlik!,
          );
          
          if (!dogrulamaYaniti['basarili']) {
            // Doğrulama başarısız - hata mesajı göster
            if (mounted) Navigator.pop(context);
            
            if (mounted) {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 10),
                      const Text("Doğrulama Hatası"),
                    ],
                  ),
                  content: Text(
                    dogrulamaYaniti['hata'] ?? 'Bilgiler datasetteki kayıtla eşleşmedi.',
                    style: const TextStyle(fontSize: 15),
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
            return; // İşlemi sonlandır
          }
          
          print('✅ Doktor bilgileri doğrulandı, kayıt işlemine devam ediliyor...');
          
          veriler['diplomaNo'] = _diplomaKontrolcusu.text.trim();
          veriler['unvan'] = _secilenUnvan; // Ünvan
          veriler['uzmanlik'] = _secilenUzmanlik; // Tek uzmanlık alanı
        }

        await _kimlikServisi.kayitOl(
          eposta: _epostaKontrolcusu.text.trim(),
          sifre: _sifreKontrolcusu.text.trim(),
          rol: doktorMu ? 'doktor' : 'hasta',
          ekBilgiler: veriler,
        );

        // E-posta doğrulama linki gönder
        try {
          await _kimlikServisi.epostaDogrulamaGonder();
        } catch (e) {
          print('E-posta doğrulama gönderimi hatası: $e');
        }

        await _kimlikServisi.cikisYap();

        if (mounted) {
          Navigator.pop(context);
          
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 10),
                  const Text("Kayıt Başarılı!"),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Hesabınız başarıyla oluşturuldu!",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "${_epostaKontrolcusu.text.trim()} adresine bir doğrulama e-postası gönderdik.",
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Lütfen e-postanızı kontrol edin ve hesabınızı doğrulayın. Ardından giriş yapabilirsiniz.",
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
      } catch (hata) {
        if (mounted) Navigator.pop(context);
        
        String hataMesaji = hata.toString()
            .replaceAll('Exception: ', '')
            .replaceAll('FirebaseAuthException: ', '')
            .replaceAll('[firebase_auth/email-already-in-use]', '')
            .replaceAll('[firebase_auth/weak-password]', '')
            .replaceAll('[firebase_auth/invalid-email]', '')
            .trim();
        
        if (hataMesaji.isEmpty || hataMesaji.length > 100) {
          hataMesaji = "Kayıt sırasında bir hata oluştu. Lütfen bilgilerinizi kontrol edip tekrar deneyin.";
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
              duration: const Duration(seconds: 4),
              backgroundColor: Colors.red.shade700,
              behavior: SnackBarBehavior.floating,
            )
          );
        }
      }
    }
  }

}