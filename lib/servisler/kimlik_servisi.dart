import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class KimlikServisi {
  final FirebaseAuth _yetki = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Şu anki kullanıcıyı getir
  User? get mevcutKullanici => _yetki.currentUser;

  // --- GİRİŞ YAP (Login) ---
  Future<User?> girisYap(String eposta, String sifre) async {
    try {
      UserCredential sonuc = await _yetki.signInWithEmailAndPassword(
        email: eposta, 
        password: sifre
      );
      return sonuc.user;
    } catch (hata) {
      rethrow;
    }
  }

  // --- KAYIT OL (Register) ---
  Future<User?> kayitOl({
    required String eposta,
    required String sifre,
    required String rol,
    required Map<String, dynamic> ekBilgiler,
  }) async {
    try {
      // 1. DİPLOMA KONTROLÜ (Sadece Doktorlar İçin)
      if (rol == 'doktor') {
        bool gecerliMi = await _diplomaDogrula(ekBilgiler['diplomaNo']);
        if (!gecerliMi) {
          throw Exception("Geçersiz veya sisteme kayıtlı olmayan Diploma Numarası!");
        }
      }

      // 2. Firebase Auth Kullanıcısı Oluştur
      UserCredential sonuc = await _yetki.createUserWithEmailAndPassword(
        email: eposta, 
        password: sifre
      );
      User? kullanici = sonuc.user;

      // 3. Firestore Veritabanına Kaydet
      if (kullanici != null) {
        Map<String, dynamic> kullaniciVerisi = {
          'uid': kullanici.uid,
          'eposta': eposta,
          'rol': rol,
          'olusturulmaTarihi': FieldValue.serverTimestamp(),
          // Initialize arrays for doctor-patient pairing
          'doktorlarim': [], // for patients
          'hastalarim': [],  // for doctors
          ...ekBilgiler,
        };

        await _firestore.collection('kullanicilar').doc(kullanici.uid).set(kullaniciVerisi);
        print('✅ Kullanıcı Firestore\'a kaydedildi: ${kullanici.uid}');
      }
      
      return kullanici;
    } catch (hata) {
      print('❌ Kayıt hatası: $hata');
      
      // Kullanıcı dostu hata mesajları
      String hataMesaji = hata.toString();
      
      if (hataMesaji.contains('email-already-in-use')) {
        throw Exception('Bu e-posta adresi zaten kullanımda. Lütfen farklı bir e-posta deneyin.');
      } else if (hataMesaji.contains('weak-password')) {
        throw Exception('Şifre çok zayıf. Lütfen daha güçlü bir şifre seçin.');
      } else if (hataMesaji.contains('invalid-email')) {
        throw Exception('Geçersiz e-posta adresi. Lütfen geçerli bir e-posta girin.');
      } else if (hataMesaji.contains('network')) {
        throw Exception('İnternet bağlantısı yok. Lütfen bağlantınızı kontrol edin.');
      } else {
        throw Exception('Kayıt sırasında bir hata oluştu. Lütfen tekrar deneyin.');
      }
    }
  }

  // --- KULLANICI ROLÜNÜ ÖĞREN ---
  Future<String> kullaniciRolunuGetir(String uid) async {
    try {
      DocumentSnapshot dokuman = await _firestore.collection('kullanicilar').doc(uid).get();
      if (dokuman.exists) {
        return dokuman['rol'];
      }
      return "hasta";
    } catch (e) {
      return "hasta";
    }
  }

  // --- KULLANICI BİLGİLERİNİ GETİR ---
  Future<Map<String, dynamic>?> kullaniciBilgileriniGetir(String uid) async {
    try {
      DocumentSnapshot dokuman = await _firestore.collection('kullanicilar').doc(uid).get();
      if (dokuman.exists) {
        return dokuman.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // --- E-POSTA DOĞRULAMA LİNKİ GÖNDER ---
  Future<void> epostaDogrulamaGonder() async {
    try {
      User? kullanici = _yetki.currentUser;
      if (kullanici != null && !kullanici.emailVerified) {
        await kullanici.sendEmailVerification();
        print('✅ E-posta doğrulama linki gönderildi: ${kullanici.email}');
      }
    } catch (hata) {
      print('❌ E-posta doğrulama hatası: $hata');
      rethrow;
    }
  }

  // --- DİPLOMA KONTROL SİMÜLASYONU ---
  Future<bool> _diplomaDogrula(String? diplomaNo) async {
    if (diplomaNo == null || diplomaNo.isEmpty) return false;
    await Future.delayed(const Duration(milliseconds: 500));
    if (diplomaNo == "00000") return false;
    return true;
  }

  // --- ÇIKIŞ YAP ---
  Future<void> cikisYap() async {
    await _yetki.signOut();
  }
}