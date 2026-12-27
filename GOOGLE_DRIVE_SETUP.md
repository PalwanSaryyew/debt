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

## 4. Android OAuth Client ID Oluşturun
1. **APIs & Services → Credentials → Create Credentials → OAuth client ID** yolunu izleyin.
2. Application type: **Android** seçin.
3. **Package name:** `com.palwansaryyew.debt_tracker`
4. **SHA-1 certificate fingerprint:** APK'yı imzaladığınız keystore'un SHA-1 parmak izini girin.
   - Debug/test imzasının SHA-1 değerini görmek için bilgisayarınızda şu komutu çalıştırabilirsiniz:
     ```bash
     keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
     ```
   - Çıktıdaki `SHA1:` satırını kopyalayıp yapıştırın ve **Create** (Oluştur) deyin.

## 5. Uygulamada Test Edin
1. APK'yı telefonunuza kurun.
2. Uygulamada **Ayarlar → Google Drive Yedekleme → Google ile Giriş Yap** butonuna basın.
3. Giriş yaptıktan sonra verileriniz otomatik olarak Google Drive'ınızda `DebtTracker/debt_tracker_backup.json` dosyasına yedeklenecektir.
