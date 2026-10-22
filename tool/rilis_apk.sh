#!/usr/bin/env bash
# Build APK rilis dan siapkan untuk situs (www.kuisinku.my.id/unduh/kuisin.apk).
#
#   bash tool/rilis_apk.sh
#
# - Nama versi diambil dari pubspec.yaml (mis. 1.0.1); naikkan manual bila
#   ada perubahan berarti.
# - Nomor build = jumlah commit Git, jadi selalu naik tiap rilis tanpa perlu
#   diingat. Android menolak memasang APK dengan nomor build lebih kecil.
# - Butuh android/key.properties + keystore rilis (lihat README).
#
# Setelah selesai: uji APK di HP sungguhan, lalu commit & push.
set -euo pipefail
cd "$(dirname "$0")/.."

nama=$(sed -nE 's/^version: *([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' pubspec.yaml)
nomor=$(git rev-list --count HEAD)

flutter build apk --release --build-name="$nama" --build-number="$nomor"

cp build/app/outputs/flutter-apk/app-release.apk situs-konfirmasi/unduh/kuisin.apk
mb=$(( ($(wc -c < situs-konfirmasi/unduh/kuisin.apk) + 524288) / 1048576 ))
sed -i -E "s/Versi [0-9.]+ · APK Android · [0-9]+ MB/Versi $nama · APK Android · $mb MB/" \
  situs-konfirmasi/index.html

echo
echo "APK Kuisin $nama (build $nomor), $mb MB -> situs-konfirmasi/unduh/kuisin.apk"
echo "Uji di HP:  adb install -r build/app/outputs/flutter-apk/app-release.apk"
