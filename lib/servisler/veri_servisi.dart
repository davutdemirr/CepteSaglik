import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VeriServisi {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // --- TANSİYON VERİSİ KAYDET ---
  Future<void> tansiyonKaydet({
    required int buyukTansiyon,
    required int kucukTansiyon,
  }) async {
    try {
      String? uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception("Kullanıcı girişi yapılmamış!");

      await _firestore
          .collection('kullanicilar')
          .doc(uid)
          .collection('tansiyonOlcumleri')
          .add({
        'buyukTansiyon': buyukTansiyon,
        'kucukTansiyon': kucukTansiyon,
        'tarih': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  // --- ŞEKER VERİSİ KAYDET ---
  Future<void> sekerKaydet({
    required int deger,
  }) async {
    try {
      String? uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception("Kullanıcı girişi yapılmamış!");

      await _firestore
          .collection('kullanicilar')
          .doc(uid)
          .collection('sekerOlcumleri')
          .add({
        'deger': deger,
        'tarih': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  // --- SON TANSİYON ÖLÇÜMLERİNİ GETİR ---
  Stream<QuerySnapshot> sonTansiyonOlcumleriniGetir(String uid, {int limit = 10}) {
    return _firestore
        .collection('kullanicilar')
        .doc(uid)
        .collection('tansiyonOlcumleri')
        .orderBy('tarih', descending: true)
        .limit(limit)
        .snapshots();
  }

  // --- SON ŞEKER ÖLÇÜMLERİNİ GETİR ---
  Stream<QuerySnapshot> sonSekerOlcumleriniGetir(String uid, {int limit = 10}) {
    return _firestore
        .collection('kullanicilar')
        .doc(uid)
        .collection('sekerOlcumleri')
        .orderBy('tarih', descending: true)
        .limit(limit)
        .snapshots();
  }

  // --- DOKTORUN HASTALARINI GETİR ---
  Stream<QuerySnapshot> doktorunHastalariniGetir(String doktorUid) {
    return _firestore
        .collection('kullanicilar')
        .where('rol', isEqualTo: 'hasta')
        .where('doktorUid', isEqualTo: doktorUid)
        .snapshots();
  }

  // --- TÜM HASTALARI GETİR (Geçici - Demo için) ---
  Stream<QuerySnapshot> tumHastalariGetir() {
    return _firestore
        .collection('kullanicilar')
        .where('rol', isEqualTo: 'hasta')
        .snapshots();
  }

  // --- TÜM DOKTORLARI GETİR ---
  Stream<QuerySnapshot> tumDoktorlariGetir() {
    return _firestore
        .collection('kullanicilar')
        .where('rol', isEqualTo: 'doktor')
        .snapshots();
  }

  // --- DOKTOR ARAMA ---
  Future<List<DocumentSnapshot>> doktorAramaYap(String aramaTerimi) async {
    try {
      final querySnapshot = await _firestore
          .collection('kullanicilar')
          .where('rol', isEqualTo: 'doktor')
          .get();
      
      // Client-side filtering for name and specialty
      final aramaTerimiKucuk = aramaTerimi.toLowerCase();
      return querySnapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final ad = (data['ad'] ?? '').toString().toLowerCase();
        final soyad = (data['soyad'] ?? '').toString().toLowerCase();
        final uzmanlikAlanlari = data['uzmanlikAlanlari'] as List<dynamic>?;
        
        // Check name
        if (ad.contains(aramaTerimiKucuk) || soyad.contains(aramaTerimiKucuk)) {
          return true;
        }
        
        // Check specialties
        if (uzmanlikAlanlari != null) {
          for (var uzmanlik in uzmanlikAlanlari) {
            if (uzmanlik.toString().toLowerCase().contains(aramaTerimiKucuk)) {
              return true;
            }
          }
        }
        
        return false;
      }).toList();
    } catch (e) {
      print('Arama hatası: $e');
      return [];
    }
  }

  // --- DOKTOR BİLGİLERİNİ GETİR ---
  Future<Map<String, dynamic>?> doktorBilgileriniGetir(String doktorUid) async {
    try {
      final doc = await _firestore.collection('kullanicilar').doc(doktorUid).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Doktor bilgileri getirme hatası: $e');
      return null;
    }
  }

  // --- HASTA BİLGİLERİNİ GETİR ---
  Future<Map<String, dynamic>?> hastaBilgileriniGetir(String hastaUid) async {
    try {
      final doc = await _firestore.collection('kullanicilar').doc(hastaUid).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Hasta bilgileri getirme hatası: $e');
      return null;
    }
  }

  // --- DOKTOR TALEBİ GÖNDER ---
  Future<void> doktorTalebiGonder(String hastaUid, String doktorUid, {String? not}) async {
    try {
      // Check if request already exists
      final existingRequest = await _firestore
          .collection('doktorTalepleri')
          .where('hastaUid', isEqualTo: hastaUid)
          .where('doktorUid', isEqualTo: doktorUid)
          .get();
      
      if (existingRequest.docs.isNotEmpty) {
        throw Exception('Bu doktora zaten talep gönderdiniz.');
      }

      await _firestore.collection('doktorTalepleri').add({
        'hastaUid': hastaUid,
        'doktorUid': doktorUid,
        'durum': 'beklemede', // beklemede, onaylandi, reddedildi
        'olusturulmaTarihi': FieldValue.serverTimestamp(),
        'hastaNotu': not ?? '', // Kronik hastalıklar, alerjiler vb.
        'redNotu': null,
      });
    } catch (e) {
      rethrow;
    }
  }

  // --- BEKLEYEN TALEPLERİ GETİR (Index gerektirmemek için basit sorgu) ---
  Stream<QuerySnapshot> bekleyenTalepleriGetir(String doktorUid) {
    // Sadece doktorUid ile sorgula, durum ve sıralama client-side yapılacak
    return _firestore
        .collection('doktorTalepleri')
        .where('doktorUid', isEqualTo: doktorUid)
        .snapshots();
  }

  // --- TALEBİ ONAYLA ---
  Future<void> talebiOnayla(String talepId, String doktorUid, String hastaUid) async {
    try {
      // Update request status
      await _firestore.collection('doktorTalepleri').doc(talepId).update({
        'durum': 'onaylandi',
        'onaylanmaTarihi': FieldValue.serverTimestamp(),
      });

      // Add doctor to patient's doctors list (using merge to handle missing field)
      await _firestore.collection('kullanicilar').doc(hastaUid).set({
        'doktorlarim': FieldValue.arrayUnion([doktorUid]),
      }, SetOptions(merge: true));

      // Add patient to doctor's patients list (using merge to handle missing field)
      await _firestore.collection('kullanicilar').doc(doktorUid).set({
        'hastalarim': FieldValue.arrayUnion([hastaUid]),
      }, SetOptions(merge: true));
    } catch (e) {
      rethrow;
    }
  }

  // --- TALEBİ REDDET ---
  Future<void> talebiReddet(String talepId, String redNotu) async {
    try {
      await _firestore.collection('doktorTalepleri').doc(talepId).update({
        'durum': 'reddedildi',
        'redNotu': redNotu,
        'reddedilmeTarihi': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  // --- HASTANIN DOKTORLARINI GETİR ---
  Future<List<Map<String, dynamic>>> hastaniDoktorlariniGetir(String hastaUid) async {
    try {
      final hastaDoc = await _firestore.collection('kullanicilar').doc(hastaUid).get();
      if (!hastaDoc.exists) return [];

      final doktorlarim = hastaDoc.data()?['doktorlarim'] as List<dynamic>?;
      if (doktorlarim == null || doktorlarim.isEmpty) return [];

      List<Map<String, dynamic>> doktorlar = [];
      for (var doktorUid in doktorlarim) {
        final doktorDoc = await _firestore.collection('kullanicilar').doc(doktorUid.toString()).get();
        if (doktorDoc.exists) {
          final data = doktorDoc.data() as Map<String, dynamic>;
          data['uid'] = doktorDoc.id;
          doktorlar.add(data);
        }
      }
      return doktorlar;
    } catch (e) {
      print('Doktorları getirme hatası: $e');
      return [];
    }
  }

  // --- DOKTORUN HASTALARINI GETİR (Sadece kabul edilmiş) ---
  Stream<QuerySnapshot> doktorunKabulEdilmisHastalariniGetir(String doktorUid) {
    return _firestore
        .collection('kullanicilar')
        .where('rol', isEqualTo: 'hasta')
        .where('doktorlarim', arrayContains: doktorUid)
        .snapshots();
  }

  // --- HASTANIN TALEP DURUMUNU GETİR ---
  Stream<QuerySnapshot> hastaniTalepDurumunuGetir(String hastaUid, String doktorUid) {
    return _firestore
        .collection('doktorTalepleri')
        .where('hastaUid', isEqualTo: hastaUid)
        .where('doktorUid', isEqualTo: doktorUid)
        .snapshots();
  }

  // --- HASTANIN TÜM TALEPLERİNİ GETİR ---
  Stream<QuerySnapshot> hastaniTumTalepleriniGetir(String hastaUid) {
    return _firestore
        .collection('doktorTalepleri')
        .where('hastaUid', isEqualTo: hastaUid)
        .orderBy('olusturulmaTarihi', descending: true)
        .snapshots();
  }

  // --- GÜNLÜK RANDEVULARI GETİR ---
  Stream<QuerySnapshot> gunlukRandevulariGetir(String doktorUid, DateTime tarih) {
    final baslangic = DateTime(tarih.year, tarih.month, tarih.day);
    final bitis = DateTime(tarih.year, tarih.month, tarih.day, 23, 59, 59);
    
    return _firestore
        .collection('randevular')
        .where('doktorUid', isEqualTo: doktorUid)
        .where('tarih', isGreaterThanOrEqualTo: Timestamp.fromDate(baslangic))
        .where('tarih', isLessThanOrEqualTo: Timestamp.fromDate(bitis))
        .orderBy('tarih')
        .orderBy('baslangicSaati')
        .snapshots();
  }

  // --- HASTAY İ ÖNEMLİ İŞARETLE ---
  Future<void> hastayiOnemliIsaretle(String doktorUid, String hastaUid, bool onemli) async {
    try {
      await _firestore
          .collection('kullanicilar')
          .doc(doktorUid)
          .collection('onemliHastalar')
          .doc(hastaUid)
          .set({
        'onemli': onemli,
        'tarih': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  // --- HASTANIN ÖNEMLİ DURUMUNU KONTROL ET ---
  Future<bool> hastaOnemliMi(String doktorUid, String hastaUid) async {
    try {
      final doc = await _firestore
          .collection('kullanicilar')
          .doc(doktorUid)
          .collection('onemliHastalar')
          .doc(hastaUid)
          .get();
      
      if (doc.exists) {
        return doc.data()?['onemli'] ?? false;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // --- HASTA UYARILARINI KONTROL ET ---
  Future<Map<String, dynamic>> hastaUyarilariniKontrolEt(String hastaUid) async {
    try {
      Map<String, dynamic> uyarilar = {
        'tansiyon': false,
        'seker': false,
        'tansiyonDeger': '',
        'sekerDeger': '',
      };

      // Son tansiyon ölçümünü kontrol et
      final tansiyonSnapshot = await _firestore
          .collection('kullanicilar')
          .doc(hastaUid)
          .collection('tansiyonOlcumleri')
          .orderBy('tarih', descending: true)
          .limit(1)
          .get();

      if (tansiyonSnapshot.docs.isNotEmpty) {
        final data = tansiyonSnapshot.docs.first.data();
        final buyuk = data['buyukTansiyon'] ?? 0;
        final kucuk = data['kucukTansiyon'] ?? 0;
        
        if (buyuk > 140 || kucuk > 90) {
          uyarilar['tansiyon'] = true;
          uyarilar['tansiyonDeger'] = '$buyuk/$kucuk';
        }
      }

      // Son şeker ölçümünü kontrol et
      final sekerSnapshot = await _firestore
          .collection('kullanicilar')
          .doc(hastaUid)
          .collection('sekerOlcumleri')
          .orderBy('tarih', descending: true)
          .limit(1)
          .get();

      if (sekerSnapshot.docs.isNotEmpty) {
        final data = sekerSnapshot.docs.first.data();
        final deger = data['deger'] ?? 0;
        
        if (deger < 70 || deger > 180) {
          uyarilar['seker'] = true;
          uyarilar['sekerDeger'] = '$deger mg/dL';
        }
      }

      return uyarilar;
    } catch (e) {
      print('Uyarı kontrolü hatası: $e');
      return {
        'tansiyon': false,
        'seker': false,
        'tansiyonDeger': '',
        'sekerDeger': '',
      };
    }
  }

  // DOKTOR NOTLARI
  /// Hastaya doktor notu ekler
  Future<void> doktorNotuEkle({
    required String hastaUid,
    required String doktorUid,
    required String doktorAdi,
    required String not,
  }) async {
    await _firestore
        .collection('kullanicilar')
        .doc(hastaUid)
        .collection('doktor_notlari')
        .add({
      'doktorUid': doktorUid,
      'doktorAdi': doktorAdi,
      'not': not,
      'tarih': FieldValue.serverTimestamp(),
    });
  }

  /// Hastanın doktor notlarını getirir (en yeni üstte)
  Stream<QuerySnapshot> hastaNotlariniGetir(String hastaUid) {
    return _firestore
        .collection('kullanicilar')
        .doc(hastaUid)
        .collection('doktor_notlari')
        .orderBy('tarih', descending: true)
        .snapshots();
  }
}
