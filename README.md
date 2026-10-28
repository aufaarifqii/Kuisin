# 🦊 Kuisin — Aplikasi Kuis Interaktif & Learning Analytics

> *Belajar seru, progres terukur.*

Kuisin adalah aplikasi kuis edukasi berbasis Flutter (Android/Cross-platform) dan Supabase yang membantu guru mengelola soal, menyelenggarakan kuis, dan memantau hasil belajar siswa dengan fitur *learning analytics* mendalam.

---

## 🏗️ Arsitektur & Teknologi

- **Frontend:** Flutter 3.x (Clean Architecture, Material 3, Riverpod 2.x, GoRouter, `fl_chart`, Google Fonts Nunito).
- **Backend:** Supabase (PostgreSQL, Row Level Security, Storage, TypeScript Edge Functions).
- **Keamanan:**
  - Kunci jawaban pilihan ganda (`question_answer_keys`) disimpan privat di server dan dilindungi RLS ketat.
  - Penilaian pilihan ganda, validasi batas waktu, dan scoring esai diproses di server via Edge Functions (`service_role`).

---

## 🚀 Panduan Setup & Menjalankan Aplikasi

### 1. Setup Database Supabase
1. Buka [Supabase Dashboard](https://supabase.com/dashboard) dan buat project baru.
2. Buka menu **SQL Editor**.
3. Jalankan **semua** file di [`supabase/migrations/`](supabase/migrations/) **berurutan sesuai nomor** (`001_…` sampai yang terbaru). Migration berikutnya memperbaiki RLS, menambah mapel & multi-guru, anti-curang, rekap nilai, ML, GRANT Data API, dan penanda admin.
   - Ada dua file bernomor `009`; jalankan keduanya.
   - Setiap tabel baru wajib disertai `GRANT` eksplisit di migration yang sama (lihat `024_grant_data_api.sql`), karena Supabase tidak lagi memberi akses Data API otomatis untuk tabel baru di skema `public`.

---

### 2. Deploy Supabase Edge Functions
Pastikan [Supabase CLI](https://supabase.com/docs/guides/cli) telah terpasang, lalu dari direktori proyek:

```bash
supabase login

# Secret untuk generator soal AI (generate-quiz)
supabase secrets set GEMINI_API_KEY=... --project-ref YOUR_PROJECT_REF
# Opsional: model utama & cadangan saat model utama sibuk (503)
supabase secrets set GEMINI_MODEL=... GEMINI_MODEL_CADANGAN=... --project-ref YOUR_PROJECT_REF

# Deploy seluruh fungsi
supabase functions deploy --project-ref YOUR_PROJECT_REF
```

| Fungsi | Kegunaan |
|---|---|
| `start-attempt` | Memulai/melanjutkan percobaan kuis siswa (cek akses & kuota) |
| `save-answer` | Autosave jawaban (diterima sampai 30 detik setelah batas waktu) |
| `submit-attempt` | Menilai pilihan ganda di server dan menutup percobaan |
| `grade-essay` | Penilaian esai oleh guru pemilik kuis |
| `generate-quiz` | Membuat soal dengan AI (Gemini) dari teks/gambar/dokumen |
| `generate-rekap-mapel`, `generate-rekap-kelas`, `kirim-rekap-mapel` | Rekap nilai semester |
| `latih-model-ml`, `prediksi-ml` | Prediksi nilai, kesulitan soal, dan percobaan mencurigakan |

`SUPABASE_URL`, `SUPABASE_ANON_KEY`, dan `SUPABASE_SERVICE_ROLE_KEY` sudah tersedia otomatis di Edge Functions.

---

### 3. Konfigurasi Auth (Lupa Kata Sandi)
Link reset kata sandi di email membuka aplikasi lewat deep link `id.kuisin.kuisin://reset-password`. Daftarkan URL ini di **Authentication → URL Configuration → Redirect URLs**. Tanpa ini, Supabase mengarahkan link ke Site URL dan pengguna tidak bisa membuat sandi baru.

Email reset berisi **kode** (diketik di layar *Masukkan Kode*, bisa dari perangkat mana pun) dan **tombol link** (hanya di HP tempat reset diminta). Template email ada di [`supabase/templates/`](supabase/templates/):

| Template di Supabase (Authentication → Emails → Templates) | File | Subject |
|---|---|---|
| Reset Password | `reset_password.html` | `{{ .Token }} adalah kode verifikasi Kuisin-mu` |
| Confirm signup | `confirmation.html` | `Aktifkan akun Kuisin-mu` |

Folder [`situs-konfirmasi/`](situs-konfirmasi/) di-deploy otomatis ke Vercel di domain `https://kuisin.app` (Root Directory = `situs-konfirmasi`; domain lama `kuisin.my.id` diarahkan ke sini lewat `vercel.json`) setiap kali `main` di-push. Halaman utamanya dipakai sebagai **Site URL** Supabase (konfirmasi email), dan `/salin/` dipakai tombol **Salin Kode** di email reset.

Pengaturan yang harus cocok dengan teks template (**Authentication → Sign In / Providers → Email**): **Email OTP length = 6**, **Email OTP expiration = 900** detik (15 menit). Email dikirim dari `noreply@kuisin.app` lewat SMTP Resend (`smtp.resend.com:465`, username `resend`, password = API key Resend; domain `kuisin.app` diverifikasi DKIM/SPF/DMARC di DNS Porkbun) di **Authentication → Emails → SMTP Settings**.

---

### 4. Menjalankan Aplikasi Flutter

Nilai default URL & anon key ada di [`lib/core/constants/supabase_config.dart`](lib/core/constants/supabase_config.dart). Untuk project lain, timpa lewat `--dart-define`:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

### 5. Rilis APK ke situs

```bash
bash tool/rilis_apk.sh
```

Skrip ini membuat APK rilis (nama versi dari `pubspec.yaml`, nomor build = jumlah commit Git sehingga selalu naik), menyalinnya ke `situs-konfirmasi/unduh/kuisin.apk`, dan memperbarui tulisan versi di halaman utama. Uji dulu di HP sungguhan (`adb install -r …`), lalu commit & push; Vercel menayangkannya di `https://kuisin.app/unduh/kuisin.apk`.

**Kunci tanda tangan rilis.** APK ditandatangani keystore di luar repo (`C:\Users\TUF\kuisin-kunci\kuisin-rilis.jks`); lokasi dan sandinya ada di `android/key.properties` (tidak di-commit). **Cadangkan folder `kuisin-kunci` di tempat aman.** Bila kunci ini hilang, versi baru tidak bisa memperbarui aplikasi yang sudah terpasang: semua siswa harus menghapus Kuisin dulu. Build rilis sengaja gagal bila `key.properties` tidak ada.

APK rilis berisi ARM 32-bit + 64-bit (x86 dibuang di `android/app/build.gradle.kts`). **Jangan** build dengan `--target-platform` satu ABI: HP Android 32-bit akan memasang APK itu lalu layar hitam.

Dua hal di `android/` yang wajib tetap ada agar APK rilis tidak berhenti di layar hitam: izin `INTERNET` di `src/main/AndroidManifest.xml` (manifest debug memilikinya, jadi kekurangannya tidak terlihat saat `flutter run`), dan R8 dimatikan (`isMinifyEnabled = false`) karena `shared_preferences_android` dipanggil lewat JNI. Selalu uji APK rilis di HP sungguhan sebelum diunggah: `adb install -r` lalu buka aplikasinya.

---

## 🌙 Dark Mode (dikerjakan bertahap)

Warna yang berubah antar mode diambil lewat `context.warna` ([`lib/core/theme/warna_kuisin.dart`](lib/core/theme/warna_kuisin.dart)), bukan `AppColors` langsung. Saklar `temaGelapSiap` di [`mode_tema.dart`](lib/core/theme/mode_tema.dart) mengaktifkan pilihan Tampilan di panel Akun (bawaan: ikuti sistem HP). Untuk mengecek layar saat pengerjaan: `flutter run --dart-define=KUISIN_TEMA=gelap`.

Memindahkan satu layar: `python tool/pindah_warna.py <file.dart>` lalu `python tool/pindah_warna.py --nada <file.dart>` (palet pastel → `context.latarNada/tepiNada/teksNada`; aman dijalankan ulang, blok bertanda `// pindah_warna: lewati … selesai` tidak disentuh), lalu perbaiki `const` yang tidak valid dengan bantuan `flutter analyze`, dan periksa sisa `Colors.white` (latar kartu → `context.warna.permukaan`; teks di atas oranye tetap putih).

- [x] Tema dasar (tombol, kolom isian, dialog, menu bawah, snackbar)
- [x] Masuk, Daftar, Masukkan Kode, Buat Kata Sandi Baru, panel Akun
- [x] Splash, dashboard siswa, kelas, kode/konfirmasi kuis, pengerjaan kuis, hasil
- [x] Dashboard guru, kuis & soal (termasuk generator AI), kelas, penilaian, analitik, rekap & prediksi
- [x] Widget bersama: `PuffyCard`, `ui_states`, `KuisinIconBox`, `KesulitanChip`, empty state, pratinjau gambar
- [x] `temaGelapSiap = true`; pilihan Tampilan (Terang/Gelap/Ikuti sistem) di panel Akun
- [ ] Cek akhir di HP sebelum rilis (terutama halaman hasil kuis dan daftar kelas guru)

---

## 👥 Manajemen Peran Pengguna (Guru, Siswa, Admin)

Setiap akun baru yang mendaftar lewat aplikasi berperan **Siswa (`student`)**. Siswa hanya bisa membuka halaman siswa, dan guru hanya halaman guru.

Untuk menjadikan akun sebagai **Guru (`teacher`)**, ubah kolom `role` di tabel `profiles` (Table Editor) dari `'student'` menjadi `'teacher'`. Pengguna perlu keluar lalu masuk lagi agar perubahan peran terbaca.

Untuk menjadikan guru sebagai **Admin** (melihat detail teknis ML), jalankan di SQL Editor:

```sql
UPDATE public.profiles SET is_admin = true
WHERE id = (SELECT id FROM auth.users WHERE email = 'email@owner.com');
```

Penanda `is_admin` tidak bisa diubah dari aplikasi.

---

## 📱 Fitur Utama Aplikasi

### 👨‍🏫 Fitur Guru
1. **Dashboard & Ringkasan:** Statistik metrik total kuis, total kelas, dan antrean esai yang perlu dinilai.
2. **Manajemen Kuis:**
   - Pembuatan kuis dengan status *Draft*, *Published*, atau *Closed*.
   - Metode akses: **Kode Akses**, **Kelas**, atau **Keduanya**.
   - Pengaturan batas waktu pengerjaan (*timer*) dan kuota maksimal percobaan.
3. **Editor Soal Interaktif:**
   - Butir soal Pilihan Ganda (A s/d F) dengan penentuan kunci jawaban aman.
   - Butir soal Esai dengan bobot poin kustom.
   - *Drag-and-Drop Reordering* untuk mengatur urutan nomor soal.
4. **Manajemen Kelas:**
   - Pembuatan kelas dengan *join code* 6 karakter unik.
   - Roster daftar siswa terdaftar & fungsi pengelolaan anggota.
5. **Penilaian Esai:**
   - Daftar kuis berstatus `pending_grading`.
   - Evaluasi jawaban esai siswa berdampingan dengan butir soal & batas poin.
   - Kalkulasi nilai akhir otomatis begitu semua esai selesai diperiksa.
6. **Learning Analytics:**
   - Grafik batang distribusi perolehan nilai siswa (`fl_chart`).
   - Rata-rata kelas, tingkat kelulusan (%), nilai tertinggi & terendah.
   - **Analisis Butir Soal (*Item Analysis*):** Identifikasi butir soal tersulit (<50% benar) untuk bahan remedial.
   - Tabel peringkat siswa (*Leaderboard*).

---

### 👨‍🎓 Fitur Siswa
1. **Dashboard Siswa:**
   - Akses instan ke kuis dari kelas yang diikuti.
   - Modal gabung kelas via kode kelas 6 karakter.
   - Modal buka kuis langsung via kode akses.
2. **Layar Pengerjaan Kuis (*Quiz Taking*):**
   - *Live Countdown Timer* dengan peringatan waktu mendesak.
   - *Autosave* jawaban instan (Pilihan Ganda) dan *debounce* (Esai).
   - Palet grid navigasi nomor soal (*answered* vs *unanswered*).
   - Dialog konfirmasi pengiriman dengan peringatan soal yang belum dijawab.
   - Proteksi keluar aplikasi tanpa sengaja (*PopScope*).
3. **Layar Hasil Percobaan:**
   - Kartu skor heroik gradien (skala 0-100).
   - Status penilaian instan (Pilihan Ganda) atau *Menunggu Penilaian Guru* (Esai).
   - Riwayat seluruh percobaan kuis sebelumnya.

---

## 🧪 Pengujian & Verifikasi Kualitas

```bash
# Analisis statis linter (0 issues)
flutter analyze

# Unit & Widget Test (Passed)
flutter test
```
