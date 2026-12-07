#!/usr/bin/env bash
# Menyiapkan proyek Android dari nol. Jalankan dari folder android-app.
set -euo pipefail
if grep -q GANTI_DENGAN capacitor.config.json; then echo "Isi dulu server.url di capacitor.config.json"; exit 1; fi
npm install
[ -d android ] || npx cap add android
M=android/app/src/main/AndroidManifest.xml
grep -q android.permission.CAMERA "$M" || sed -i 's#</manifest>#    <uses-permission android:name="android.permission.CAMERA" />\n</manifest>#' "$M"
# --- Jembatan simpan file (unduh KTA PNG) + minSdk 29 (penyimpanan MediaStore tanpa izin tambahan) ---
sed -i 's/minSdkVersion = [0-9]*/minSdkVersion = 29/' android/variables.gradle
D=android/app/src/main/java/id/lasmura/pengurus
mkdir -p "$D"
cp native/MainActivity.java "$D/MainActivity.java"
npx @capacitor/assets generate --android --iconBackgroundColor '#ffffff' || echo "Ikon default dipakai"
npx cap sync android
