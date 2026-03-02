import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// UYARI: Bu script sadece test/development amaçlı kullanılmalıdır!
/// Gerçek uygulamalarda kullanıcılar kendi kayıtlarını oluşturmalıdır.
class DoktorTopluKayitServisi {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Tüm doktorları otomatik kaydet
  Future<Map<String, dynamic>> doktorlariKaydet() async {
    try {
      // JSON dosyasından dataset'i oku
      final jsonString =
          await rootBundle.loadString('assets/doktor_dataset.json');
      final List<dynamic> doktorlar = json.decode(jsonString);

      print('🚀 ${doktorlar.length} doktor kaydediliyor...\n');

      int basarili = 0;
      int basarisiz = 0;
      List<String> hatalar = [];

      for (var i = 0; i < doktorlar.length; i++) {
        final doktor = doktorlar[i] as Map<String, dynamic>;
        final email = _emailOlustur(doktor['ad'], doktor['soyad']);
        final sifre = '123456';

        try {
          print(
              '[${i + 1}/${doktorlar.length}] Kaydediliyor: ${doktor['ad']} ${doktor['soyad']}');

          // 1. Firebase Authentication'a kullanıcı oluştur
          final userCredential = await _auth.createUserWithEmailAndPassword(
            email: email,
            password: sifre,
          );

          final uid = userCredential.user!.uid;

          // 2. Firestore'a doktor bilgilerini kaydet
          await _firestore.collection('kullanicilar').doc(uid).set({
            'ad': doktor['ad'],
            'soyad': doktor['soyad'],
            'eposta': email,
            'rol': 'doktor',
            'unvan': doktor['unvan'],
            'uzmanlik': doktor['uzmanlik'],
            'diplomaNo': doktor['diplomaNo'],
            'mezunOlduguOkul': doktor['mezunOlduguOkul'],
            'mezuniyetYili': doktor['mezuniyetYili'],
            'telefon': doktor['telefon'],
            'olusturulmaTarihi': FieldValue.serverTimestamp(),
            'doktorlarim': [],
            'hastalarim': [],
          });

          print('   ✅ Başarılı: $email');
          basarili++;

          // Rate limiting için bekle
          await Future.delayed(const Duration(milliseconds: 500));
        } catch (e) {
          print('   ❌ Hata: $email - ${e.toString()}');
          hatalar.add('$email: ${e.toString()}');
          basarisiz++;
        }
      }

      print('\n📊 Özet:');
      print('   ✅ Başarılı: $basarili');
      print('   ❌ Başarısız: $basarisiz');
      print('   📝 Toplam: ${doktorlar.length}');

      return {
        'basarili': basarili,
        'basarisiz': basarisiz,
        'toplam': doktorlar.length,
        'hatalar': hatalar,
      };
    } catch (e) {
      print('❌ Genel hata: $e');
      return {
        'basarili': 0,
        'basarisiz': 0,
        'toplam': 0,
        'hata': e.toString(),
      };
    }
  }

  /// Email adresi oluştur: ad.soyad@gmail.com formatında
  String _emailOlustur(String ad, String soyad) {
    final adTemiz = _turkceKarakterTemizle(ad.toLowerCase());
    final soyadTemiz = _turkceKarakterTemizle(soyad.toLowerCase());
    return '$adTemiz.$soyadTemiz@gmail.com';
  }

  /// Türkçe karakterleri İngilizce'ye çevir
  String _turkceKarakterTemizle(String metin) {
    return metin
        .replaceAll('ç', 'c')
        .replaceAll('ğ', 'g')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ş', 's')
        .replaceAll('ü', 'u')
        .replaceAll('İ', 'i');
  }
}
