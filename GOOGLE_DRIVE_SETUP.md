# Google Drive Yedekleme Kurulum Rehberi (Android)

Uygulama çevrimdışı (internetsiz) olarak hemen çalışır. **Google ile Giriş Yap** ve **Google Drive'a Otomatik Yedekleme** özelliğini aktif etmek için Google Cloud Console'da aşağıdaki 5 dakikalık tek seferlik ayarı yapmanız gerekir (tamamen ücretsizdir):

## 1. Google Cloud Projesi Oluşturun
1. [Google Cloud Console](https://console.cloud.google.com/) adresine girin.
2. Üstten **New Project** (Yeni Proje) seçin (ör. `DebtTrack`) ve oluşturun.

## 2. Google Drive API'yi Aktifleştirin
1. Sol menüden **APIs & Services → Library** (Kitaplık) sayfasına gidin.
2. **Google Drive API** aratın ve **Enable** (Etkinleştir) butonuna basın.

## 3. OAuth Consent Screen (İzin Ekranı) Ayarlayın
1. **APIs & Services → OAuth consent screen** (veya **Google Auth Platform → Branding / Audience**) bölümüne girin.
2. **External** (Harici) seçin, uygulama adını (`DebtTrack`) ve kendi e-posta adresinizi girip kaydedin.
3. **Test users** (Test kullanıcıları) kısmına kendi Gmail adresinizi ekleyin.
4. **Scopes** (Kapsamlar) kısmına `.../auth/drive.file` kapsamını ekleyin.

## 4. Android ve Web OAuth Client ID Oluşturun
1. **Google Auth Platform → Clients → + Create client** yolunu izleyin.
2. **Android Client:**
   - Application type: **Android**
   - **Package name:** `com.palwansaryyew.debt_tracker`
   - **SHA-1 certificate fingerprint:** APK'yı imzaladığınız keystore'un SHA-1 parmak izi.
     - Debug/test imzasının SHA-1 değerini görmek için:
       ```bash
       keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
       ```
3. **Web Application Client (`serverClientId` için):**
   - Application type: **Web application** seçip bir ad verin (ör. `DebtTrack Web`) ve oluşturun.
   - Oluşan Web **Client ID** değerini `lib/services/google_drive_service.dart` içindeki `defaultServerClientId` sabitine yazıp APK'yı derleyin.

## 5. Uygulamada Test Edin
1. APK'yı telefonunuza kurun.
2. Uygulamada **Ayarlar → Google Drive Yedekleme → Google ile Giriş Yap** butonuna basın.
3. Giriş yaptıktan sonra verileriniz otomatik olarak Google Drive'ınızda `DebtTracker/debt_tracker_backup.json` dosyasına yedeklenecektir.
