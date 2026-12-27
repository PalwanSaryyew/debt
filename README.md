# DebtTrack — Borç / Alacak Takip Uygulaması (Flutter Android)

Çevrimdışı (offline-first) çalışan, internete bağlanınca **Google Drive**'a otomatik yedekleme yapabilen, **4 dilli** (Türkçe, Rusça, İngilizce, Türkmence) borç ve alacak takip uygulaması.

## Özellikler

- **Kişi Bazlı Takip:** Her kişi için ayrı bakiye özeti, telefon numarası ve not ekleme.
- **Alacak & Borç Ayrımı:** "Bana Borçlu (Alacak)" ve "Ben Borçluyum (Borç)" kayıtlarını renkli ve net şekilde takip etme.
- **Kısmi Ödeme (Taksitli Ödeme):** Tek borç kaydına birden fazla kısmi ödeme ekleme (`%25`, `%50`, `Tamamı` hızlı butonları), kalan bakiye ve ilerleme çubuğu takibi, ödeme geçmişi görüntüleme/silme.
- **Çoklu Para Birimi:** `TMT`, `USD`, `TRY`, `RUB`, `EUR` desteği ve para birimi bazında toplam özet.
- **Çevrimdışı Öncelikli + Google Drive Yedekleme:** Tüm veriler cihazda SQLite veritabanında saklanır. Google hesabınızla giriş yaptığınızda internet bağlantısı geldikçe otomatik olarak Google Drive (`DebtTracker/debt_tracker_backup.json`) klasörüne yedeklenir ve istediğiniz cihazdan geri yüklenebilir.
- **4 Dil Desteği:** Uygulama içinden anında değiştirilebilen **Türkçe**, **Русский**, **English**, **Türkmençe** arayüz + Açık/Koyu tema.

## Kurulum ve Çalıştırma

```bash
flutter pub get
flutter test
flutter build apk --release
```

Derlenen APK dosyası şu konumda oluşur:
`build/app/outputs/flutter-apk/app-release.apk`

## Google Drive Yedekleme Kurulumu

Google ile Giriş (Google Sign-In) ve Google Drive yedeklemenin kendi Android cihazınızda çalışması için Google Cloud Console üzerinden tek seferlik ücretsiz OAuth (Android SHA-1) ayarı yapmanız gerekir. Adım adım Türkçe rehber için [GOOGLE_DRIVE_SETUP.md](GOOGLE_DRIVE_SETUP.md) dosyasına bakın.
