# Cep Sağlık - Kronik Hasta Takip Uygulaması

Flutter ile geliştirilmiş, Firebase destekli kronik hasta takip uygulaması. Hastalar sağlık verilerini (tansiyon, şeker) kaydedebilir ve doktorlar hastalarını takip edebilir.

## Özellikler

### Hasta Özellikleri
- ✅ Kullanıcı kaydı ve girişi
- ✅ Tansiyon ölçümü kaydetme
- ✅ Şeker ölçümü kaydetme
- ✅ Geçmiş kayıtları görüntüleme
- ✅ Kişisel profil yönetimi

### Doktor Özellikleri
- ✅ Doktor kaydı (diploma doğrulama ile)
- ✅ Hasta listesi görüntüleme
- ✅ Hasta detay sayfası
- ✅ Tansiyon grafikleri
- ✅ Hasta ölçüm geçmişi

## Teknolojiler

- **Flutter** - Mobil uygulama framework'ü
- **Firebase Authentication** - Kullanıcı kimlik doğrulama
- **Cloud Firestore** - NoSQL veritabanı
- **Google Fonts** - Özel fontlar
- **FL Chart** - Grafik gösterimi

## Kurulum

### Gereksinimler
- Flutter SDK (>=3.2.0 <4.0.0)
- Android Studio veya VS Code
- Firebase hesabı

### Adımlar

1. **Projeyi klonlayın**
   ```bash
   git clone <repository-url>
   cd ceptesaglik
   ```

2. **Bağımlılıkları yükleyin**
   ```bash
   flutter pub get
   ```

3. **Firebase yapılandırması**
   - Firebase Console'da yeni bir proje oluşturun
   - Android uygulaması ekleyin (package name: `com.example.ceptesaglik`)
   - `google-services.json` dosyasını `android/app/` klasörüne yerleştirin
   - `lib/firebase_options.dart` dosyasını Firebase yapılandırmanıza göre güncelleyin

4. **Uygulamayı çalıştırın**
   ```bash
   flutter run
   ```

## Firebase Firestore Yapısı

```
kullanicilar/
  {uid}/
    - ad: string
    - soyad: string
    - eposta: string
    - rol: "hasta" | "doktor"
    - tcNo: string
    - telefon: string
    - dogumTarihi: string
    - (doktor için) diplomaNo: string
    - (doktor için) uzmanlik: string
    
    tansiyonOlcumleri/
      {olcumId}/
        - buyukTansiyon: number
        - kucukTansiyon: number
        - tarih: timestamp
    
    sekerOlcumleri/
      {olcumId}/
        - deger: number
        - tarih: timestamp
```

## Kullanım

### Hasta Girişi
1. Uygulamayı açın
2. "Hasta Girişi" sekmesini seçin
3. E-posta ve şifrenizle giriş yapın
4. Ana sayfadan "Tansiyon Ekle" veya "Şeker Ekle" butonlarına tıklayın
5. Ölçümlerinizi girin ve kaydedin

### Doktor Girişi
1. Uygulamayı açın
2. "Doktor Girişi" sekmesini seçin
3. E-posta ve şifrenizle giriş yapın
4. Hasta listesinden bir hasta seçin
5. Hastanın tansiyon grafiklerini ve geçmişini görüntüleyin

### Yeni Kullanıcı Kaydı
1. Giriş sayfasında "Kayıt Ol" butonuna tıklayın
2. "Hasta Kaydı" veya "Doktor Kaydı" sekmesini seçin
3. Gerekli bilgileri doldurun
4. Doktor kaydı için geçerli bir diploma numarası girin (test için "00000" hariç herhangi bir numara)
5. "Kayıt Ol" butonuna tıklayın

## Proje Yapısı

```
lib/
├── main.dart                          # Ana uygulama dosyası
├── firebase_options.dart              # Firebase yapılandırması
├── sayfalar/                          # Sayfa widget'ları
│   ├── giris_sayfasi.dart            # Giriş sayfası
│   ├── kayit_sayfasi.dart            # Kayıt sayfası
│   ├── hasta_ana_sayfa.dart          # Hasta ana sayfası
│   ├── hasta_veri_giris_sayfasi.dart # Veri giriş sayfası
│   ├── doktor_ana_sayfa.dart         # Doktor ana sayfası
│   └── doktor_hasta_detay_sayfasi.dart # Hasta detay sayfası
└── servisler/                         # Servis sınıfları
    ├── kimlik_servisi.dart           # Kimlik doğrulama servisi
    └── veri_servisi.dart             # Veri yönetim servisi
```

## Renk Paleti

- **Ana Renk (Bordo)**: `#800020`
- **Zemin**: Beyaz
- **Vurgu**: Gri tonları

## Lisans

Bu proje bitirme projesi olarak geliştirilmiştir.

## İletişim

Sorularınız için proje geliştiricileriyle iletişime geçebilirsiniz.
