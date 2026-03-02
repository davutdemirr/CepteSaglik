import 'package:flutter/services.dart';

/// Çeşitli form validasyonları için yardımcı sınıf
class Validators {
  /// TC Kimlik No doğrulama
  /// 11 haneli olmalı, ilk hane 0 olamaz, algoritma kontrolü
  static String? tcKimlikNoValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'TC Kimlik No gereklidir';
    }

    // Sadece rakam kontrolü
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
      return 'TC Kimlik No sadece rakamlardan oluşmalıdır';
    }

    // 11 hane kontrolü
    if (value.length != 11) {
      return 'TC Kimlik No 11 haneli olmalıdır';
    }

    // İlk hane 0 olamaz
    if (value[0] == '0') {
      return 'TC Kimlik No 0 ile başlayamaz';
    }

    // TC Kimlik No algoritması kontrolü
    if (!_tcKimlikNoAlgoritmaKontrol(value)) {
      return 'Geçersiz TC Kimlik No';
    }

    return null;
  }

  /// TC Kimlik No algoritma kontrolü
  static bool _tcKimlikNoAlgoritmaKontrol(String tcNo) {
    if (tcNo.length != 11) return false;

    List<int> digits = tcNo.split('').map((e) => int.parse(e)).toList();

    // 10. hane kontrolü
    int sum1 = 0;
    int sum2 = 0;
    for (int i = 0; i < 9; i++) {
      if (i % 2 == 0) {
        sum1 += digits[i];
      } else {
        sum2 += digits[i];
      }
    }
    int digit10 = ((sum1 * 7) - sum2) % 10;
    if (digit10 != digits[9]) return false;

    // 11. hane kontrolü
    int sum11 = 0;
    for (int i = 0; i < 10; i++) {
      sum11 += digits[i];
    }
    int digit11 = sum11 % 10;
    if (digit11 != digits[10]) return false;

    return true;
  }

  /// Telefon numarası doğrulama (Türkiye formatı)
  /// +90 5XX XXX XX XX formatı (10 hane, 5 ile başlamalı)
  static String? telefonValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Telefon numarası gereklidir';
    }

    // Boşlukları ve +90 prefix'ini temizle
    String cleaned = value.replaceAll(' ', '').replaceAll('+90', '');

    // 5 ile başlamalı ve 10 haneli olmalı
    if (!RegExp(r'^5[0-9]{9}$').hasMatch(cleaned)) {
      return 'Telefon numarası 5 ile başlamalı ve 10 haneli olmalıdır';
    }

    return null;
  }

  /// E-posta doğrulama
  static String? emailValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'E-posta gereklidir';
    }

    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return 'Geçerli bir e-posta adresi giriniz';
    }

    return null;
  }

  /// Şifre gücü hesaplama
  static PasswordStrength calculatePasswordStrength(String password) {
    if (password.isEmpty) {
      return PasswordStrength.empty;
    }

    int score = 0;
    List<String> feedback = [];

    // Uzunluk kontrolü
    if (password.length >= 8) {
      score += 1;
    } else {
      feedback.add('En az 8 karakter');
    }

    // Büyük harf kontrolü
    if (RegExp(r'[A-Z]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('En az 1 büyük harf');
    }

    // Küçük harf kontrolü
    if (RegExp(r'[a-z]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('En az 1 küçük harf');
    }

    // Rakam kontrolü
    if (RegExp(r'[0-9]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('En az 1 rakam');
    }

    // Özel karakter kontrolü
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) {
      score += 1;
    } else {
      feedback.add('En az 1 özel karakter (!@#\$...)');
    }

    return PasswordStrength(
      score: score,
      feedback: feedback,
      isValid: score >= 5,
    );
  }

  /// Şifre validator
  static String? passwordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Şifre gereklidir';
    }

    PasswordStrength strength = calculatePasswordStrength(value);
    
    if (!strength.isValid) {
      return 'Şifre gereksinimleri: ${strength.feedback.join(', ')}';
    }

    return null;
  }
}

/// Şifre gücü bilgisi
class PasswordStrength {
  final int score; // 0-5 arası
  final List<String> feedback;
  final bool isValid;

  const PasswordStrength({
    required this.score,
    required this.feedback,
    required this.isValid,
  });

  /// Şifre gücü seviyesi
  String get level {
    if (score == 0) return 'Çok Zayıf';
    if (score <= 2) return 'Zayıf';
    if (score == 3) return 'Orta';
    if (score == 4) return 'İyi';
    return 'Güçlü';
  }

  /// Şifre gücü rengi
  static const empty = PasswordStrength(score: 0, feedback: [], isValid: false);
}

/// Telefon numarası input formatter (+90 prefix ile 10 hane)
class TelefonInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(' ', '');
    
    // Maksimum 10 karakter (5XX XXX XX XX)
    if (text.length > 10) {
      return oldValue;
    }

    String formatted = '';
    for (int i = 0; i < text.length; i++) {
      if (i == 3 || i == 6 || i == 8) {
        formatted += ' ';
      }
      formatted += text[i];
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// TC Kimlik No input formatter
class TcKimlikNoInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Sadece rakam ve maksimum 11 karakter
    final text = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (text.length > 11) {
      return oldValue;
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
