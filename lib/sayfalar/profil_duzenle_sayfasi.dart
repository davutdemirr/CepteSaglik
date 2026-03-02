import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../servisler/kimlik_servisi.dart';

class ProfilDuzenleSayfasi extends StatefulWidget {
  const ProfilDuzenleSayfasi({super.key});

  @override
  State<ProfilDuzenleSayfasi> createState() => _ProfilDuzenleSayfasiState();
}

class _ProfilDuzenleSayfasiState extends State<ProfilDuzenleSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  final TextEditingController _adController = TextEditingController();
  final TextEditingController _soyadController = TextEditingController();
  final TextEditingController _telefonController = TextEditingController();
  final TextEditingController _hakkimdaController = TextEditingController();
  
  bool _yukleniyor = true;
  bool _kaydediliyor = false;

  @override
  void initState() {
    super.initState();
    _bilgileriYukle();
  }

  @override
  void dispose() {
    _adController.dispose();
    _soyadController.dispose();
    _telefonController.dispose();
    _hakkimdaController.dispose();
    super.dispose();
  }

  Future<void> _bilgileriYukle() async {
    try {
      final uid = _kimlikServisi.mevcutKullanici?.uid;
      if (uid != null) {
        final bilgiler = await _kimlikServisi.kullaniciBilgileriniGetir(uid);
        if (bilgiler != null && mounted) {
          setState(() {
            _adController.text = bilgiler['ad'] ?? '';
            _soyadController.text = bilgiler['soyad'] ?? '';
            _telefonController.text = bilgiler['telefon'] ?? '';
            _hakkimdaController.text = bilgiler['hakkimda'] ?? '';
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

  Future<void> _bilgileriKaydet() async {
    if (_adController.text.trim().isEmpty || _soyadController.text.trim().isEmpty) {
      _mesajGoster('Ad ve soyad boş bırakılamaz', hata: true);
      return;
    }

    setState(() => _kaydediliyor = true);

    try {
      final uid = _kimlikServisi.mevcutKullanici?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance.collection('kullanicilar').doc(uid).update({
          'ad': _adController.text.trim(),
          'soyad': _soyadController.text.trim(),
          'telefon': _telefonController.text.trim(),
          'hakkimda': _hakkimdaController.text.trim(),
        });

        if (mounted) {
          _mesajGoster('✅ Profil başarıyla güncellendi!');
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        _mesajGoster('Hata: ${e.toString()}', hata: true);
      }
    } finally {
      if (mounted) {
        setState(() => _kaydediliyor = false);
      }
    }
  }

  void _mesajGoster(String mesaj, {bool hata = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: hata ? Colors.red[700] : Colors.green[700],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Bilgilerim'),
        actions: [
          if (!_yukleniyor)
            IconButton(
              icon: _kaydediliyor
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save),
              onPressed: _kaydediliyor ? null : _bilgileriKaydet,
            ),
        ],
      ),
      body: _yukleniyor
          ? Center(child: CircularProgressIndicator(color: anaRenk))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Temel Bilgiler',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _adController,
                    decoration: InputDecoration(
                      labelText: 'Ad *',
                      prefixIcon: Icon(Icons.person, color: anaRenk),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: anaRenk, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _soyadController,
                    decoration: InputDecoration(
                      labelText: 'Soyad *',
                      prefixIcon: Icon(Icons.person_outline, color: anaRenk),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: anaRenk, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _telefonController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Telefon',
                      prefixIcon: Icon(Icons.phone, color: anaRenk),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: anaRenk, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  const Text(
                    'Hakkımda',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Kendiniz hakkında bilgi girin. Bu bilgi doktorlarınız/hastalarınız tarafından görülebilir.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  
                  TextField(
                    controller: _hakkimdaController,
                    maxLines: 6,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: 'Örn: Kronik hastalıklarım, alerjilerim, kullandığım ilaçlar...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: anaRenk, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _kaydediliyor ? null : _bilgileriKaydet,
                      icon: _kaydediliyor
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save, color: Colors.white),
                      label: Text(
                        _kaydediliyor ? 'Kaydediliyor...' : 'Kaydet',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: anaRenk,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
