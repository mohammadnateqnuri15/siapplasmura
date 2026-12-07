# APK LASMURA Pengurus (Capacitor)

Membungkus web app Apps Script ke APK Android. Aplikasi memuat URL web app langsung (`server.url`),
jadi pembaruan web app otomatis tampil tanpa membuat APK baru.

## Langkah (tanpa Android Studio, lewat GitHub)
1. Deploy web app Apps Script (akses "Siapa saja"), salin URL berakhiran `/exec`.
2. Ganti `GANTI_DENGAN_URL_WEB_APP_ANDA/exec` di `capacitor.config.json`.
3. Unggah folder `android-app` ke repositori GitHub (jadikan akar repo agar `.github/` terbaca).
4. Tab **Actions → Build APK → Run workflow**. Unduh `app-debug.apk` dari Artifacts, pasang di HP
   (izinkan "pasang dari sumber tidak dikenal").

## Langkah lokal
`bash setup.sh` lalu `cd android && ./gradlew assembleDebug` (butuh Node 20, JDK 17, Android SDK).

## Batasan yang diketahui
- **Unduh KTA (PNG)** memakai jembatan native `LasmuraAndroid.saveFile` (`native/MainActivity.java`, dipasang
  otomatis oleh `setup.sh`) dan tersimpan di Galeri → Pictures/LASMURA. Butuh web app v1.15.2+ (deploy ulang!).
  Belum diuji pada perangkat; bila gagal, tampil toast "Gagal menyimpan file". Minimal Android 10 (minSdk 29).
- Ekspor CSV dan Cetak KTA (print) di dashboard admin belum didukung di APK; pakai Chrome untuk itu.
- APK debug hanya cocok dibagikan langsung. Play Store butuh APK/AAB rilis bertanda tangan, dan
  Google dapat menolak aplikasi yang hanya membungkus situs. iOS tidak tercakup (butuh Mac + akun Apple Developer).
- Belum diuji pada perangkat.
