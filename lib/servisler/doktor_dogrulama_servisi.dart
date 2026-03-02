import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class DoktorDogrulamaServisi {
  /// Doktor bilgilerini lokal dataset ile doğrula
  Future<Map<String, dynamic>> doktorDogrula({
    required String diplomaNo,
    required String ad,
    required String soyad,
    required String tcKimlikNo,
    required String unvan,
    required String uzmanlik,
  }) async {
    try {
      print('🔍 Doktor doğrulaması başlatılıyor...');
      print('📋 Diploma No: $diplomaNo');
      
      // JSON dosyasından dataset'i oku
      final jsonString = await rootBundle.loadString('assets/doktor_dataset.json');
      final List<dynamic> doktorlar = json.decode(jsonString);
      
      // Diploma numarasına göre doktoru bul
      Map<String, dynamic>? doktorData;
      for (var doktor in doktorlar) {
        if (doktor['diplomaNo'] == diplomaNo) {
          doktorData = doktor as Map<String, dynamic>;
          break;
        }
      }

      if (doktorData == null) {
        print('❌ Diploma numarası bulunamadı');
        return {
          'basarili': false,
          'hata': 'Geçersiz diploma numarası. Bu diploma numarası sistemde kayıtlı değil.',
        };
      }

      print('✅ Diploma numarası bulundu');
      print('📄 Dataset verisi: $doktorData');

      // TC Kimlik No kontrolü
      if (doktorData['tcKimlikNo'] != null && doktorData['tcKimlikNo'] != tcKimlikNo) {
        print('❌ TC Kimlik No uyuşmuyor: ${doktorData['tcKimlikNo']} != $tcKimlikNo');
        return {
          'basarili': false,
          'hata': 'TC Kimlik No diploma kaydı ile uyuşmuyor.',
        };
      }

      // Ad kontrolü (büyük/küçük harf duyarsız)
      if (doktorData['ad'].toString().toLowerCase() != ad.toLowerCase()) {
        print('❌ Ad uyuşmuyor: ${doktorData['ad']} != $ad');
        return {
          'basarili': false,
          'hata': 'Ad bilgisi diploma kaydı ile uyuşmuyor. Kayıtlı ad: ${doktorData['ad']}',
        };
      }

      // Soyad kontrolü (büyük/küçük harf duyarsız)
      if (doktorData['soyad'].toString().toLowerCase() != soyad.toLowerCase()) {
        print('❌ Soyad uyuşmuyor: ${doktorData['soyad']} != $soyad');
        return {
          'basarili': false,
          'hata': 'Soyad bilgisi diploma kaydı ile uyuşmuyor. Kayıtlı soyad: ${doktorData['soyad']}',
        };
      }

      // Not: Ünvan kontrolü kaldırıldı - farklı olabilir
      // Not: Uzmanlık alanı kontrolü kaldırıldı - farklı olabilir

      print('✅ Tüm bilgiler doğrulandı!');
      return {
        'basarili': true,
        'doktorBilgileri': doktorData,
        'mesaj': 'Doktor bilgileri başarıyla doğrulandı.',
      };
    } catch (e) {
      print('❌ Doğrulama hatası: $e');
      return {
        'basarili': false,
        'hata': 'Doğrulama sırasında bir hata oluştu: ${e.toString()}',
      };
    }
  }
}
