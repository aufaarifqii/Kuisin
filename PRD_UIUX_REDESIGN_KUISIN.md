# PRD — Redesign UI/UX Kuisin v3

> **Cara pakai dokumen ini (untuk AI/developer):** Dokumen ini adalah satu-satunya sumber kebenaran untuk membangun ulang seluruh tampilan Kuisin. Kerjakan berurutan sesuai **Bagian 14 (Urutan Eksekusi)**. Semua layar, state, komponen, dan acceptance criteria ada di sini. **Jangan mengubah logika bisnis, model data, repository, datasource, Edge Function, maupun skema Supabase.** Hanya lapisan presentasi (`lib/presentation/**`, `lib/core/theme/**`, `lib/core/constants/app_colors.dart`, `lib/core/constants/app_strings.dart`, dan widget bersama).

---

## 1. Ringkasan Produk

| Item | Isi |
|---|---|
| Nama | **Kuisin** — tagline *"Belajar seru, progres terukur."* |
| Jenis | Aplikasi LMS ringan + CBT (Computer Based Test) untuk sekolah |
| Platform | Flutter (target utama Android; layout harus tetap aman di tablet/desktop) |
| Backend | Supabase (Auth, Postgres + RLS, Edge Functions: `start-attempt`, `save-answer`, `submit-attempt`, `grade-essay`, `generate-quiz`) |
| State mgmt | Riverpod 2.x |
| Navigasi | go_router 14.x |
| Grafik | fl_chart |
| Font | Google Fonts **Nunito** (sudah dipakai) |
| Maskot | **Kiko** (rubah oranye, `KikoMascot` via `CustomPaint`, 5 ekspresi: `semangat`, `thinking`, `yeay`, `encouraging`, `idea`) |
| Peran | `student` (default saat daftar), `teacher` (di-set admin lewat tabel `profiles`) |
| Bahasa UI | Indonesia (informal-sopan, "kamu" untuk siswa, "Anda" untuk guru) |

### 1.1 Latar Belakang Redesign
UI saat ini sudah berfungsi tetapi dibangun bertahap per fitur, sehingga:
- Gaya antar layar belum seragam (spacing, radius, tinggi tombol, gaya kartu berbeda-beda).
- Beberapa layar sangat besar dalam satu file (`student_dashboard_screen.dart` ±49 KB, `quiz_taking_screen.dart` ±40 KB, `class_detail_screen.dart` ±29 KB, `quiz_analytics_screen.dart` ±29 KB, `ai_question_generator_sheet.dart` ±28 KB) — sulit dirawat.
- Hierarki informasi di dashboard belum menonjolkan "apa yang harus saya lakukan sekarang".
- Belum ada dark mode, belum ada design token terpusat selain warna, belum ada standar state (loading/empty/error) yang konsisten, dan aksesibilitas belum dirancang eksplisit.

### 1.2 Tujuan
1. **Konsisten:** satu design system (token + komponen) dipakai di semua layar.
2. **Jelas:** siswa langsung tahu kuis berikutnya yang harus dikerjakan; guru langsung tahu apa yang perlu dinilai.
3. **Fokus saat ujian:** layar pengerjaan kuis minim distraksi, tahan salah-tekan, tegas soal waktu dan anti-kecurangan.
4. **Menyenangkan:** kepribadian Kiko dan gamifikasi ringan (XP/level) tanpa mengganggu keseriusan ujian.
5. **Mudah dirawat:** file dipecah, widget dipakai ulang.

### 1.3 Non-Tujuan (di luar cakupan)
- Perubahan skema DB, RLS, Edge Function, atau logika scoring.
- Fitur baru yang butuh backend baru (chat, forum, notifikasi push, panel admin).
- Mengganti stack (tetap Riverpod + go_router + Material 3).
- Tidak menghapus/mengganti nama route yang sudah ada.

---

## 2. Persona & Konteks Penggunaan

### P1 — Siswa (SMP/SMA, 12–18 tahun)
- Perangkat: HP Android entry–mid level, layar 5.5"–6.7", kadang koneksi lambat.
- Kebutuhan: gabung kelas dengan kode, buka kuis, kerjakan kuis tanpa panik, lihat nilai & riwayat.
- Pain point: takut salah klik kirim, tidak tahu sisa waktu, bingung kuis mana yang belum dikerjakan.
- Konteks: sering dikerjakan di kelas dalam mode ujian (kiosk/`LockTask`, `FLAG_SECURE`).

### P2 — Guru (Wali Kelas & Guru Mapel)
- Perangkat: HP / tablet / kadang laptop (Flutter desktop/web).
- Kebutuhan: buat kelas & mapel, buat kuis + soal (manual atau AI), publikasi, nilai esai, lihat analitik butir soal.
- Pain point: alur buat kuis panjang, antrean esai tidak jelas, data analitik sulit dibaca.
- Terdapat dua sub-peran dalam kelas: **Wali Kelas (pemilik)** dan **Guru Mapel** (izin: boleh kelola siswa / hanya lihat mapel).

---

## 3. Design System

### 3.1 Prinsip Desain
1. **Hangat & ramah** — oranye, krem, sudut membulat, maskot.
2. **Satu aksi utama per layar** — satu tombol primer yang jelas.
3. **Fokus-dulu saat ujian** — kurangi dekorasi, perbesar target sentuh.
4. **Status selalu terlihat** — chip status (Draft/Dipublikasikan/Ditutup, Menunggu Penilaian, dll.) konsisten warnanya.
5. **Tidak pernah layar kosong tanpa arahan** — setiap empty state punya Kiko + teks + CTA.

### 3.2 Warna (pertahankan palet saat ini, rapikan jadi token)
Sumber: `lib/core/constants/app_colors.dart`. **Jangan ubah nilai hex yang ada**; hanya tambah token dark mode.

| Token | Hex | Pemakaian |
|---|---|---|
| `primary` | `#FF6B00` | Tombol utama, tab aktif, progres |
| `primaryLight` | `#FF914D` | Gradien, hover/pressed |
| `primaryDark` | `#D95200` | Teks di atas container terang, pressed |
| `primaryContainer` | `#FFEBDC` | Latar chip/ikon, item terpilih |
| `secondary` | `#FFB800` | Badge level/XP, bintang |
| `secondaryContainer` | `#FFF3CD` | Latar badge |
| `tertiary` | `#FF8A65` | Aksen lembut |
| `background` | `#FDF8EE` | Latar layar (krem) |
| `surface` | `#FFFFFF` | Kartu |
| `surfaceVariant` | `#FFF5EA` | Kartu sekunder/input |
| `outline` / `outlineVariant` | `#EADACD` / `#F3E8DD` | Border |
| `onSurface` | `#2E1E17` | Teks utama (cokelat tua) |
| `onSurfaceVariant` | `#756055` | Teks sekunder |
| `success` / `warning` / `error` / `info` | `#10B981` / `#F59E0B` / `#EF4444` / `#3B82F6` | Umpan balik |

**Warna status percobaan (wajib konsisten di seluruh app):**

| Status (`AttemptStatus`) | Label | Foreground | Background |
|---|---|---|---|
| `inProgress` | Sedang Dikerjakan | `#2563EB` | `#EFF6FF` |
| `submitted` | Dikirim | `#9333EA` | `#F3E8FF` |
| `pendingGrading` | Menunggu Penilaian | `#D97706` | `#FEF3C7` |
| `graded` | Selesai Dinilai | `#10B981` | `#D1FAE5` |
| `expired` | Kedaluwarsa | `#6B7280` | `#F3F4F6` |

**Status kuis (`QuizStatus`):** Draft = abu (`expired` style), Dipublikasikan = hijau (`graded` style), Ditutup = merah lembut (`errorContainer`/`onErrorContainer`).

**Dark mode (BARU):** buat `AppTheme.darkTheme`. Latar `#1B1410`, surface `#261C16`, surfaceVariant `#2F231B`, outline `#4A382C`, onSurface `#F6EADF`, onSurfaceVariant `#C4AE9F`. Primary tetap `#FF6B00` (kontras teks di atasnya: putih, tebal ≥ 600). Ikuti `ThemeMode.system`; tambahkan pilihan Terang/Gelap/Sistem di Profil.
> **Kecuali** layar pengerjaan kuis: boleh mengikuti tema, tapi jangan memakai warna status yang menurunkan keterbacaan soal.

### 3.3 Tipografi (Nunito)
| Peran | Ukuran / Berat | Contoh |
|---|---|---|
| Display | 32 / 800 | Skor besar di hasil |
| Headline | 24 / 800 | Judul layar utama |
| Title L | 20 / 700 | Judul AppBar |
| Title M | 16 / 700 | Judul kartu |
| Body L | 16 / 500 | Teks soal |
| Body M | 14 / 500 | Teks umum |
| Label | 12–13 / 700 | Chip, tombol kecil, caption |
Aturan: soal ujian minimal 16 sp, line-height 1.5. Hormati *text scale* sistem sampai 1.3× tanpa overflow (gunakan `Flexible`/`Wrap`, hindari tinggi tetap pada teks).

### 3.4 Spacing, Radius, Elevasi
- Skala spacing (kelipatan 4): `4, 8, 12, 16, 20, 24, 32, 40`. Padding layar horizontal **16** (HP), **24** (tablet).
- Radius: kartu **20**, tombol **16**, input **16**, chip **999** (pill), bottom sheet atas **28**, dialog **24**.
- Kartu: elevasi 0 + border `outlineVariant` 1.5px (gaya saat ini). Elevasi hanya untuk FAB dan bottom sheet.
- Ukuran target sentuh minimal **48×48 dp**.

### 3.5 Ikon & Ilustrasi
- Ikon: Material Icons **rounded** (`*_rounded`) agar seragam.
- Maskot Kiko dipakai di: splash, auth header, empty state, hasil kuis, dialog peringatan. Pemetaan ekspresi:
  - `semangat` → splash, login, dashboard kosong
  - `thinking` → loading panjang, menunggu penilaian
  - `yeay` → nilai ≥ KKM / berhasil gabung kelas / semua esai selesai
  - `encouraging` → nilai rendah, gagal, kuis kedaluwarsa
  - `idea` → AI generator, tips

### 3.6 Motion
- Transisi halaman: fade-through 200–250 ms. Tab: slide ringan.
- Skor hasil: *count-up* 800 ms.
- Timer < 60 detik: berdenyut halus (opacity/scale 1.0↔1.05, 1 s). Hormati `MediaQuery.disableAnimations`.
- Loading daftar: **shimmer** (paket `shimmer` sudah ada), bukan spinner polos.

### 3.7 Aksesibilitas
- Kontras teks ≥ 4.5:1 (cek oranye di atas putih: pakai teks putih tebal ≥ 16 sp atau `primaryDark` untuk teks kecil).
- Jangan andalkan warna saja: status selalu punya **ikon + label**.
- `Semantics` untuk timer, palet nomor soal, pilihan jawaban (label "Pilihan A, terpilih").
- Mendukung navigasi keyboard/TalkBack; urutan fokus logis.

---

## 4. Komponen Bersama (`lib/presentation/shared/widgets/`)

Komponen yang **sudah ada** dan harus di-restyle: `AuthHeader`, `EmptyStateWidget`, `KikoMascot`, `KuisinAppBar`, `KuisinButton`, `KuisinTextField`, `SplashScreen`.

Komponen **baru** yang harus dibuat (satu file per komponen):

| Komponen | Fungsi | Varian/Props kunci |
|---|---|---|
| `KuisinCard` | Kartu standar (radius 20, border) | `onTap`, `padding`, `accentColor` (garis kiri opsional) |
| `StatusChip` | Chip status dengan ikon+label | `AttemptStatus` / `QuizStatus` / `QuestionType` |
| `StatTile` | Angka metrik + label + ikon | `value`, `label`, `icon`, `tone` |
| `SectionHeader` | Judul seksi + aksi "Lihat semua" | `title`, `actionLabel`, `onAction` |
| `KuisinSearchBar` | Pencarian + filter chip | `hint`, `onChanged` |
| `FilterChipRow` | Baris chip filter horizontal | `options`, `selected` |
| `CodeBadge` | Tampilkan kode (6 karakter) + tombol salin | `code`, `onCopy` |
| `LoadingList` | Shimmer skeleton daftar | `itemCount`, `variant` |
| `ErrorState` | Kiko `encouraging` + pesan + tombol "Coba Lagi" | `message`, `onRetry` |
| `ConfirmDialog` | Dialog konfirmasi (destruktif/normal) | `title`, `message`, `confirmLabel`, `destructive` |
| `KuisinBottomSheet` | Wrapper bottom sheet (drag handle, radius 28) | `title`, `child` |
| `ScoreRing` | Lingkaran skor 0–100 animasi | `score`, `size`, `passed` |
| `TimerPill` | Pill sisa waktu, berubah warna | `remaining`, `warnAt`, `dangerAt` |
| `QuestionNumberGrid` | Grid nomor soal (terjawab/belum/aktif/ditandai) | `states`, `onSelect` |
| `XpLevelBadge` | Badge level + bar XP | `xp`, `level` |
| `AdaptiveScaffold` | Layout adaptif: bottom nav (HP) / NavigationRail (≥ 840 dp) | `destinations`, `body` |
| `AttachmentPreview` | Pratinjau foto/PDF lampiran jawaban | `url`, `onTapZoom` |

**Standar tombol (`KuisinButton`):** varian `primary` (isi oranye), `secondary` (outline), `tonal` (primaryContainer), `danger`, `text`. Tinggi 52, radius 16, status `loading` (spinner + disabled), ikon opsional di depan.
**Standar input (`KuisinTextField`):** label mengambang, radius 16, fill `surfaceVariant`, pesan error di bawah, ikon prefix, toggle lihat sandi.

### 4.1 Standar State (WAJIB di setiap layar berdata)
| State | Tampilan |
|---|---|
| Loading | `LoadingList` shimmer sesuai bentuk konten |
| Empty | `EmptyStateWidget`: Kiko + judul + 1 kalimat arahan + CTA |
| Error | `ErrorState`: pesan ramah (jangan tampilkan `$e` mentah ke pengguna) + "Coba Lagi" |
| Offline | Banner tipis di atas "Tidak ada koneksi — data tersimpan terakhir ditampilkan" (jika data cache ada) |
| Sukses | `SnackBar` floating dengan ikon centang, 3 detik |
| Pull-to-refresh | Tersedia di semua daftar (menggantikan tombol "Segarkan" di AppBar bila memungkinkan) |

---

## 5. Arsitektur Navigasi & Peta Layar

### 5.1 Route (JANGAN diubah namanya — sumber: `AppRoutes` di `app_router.dart`)

```
/                                   → SplashScreen
/login                              → LoginScreen
/register                           → RegisterScreen

/teacher                            → TeacherDashboardScreen  (bottom nav 4 tab)
/teacher/quizzes                    → TeacherQuizListScreen
/teacher/quizzes/create             → CreateQuizScreen
/teacher/quizzes/:quizId/edit       → EditQuizScreen
/teacher/quizzes/:quizId/questions  → QuestionListScreen
/teacher/quizzes/:quizId/analytics  → QuizAnalyticsScreen
/teacher/classes                    → TeacherClassListScreen
/teacher/classes/create             → CreateClassScreen
/teacher/grading                    → GradingListScreen
/teacher/grading/:attemptId/essay/:answerId → EssayGradingScreen

/student                            → StudentDashboardScreen
/student/quizzes                    → AvailableQuizzesScreen
/student/attempts/:attemptId        → QuizTakingScreen
/student/attempts/:attemptId/result → AttemptResultScreen
```
Catatan: `ClassDetailScreen` (guru) dan `StudentClassDetailScreen` saat ini dibuka dari daftar kelas (push), bukan route terdaftar. **Boleh** menambah route baru untuk keduanya (mis. `/teacher/classes/:classId`, `/student/classes/:classId`) bila perlu deep-link, tanpa mengubah route yang ada. Tambah juga `/profile` per-peran bila Profil dibuat sebagai layar penuh (lihat 6.3).

### 5.2 Struktur Navigasi
- **Guru:** `NavigationBar` bawah 4 tab — **Dashboard · Kuis · Kelas · Penilaian** (badge angka pada Penilaian = jumlah esai menunggu). Di layar ≥ 840 dp → `NavigationRail`.
- **Siswa:** 3 tab — **Beranda · Kelas · Riwayat** (saat ini berupa tab/section di `StudentDashboardScreen`). FAB/tombol utama "Masukkan Kode" (gabung kelas / buka kuis via kode) selalu mudah dijangkau di Beranda.
- Tombol back ganda "Ketuk lagi untuk keluar" dipertahankan di layar root (login, dashboard).
- Redirect auth + role-based (`getRoleBasedRoute`) **tidak berubah**.

### 5.3 Diagram Alur
```
Splash → (belum login) Login ⇄ Register
       → (login, role=student) Beranda Siswa
              ├─ Gabung Kelas (kode 6 char) → Detail Kelas → Mulai Kuis → Pengerjaan → Hasil
              └─ Buka Kuis via Kode → Mulai Kuis → Pengerjaan → Hasil
       → (login, role=teacher) Dashboard Guru
              ├─ Kelas → Buat/Gabung Kelas → Detail Kelas (Mapel/Siswa/Guru)
              ├─ Kuis → Buat Kuis → Kelola Soal (manual / AI) → Publikasikan → Analitik
              └─ Penilaian → Daftar → Penilaian Esai
```

---

## 6. Spesifikasi Layar (Detail)

> Format tiap layar: **Tujuan · Data · Layout · Komponen · Interaksi · State · Acceptance Criteria**. Teks UI yang tercantum adalah teks bawaan yang boleh dipertahankan.

### 6.1 Umum / Auth

#### S-01 Splash (`splash_screen.dart`)
- **Tujuan:** pintu masuk, cek sesi, redirect.
- **Layout:** latar krem, `KikoMascot(semangat)` ukuran 140 dengan animasi masuk (scale+fade), wordmark "Kuisin", tagline "Belajar seru, progres terukur.", indikator loading tipis di bawah.
- **Interaksi:** otomatis ke `/login` atau dashboard sesuai role (logika existing).
- **AC:** tidak lebih dari ~1.5 dtk jika sesi cepat tersedia; tidak berkedip putih saat transisi; tidak ada teks hard-code di luar `AppStrings`.

#### S-02 Login (`login_screen.dart`)
- **Tujuan:** masuk dengan email + kata sandi.
- **Layout:** `AuthHeader` (Kiko + "Selamat datang!" + "Masuk ke akun Anda untuk melanjutkan."), form dalam kartu, tombol "Masuk" (primary, full-width), tautan "Lupa Kata Sandi?", tautan "Belum punya akun? Daftar".
- **Field:** Email (validasi: "Masukkan alamat email yang valid."), Kata sandi (toggle mata, error: "Masukkan kata sandi").
- **Dialog Lupa Sandi:** bottom sheet/dialog, 1 field email, tombol "Kirim Link Reset"; sukses → snackbar; gagal → "Gagal mengirim email reset. Periksa kembali alamat email Anda."
- **Pesan error ramah (pertahankan pemetaan):** `Invalid login credentials` → "Email atau kata sandi salah."; `Email not confirmed` → "Email belum dikonfirmasi. Periksa kotak masuk Anda."; lainnya → "Terjadi kesalahan. Silakan coba lagi."
- **State:** tombol loading saat proses; keyboard tidak menutupi field (scroll otomatis); `TextInputAction.next/done`; autofill email & password.
- **AC:** bisa submit dengan tombol "Done" keyboard; error tampil inline atau banner merah lembut, bukan dialog; layar tidak overflow pada tinggi 640 dp dengan keyboard terbuka.

#### S-03 Register (`register_screen.dart`)
- **Field:** Nama lengkap, Email, Password (min. 8 karakter), Ulangi kata sandi.
- **Info:** catatan "Akun baru akan terdaftar sebagai siswa. Akun guru dibuat oleh admin." tampil sebagai *info banner* (ikon info) di atas tombol.
- **Sukses:** "Pendaftaran berhasil! Periksa email Anda untuk konfirmasi." → tampilkan layar sukses singkat dengan Kiko `yeay` + tombol "Ke halaman masuk".
- **Error:** "Email ini sudah terdaftar. Silakan masuk." (dengan tautan ke Login).
- **AC:** indikator kekuatan sandi sederhana (lemah/cukup/kuat); validasi konfirmasi sandi real-time.

---

### 6.2 Siswa

#### S-10 Beranda Siswa (`student_dashboard_screen.dart`) — **layar terpenting siswa**
- **Tujuan:** menjawab "apa yang harus kukerjakan sekarang?" dalam < 3 detik.
- **Data:** profil (nama, XP/level), kuis tersedia (judul, jumlah soal `questionCount`, `maxAttempts`, durasi, mapel/kelas), riwayat percobaan, daftar kelas yang diikuti.
- **Layout (atas→bawah):**
  1. **Header sapaan:** "Halo, {nama}!" + avatar inisial + `XpLevelBadge`.
  2. **Dua aksi cepat (kartu bersisian):** "Gabung Kelas" (ikon grup) dan "Buka Kuis via Kode" (ikon kunci). Keduanya membuka bottom sheet input kode.
  3. **Seksi "Kuis Tersedia"** (`SectionHeader` + "Cari Kuis"): kartu kuis horizontal/vertikal — judul, mapel, `{n} Soal`, durasi atau "Tanpa batas waktu", "Maks. {n}x percobaan", sisa percobaan, tombol **Kerjakan**. Kuis `inProgress` ditampilkan paling atas dengan chip "Lanjutkan" dan sisa waktu.
  4. **Seksi "Kelasku"** (ringkas, kartu horizontal scroll) → "Buka Kelas".
  5. **Seksi "Riwayat Hasil"**: 3–5 terakhir (judul, tanggal, `StatusChip`, nilai) + "Lihat semua".
- **Bottom sheet "Gabung ke Kelas":** field 6 karakter (huruf besar otomatis, contoh "A8K9X2"), tombol "Gabung". Sukses → snackbar + Kiko `yeay`; kode salah → error inline.
- **Bottom sheet "Buka Kuis via Kode":** field kode (contoh "BI0LOG1"), tombol "Mulai Kuis". Gagal → dialog "Gagal Memulai Kuis" dengan alasan ramah.
- **Konfirmasi mulai kuis:** sheet ringkasan (judul, jumlah soal, durasi, sisa percobaan, peringatan "Waktu akan mulai dihitung begitu Anda menekan tombol 'Mulai Kuis'." dan info Mode Anti-Kecurangan) → tombol "Mulai Kuis".
- **State kosong:** belum ada kelas → "Belum bergabung ke kelas" / "Tekan tombol 'Gabung Kelas' di atas dan masukkan 6 digit kode dari gurumu" + CTA "Gabung Kelas Sekarang". Belum ada riwayat → "Belum ada riwayat kuis" / "Kuis yang sudah kamu selesaikan akan muncul nilainya di sini".
- **Error:** "Gagal memuat kuis" / "Gagal memuat riwayat" → `ErrorState` + coba lagi (jangan tampilkan `$err`).
- **Tombol keluar:** di menu avatar → `ConfirmDialog` "Apakah Anda yakin ingin keluar?" (Batal/Keluar).
- **AC:** kuis yang sedang berjalan selalu paling atas; pull-to-refresh; file dipecah menjadi widget terpisah (`quiz_card.dart`, `join_code_sheet.dart`, `history_tile.dart`, `class_chip_card.dart`) masing-masing < 250 baris.

#### S-11 Daftar Kuis Tersedia (`available_quizzes_screen.dart`)
- Saat ini hanya stub (±474 B). **Bangun penuh:** `KuisinSearchBar` + `FilterChipRow` (Semua · Belum dikerjakan · Sedang berjalan · Selesai), daftar `QuizCard`, urut terdekat/terbaru, empty state "Belum ada kuis tersedia".
- **AC:** pencarian berdasarkan judul/mapel; filter instan tanpa reload.

#### S-12 Detail Kelas (Siswa) (`student_class_detail_screen.dart`)
- **Layout:** header kelas (nama, deskripsi, jumlah siswa, Wali Kelas), seksi **"Mata Pelajaran & Kuis"**: akordeon per mapel — nama mapel, "Pengampu Mapel" (nama guru), daftar kuis (judul, soal, durasi/"Tanpa batas waktu", sisa percobaan "Tanpa batas"/n, tombol **Kerjakan**).
- **Empty:** "Belum ada Mata Pelajaran" / "Guru di kelas ini belum menambahkan mata pelajaran"; mapel tanpa kuis: "Belum ada kuis yang tersedia untuk mata pelajaran ini."
- **Aksi:** keluar dari kelas (opsional, hanya jika sudah ada logika) lewat menu ⋮ + `ConfirmDialog`.
- **Sheet "Mulai Kuis":** sama dengan S-10.

#### S-13 Pengerjaan Kuis (`quiz_taking_screen.dart`, `quiz_taking_controller.dart`) — **layar paling kritis**
- **Tujuan:** mengerjakan soal PG & esai dengan aman, jelas, tanpa salah tekan.
- **Perilaku existing yang WAJIB tetap:** autosave PG instan & esai debounce; timer hitung mundur server-driven; `PopScope` blok keluar tak sengaja; `FLAG_SECURE`; kiosk/LockTask (dijeda saat kamera/galeri); log pelanggaran via `log_quiz_violation`; lampiran jawaban esai (foto/PDF/teks, maks **10 MB**).
- **Layout:**
  - **Top bar ringkas:** tombol "Keluar"(disabled/konfirmasi), judul kuis (1 baris, ellipsis), `TimerPill` (hijau → kuning < 5 menit → merah berdenyut < 1 menit), progres "{n}/{total} terjawab" (linear progress tipis).
  - **Area soal (scroll):** nomor + `StatusChip` tipe soal (Pilihan Ganda/Esai) + bobot poin; teks soal Body L; gambar soal (jika ada; loading shimmer; error: "Gagal memuat gambar." + coba lagi).
  - **Jawaban PG:** kartu opsi besar (A–F), tinggi ≥ 56, radius 16; terpilih = border oranye 2px + latar `primaryContainer` + ikon centang; tap area penuh. Satu pilihan saja.
  - **Jawaban Esai:** `TextField` multiline min 6 baris, hint "Ketik jawaban lengkapmu di sini...", penghitung karakter, indikator "Tersimpan ✓ / Menyimpan…"; tombol lampiran (Kamera, Galeri, File) → `AttachmentPreview` + hapus. File > 10 MB → snackbar "File {nama} ditolak. Ukuran file maksimal 10MB."
  - **Bar bawah tetap:** [Sebelumnya] [grid nomor ▦] [Berikutnya]; di soal terakhir "Berikutnya" berubah jadi **"Kirim Jawaban"**.
  - **Grid nomor soal (bottom sheet):** `QuestionNumberGrid` — status: terjawab (oranye terisi), belum (outline), aktif (ring tebal), *ragu-ragu* (opsional: ikon bendera — hanya UI lokal bila tak ada backend). Legenda di bawah.
- **Dialog Kirim ("Kirim Jawaban Kuis?")**: tampilkan ringkasan "{x} dari {y} terjawab", daftar nomor yang belum dijawab (chip, tap → loncat ke soal), tombol "Periksa Kembali" (tonal) dan "Kirim Sekarang" (primary). Saat mengirim: loading penuh + cegah double-tap. Gagal: "Gagal mengirim kuis" + coba lagi, **jawaban tidak hilang**.
- **Waktu habis:** modal tak dapat ditutup "Waktu habis" (Kiko `encouraging`) → otomatis submit → ke hasil.
- **Anti-kecurangan (UI):**
  - Sebelum mulai: kartu info "Mode Anti-Kecurangan" (screenshot diblokir, jangan keluar aplikasi, pelanggaran dicatat).
  - Saat kembali dari background: dialog "Peringatan!" (pelanggaran 1) → "Peringatan Kedua!" (2) → "Pelanggaran Terdeteksi!"/"Ujian Dibatalkan" (sesuai ambang existing). Tombol: "Saya Mengerti, Kembali ke Ujian"; saat dibatalkan: "Kembali ke Beranda". Tampilkan hitungan pelanggaran ("Pelanggaran 1 dari 3" — gunakan nilai ambang yang sudah ada di kode, jangan mengarang).
  - Banner kecil permanen: ikon perisai "Mode Aman aktif".
- **Aksesibilitas:** `Semantics` timer diumumkan tiap menit & di 1 menit terakhir; target sentuh ≥ 48; kontras timer merah ≥ 4.5:1.
- **AC:** tidak ada animasi berat yang menyebabkan jank; rotasi layar tidak mereset jawaban; tidak ada perubahan perilaku autosave; file dipecah (`question_view.dart`, `mc_option_tile.dart`, `essay_answer_field.dart`, `submit_dialog.dart`, `violation_dialog.dart`, `number_grid_sheet.dart`, `quiz_top_bar.dart`).

#### S-14 Hasil Pengerjaan (`attempt_result_screen.dart`)
- **Layout:** `ScoreRing` besar (skala 0–100, count-up) dengan Kiko sesuai nilai (`yeay` ≥ KKM; `encouraging` < KKM; `thinking` bila `pendingGrading`); `StatusChip`; ringkasan: benar/salah/kosong (PG), poin diperoleh, waktu pengerjaan, tanggal.
- **Kondisi:**
  - `graded` → skor final + pesan.
  - `pendingGrading` → ring abu + "Menunggu Penilaian Guru" + penjelasan "Nilai PG sudah masuk, esai sedang diperiksa" (tampilkan skor sementara bila datanya ada).
  - `expired` → "Waktu pengerjaan habis".
- **Riwayat percobaan:** daftar percobaan sebelumnya (ke-1, ke-2…, nilai, status, tanggal).
- **Aksi:** "Kembali ke Beranda" (primary); "Kerjakan Lagi" hanya jika sisa percobaan > 0.
- **Error:** "Gagal memuat hasil" → `ErrorState`.
- **AC:** tidak menampilkan kunci jawaban (kunci disimpan privat di server).

#### S-15 Profil Siswa (BARU, opsional-ringan)
- Avatar inisial, nama, email, `XpLevelBadge` (XP dari `profiles.xp`), pilihan tema (Terang/Gelap/Sistem), ganti kata sandi (kirim link reset), tombol Keluar.
- Dapat berupa bottom sheet dari avatar di S-10 bila tidak ingin route baru.

---

### 6.3 Guru

#### T-10 Dashboard Guru (`teacher_dashboard_screen.dart`) — kerangka bottom nav
- **Tab:** 0 Dashboard · 1 Kuis · 2 Kelas · 3 Penilaian (badge jumlah esai pending). Kerangka memakai `AdaptiveScaffold`.
- **Tab Dashboard:**
  1. Sapaan "Halo, {nama}" + tanggal.
  2. **Kartu prioritas "Perlu Nilai"** (besar, oranye lembut): angka esai menunggu + tombol "Nilai Sekarang" → tab Penilaian. Jika 0 → "Semua esai sudah dinilai 🎉" (Kiko `yeay`).
  3. Baris `StatTile`: **Total Kuis**, **Total Kelas**, **Perlu Nilai** (ketuk → tab terkait).
  4. **Aksi cepat:** "Buat Kuis Baru", "Buat Kelas Baru", "Gabung Kelas Mapel".
  5. **Kuis terbaru** (3 item) dengan `StatusChip` + "Semua Kuis".
- **Menu avatar:** Profil/Tema, Keluar (`ConfirmDialog`).
- **AC:** angka real-time dari provider existing; pull-to-refresh; ≥ 840 dp pakai NavigationRail.

#### T-11 Manajemen Kuis (`teacher_quiz_list_screen.dart`)
- **Layout:** `KuisinSearchBar` "Cari judul kuis..." + `FilterChipRow` (Semua · Draft · Dipublikasikan · Ditutup), FAB "Buat Kuis".
- **Kartu kuis:** judul, `StatusChip`, mapel/kelas, jumlah soal, durasi ("Tanpa batas"), maks. percobaan, `CodeBadge` kode akses bila ada, menu ⋮.
- **Menu ⋮ (urut):** Kelola Soal · Edit Pengaturan Kuis ("Judul, akses, waktu, & percobaan") · Lihat Analitik Kuis · Salin Kode Akses · Publikasikan Kuis ("Kuis akan dapat dikerjakan oleh siswa") · Tutup Kuis ("Siswa tidak bisa lagi memulai pengerjaan baru") · Hapus Kuis (merah, `ConfirmDialog` destruktif "Hapus Kuis?").
- **Feedback:** "Kuis berhasil dipublikasikan!", "Kuis berhasil ditutup.", "Kuis berhasil dihapus."
- **Empty:** "Belum ada kuis" / "Buat kuis pertama Anda sekarang" + tombol "Buat Kuis"; hasil filter kosong: "Tidak ada kuis yang cocok" / "Coba ubah kata kunci atau filter status".
- **Error:** `ErrorState` + "Coba Lagi".
- **AC:** Publikasikan hanya aktif jika kuis punya ≥ 1 soal (jika datanya tersedia; kalau tidak, tetap perilaku existing).

#### T-12 Buat Kuis (`create_quiz_screen.dart`)
- **Bentuk:** form bertahap (stepper 3 langkah) agar tidak panjang:
  1. **Informasi:** Judul Kuis*, Deskripsi/Petunjuk (opsional).
  2. **Akses:** segmented "Kode · Kelas · Keduanya"; bila Kode/Keduanya → "Kode Akses Kustom (Opsional)"; bila Kelas/Keduanya → pilih Mata Pelajaran (multi-select chip, wajib minimal 1: "Pilih minimal satu Mata Pelajaran untuk metode akses ini.").
  3. **Waktu & Percobaan:** switch "Batas Waktu Pengerjaan" ("Tanpa batas waktu (bebas)" / "Kuis dibatasi waktu (hitung mundur otomatis)") → "Durasi Pengerjaan (Menit)" (angka positif); "Maksimal Percobaan Siswa" (stepper − n +, min 1).
- **CTA:** "Buat Kuis & Lanjut ke Soal" → snackbar "Kuis berhasil dibuat sebagai Draft!" → ke `QuestionListScreen`.
- **Error:** "Gagal memuat mata pelajaran" (ramah) + coba lagi; "Gagal membuat kuis".
- **AC:** validasi per langkah; tombol Kembali tidak menghapus isian; ringkasan di langkah terakhir.

#### T-13 Edit Pengaturan Kuis (`edit_quiz_screen.dart`)
- Seksi kartu: **Informasi Kuis** · **Metode Akses Kuis** (+ "Kode Akses Kuis", "Pilih Mata Pelajaran yang Berhak:") · **Waktu & Batas Percobaan**.
- Validasi: "Judul kuis wajib diisi", "Durasi menit harus berupa angka positif", "Minimal 1 percobaan".
- CTA sticky bawah "Simpan Perubahan" → "Pengaturan kuis berhasil disimpan!". Peringatan jika kuis sudah punya percobaan siswa dan pengaturan sensitif diubah (hanya tampilan; ikuti aturan backend).

#### T-14 Kelola Soal (`question_list_screen.dart`)
- **Header:** judul kuis, `StatusChip`, ringkasan (jumlah soal, total poin).
- **Daftar soal:** `ReorderableListView` (drag handle jelas, haptic ringan) — kartu: nomor, potongan teks soal (2 baris), chip tipe (Pilihan Ganda/Esai), bobot poin, menu ⋮ (Edit Soal · Hapus Soal → `ConfirmDialog` "Hapus Soal?").
- **FAB speed-dial "Tambah Soal":** "Tambah Manual" & "Buat Soal dengan AI" (ikon ✨, Kiko `idea` pada empty state).
- **Empty:** "Belum ada butir soal" / "Rancang soal otomatis menggunakan AI atau tambahkan soal secara manual" + dua tombol.
- **AC:** urutan baru tersimpan seperti logika existing; tidak ada kedipan setelah reorder.

#### T-15 Form Soal (`question_form_sheet.dart`) — bottom sheet penuh
- Segmented tipe soal: **Pilihan Ganda | Esai**.
- Field: "Teks Pertanyaan / Soal" (multiline), gambar soal opsional, "Bobot Poin Soal".
- PG: daftar opsi A–F (`Opsi A...`), radio "jawaban benar" di tiap opsi, tombol "Tambah Opsi" (maks F; hapus opsi dengan swipe/ikon, min 2). Validasi: "Pilihan {X} tidak boleh kosong".
- Esai: info bahwa dinilai manual oleh guru.
- CTA "Simpan Soal"; error "Gagal menyimpan soal".
- **AC:** keyboard tidak menutupi tombol simpan; perubahan yang belum disimpan memicu konfirmasi saat sheet ditutup.

#### T-16 Generator Soal AI (`ai_question_generator_sheet.dart`)
- **Alur 3 langkah dalam satu sheet:**
  1. **Input:** "Instruksi / Materi Pembelajaran" (teks) dan/atau lampiran (Kamera · Galeri · File PDF · "PDFs and Text Files"); jumlah soal (slider `{n} Soal`); tipe (Pilihan Ganda / Esai / Campuran).
  2. **Proses:** tombol "✨ Buat Soal Sekarang" → layar loading dengan Kiko `thinking` + teks bergilir ("Membaca materi…", "Menyusun soal…").
  3. **Tinjau:** daftar soal hasil AI dengan checkbox (pilih/batal), bisa edit cepat, tombol "Rancang Ulang" dan "Tambahkan {n} Soal".
- **Error:** "Tidak dapat membuka file" (ramah), kegagalan AI → `ErrorState` + coba lagi; **pertahankan input** saat gagal.
- Label "Dibuat oleh AI — periksa kembali sebelum dipublikasikan" selalu terlihat di langkah 3.
- **AC:** file dipecah (`ai_input_step.dart`, `ai_loading_step.dart`, `ai_review_step.dart`).

#### T-17 Manajemen Kelas (`teacher_class_list_screen.dart`)
- **Layout:** daftar `KuisinCard` kelas — nama, deskripsi singkat, jumlah siswa, `CodeBadge` kode kelas 6 karakter (tombol salin), badge peran ("Wali Kelas" / "Guru Mapel"), menu ⋮ (Edit Kelas, Hapus Kelas → "Hapus Kelas?").
- **Aksi atas:** FAB "Buat Kelas Baru" + tombol "Gabung Kelas Guru" (sheet: "Masukkan kode kelas 6 karakter yang dibuat oleh Wali Kelas." contoh X1Y2Z3; validasi "Kode kelas tidak boleh kosong." / "Kode kelas minimal 6 karakter."; sukses "Berhasil bergabung ke kelas sebagai Guru Mata Pelajaran!").
- **Edit kelas (sheet):** Nama Kelas ("Contoh: Matematika 10-A", "Nama kelas tidak boleh kosong."), Deskripsi (Opsional) → "Kelas berhasil diperbarui!".
- **Empty:** "Belum ada kelas" + CTA. **Error:** `ErrorState`.

#### T-18 Buat Kelas (`create_class_screen.dart`)
- Form sederhana (Nama Kelas*, Deskripsi) + CTA "Buat Kelas". Setelah sukses: layar/sheet sukses dengan `CodeBadge` besar + tombol **"Salin & Bagikan Kode"** (`share_plus`).

#### T-19 Detail Kelas (`class_detail_screen.dart`)
- **Header:** nama kelas, deskripsi, `CodeBadge` + "Salin & Bagikan Kode", menu ⋮ ("Edit Kelas").
- **TabBar 3 tab:**
  - **Mata Pelajaran:** daftar mapel (nama, jumlah kuis, guru pengampu), FAB "Buat Mapel Baru" (dialog "Nama Mata Pelajaran", contoh "Biologi, Matematika, B. Indonesia", validasi "Nama mapel tidak boleh kosong.", sukses "Mata Pelajaran berhasil dibuat!"), hapus mapel → "Hapus Mata Pelajaran?". Empty: "Belum ada Mata Pelajaran" / "Buat mata pelajaran untuk mengelompokkan kuis di kelas ini". Jika guru belum membuat: "Belum membuat Mata Pelajaran".
  - **Daftar Siswa:** daftar nama + tanggal gabung, aksi "Keluarkan dari kelas" → `ConfirmDialog` "Keluarkan Siswa?". Empty: "Belum ada siswa bergabung". Bila tanpa izin: banner "Akses Siswa Dibatasi".
  - **Daftar Guru:** Wali Kelas (Pemilik) dengan badge, Guru Mapel lain dengan keterangan izin ("Izin: Boleh mengelola siswa" / "Izin: Hanya melihat mapel saja"), diri sendiri diberi label "Anda", aksi "Keluarkan Guru?" (hanya Wali Kelas). Empty: "Belum ada Guru Mapel lain yang bergabung ke kelas ini."
- **AC:** setiap tab punya empty/error/loading sendiri; izin diterapkan di UI (sembunyikan aksi, bukan hanya menonaktifkan tanpa penjelasan).

#### T-20 Daftar Penilaian Esai (`grading_list_screen.dart`)
- **Layout:** dikelompokkan per kuis → per siswa; item: nama siswa, judul kuis, jumlah esai menunggu, waktu kirim, tombol **Beri Nilai**. Urut: terlama dulu.
- **Empty:** Kiko `yeay` "Semua esai sudah dinilai" / "Tidak ada jawaban esai siswa yang menunggu penilaian saat ini".
- Filter: per kuis/kelas (opsional).

#### T-21 Penilaian Esai (`essay_grading_screen.dart`)
- **Layout:** header siswa + progres "Esai {i} dari {n}"; kartu **Soal** (teks + poin maksimum); kartu **Jawaban Siswa:** (teks, selectable); **Lampiran Jawaban (Foto / File):** `AttachmentPreview`, "Ketuk foto untuk memperbesar" (viewer zoom, pinch); input nilai (angka, dengan batas 0–maks, chip cepat 0 / ½ / penuh).
- **Validasi:** "Masukkan nilai yang valid (angka ≥ 0)" (juga tolak > maks).
- **CTA:** "Simpan Nilai" / "Perbarui" (jika sudah dinilai) → "Nilai berhasil disimpan." Setelah semua selesai: "Semua esai telah dinilai! Status kuis berubah menjadi Selesai." (Kiko `yeay`). Tombol "Berikutnya" ke esai selanjutnya.
- **Error lampiran:** "Gagal memuat foto lampiran." / "Gagal memuat gambar lampiran." Empty: "Tidak ada soal esai untuk dinilai pada percobaan ini."

#### T-22 Analitik Pembelajaran (`quiz_analytics_screen.dart`)
- **Header:** judul kuis, filter kelas/mapel (jika relevan), tombol **Ekspor CSV** (`share_plus`/`open_file`; error "Gagal mengekspor CSV").
- **Baris `StatTile` (2×2 HP):** Rata-rata Nilai · Tingkat Kelulusan (%) · Nilai Tertinggi · Nilai Terendah.
- **Grafik distribusi nilai** (`fl_chart` BarChart): sumbu X rentang (0–20, 21–40, …), sumbu Y jumlah siswa; tooltip saat disentuh; warna oranye; label sumbu ≥ 11 sp.
- **Analisis Butir Soal:** daftar soal diurut tersulit; tiap baris: nomor, potongan soal, **% benar** (bar horizontal), badge "Sulit" bila < 50% (warna `warning`/`error`), tap → detail distribusi opsi (rincian per pilihan) bila data tersedia.
- **Leaderboard:** tabel peringkat siswa (peringkat 1–3 diberi medali emas/perak/perunggu, nama, nilai, waktu); "Tidak ada rincian waktu." bila kosong.
- **Empty:** "Belum ada data analitik" (Kiko `thinking`). **Error:** "Gagal memuat analitik" + coba lagi.
- **AC:** grafik tetap terbaca di 360 dp; ada alternatif teks (Semantics) untuk grafik; di tablet 2 kolom.

#### T-23 Profil Guru (BARU, ringan)
- Sama dengan S-15 namun tanpa XP; tambah info peran. Bisa sebagai bottom sheet dari avatar.

---

## 7. Konten & Microcopy
- Nada: ramah, singkat, aktif. Siswa pakai "kamu", guru pakai "Anda". Hindari istilah teknis (`Exception`, stack trace) di UI.
- Semua string pindahkan/satukan ke `lib/core/constants/app_strings.dart`.
- Pesan error pola: **apa yang terjadi + apa yang bisa dilakukan** ("Gagal memuat kuis. Periksa koneksi lalu coba lagi.").
- Format tanggal: `d MMM yyyy, HH:mm` (locale `id_ID`; inisialisasi `initializeDateFormatting('id_ID')`). Durasi: "45 menit", "Tanpa batas waktu". Nilai: bilangan bulat 0–100 (atau 1 desimal jika datanya desimal).

---

## 8. Responsivitas
| Lebar | Perilaku |
|---|---|
| < 600 dp (HP) | 1 kolom, bottom nav |
| 600–839 dp | 1–2 kolom kartu, padding 24 |
| ≥ 840 dp | `NavigationRail`, konten maks lebar 960 dp di tengah, analitik 2 kolom |
Orientasi landscape pada pengerjaan kuis: soal kiri, jawaban kanan bila lebar ≥ 840 dp; selain itu tetap 1 kolom.

---

## 9. Persyaratan Non-Fungsional
- **Performa:** 60 fps pada HP entry-level; daftar panjang pakai `ListView.builder`; gambar di-cache; hindari rebuild seluruh layar (gunakan `select`/`Consumer` sempit).
- **Ketahanan:** setiap panggilan jaringan punya state loading/error; aksi submit idempoten di UI (cegah double-tap).
- **Keamanan (jangan dilanggar oleh UI):** tidak pernah menampilkan/menyimpan kunci jawaban; jangan log data sensitif; `FLAG_SECURE` aktif selama kuis.
- **Kualitas kode:** `flutter analyze` 0 isu; tiap file layar < 300 baris (pecah ke widget); tidak ada warna/ukuran hard-code di layar (gunakan token dari `AppColors`/`AppTheme`/`AppSpacing`); tidak ada string hard-code di layar.
- **Pengujian:** tambah widget test untuk: `StatusChip`, `QuestionNumberGrid`, `TimerPill` (3 ambang warna), `ScoreRing`, dan golden/smoke test tiap layar utama pada 360×640 dan text-scale 1.3.

---

## 10. Struktur Berkas Target
```
lib/
  core/
    constants/ app_colors.dart (+dark tokens)  app_spacing.dart (BARU)  app_strings.dart
    theme/     app_theme.dart (light + dark)   app_text_styles.dart (BARU)
  presentation/
    shared/widgets/   (komponen Bagian 4, satu file per komponen)
    auth/             login_screen.dart  register_screen.dart  widgets/
    student/
      dashboard/  student_dashboard_screen.dart  available_quizzes_screen.dart  widgets/
      classes/    student_class_detail_screen.dart  widgets/
      quiz_taking/ quiz_taking_screen.dart  quiz_taking_controller.dart  widgets/
      results/    attempt_result_screen.dart  widgets/
    teacher/
      dashboard/ class_management/ quiz_management/ question_management/ grading/ analytics/  (masing-masing + widgets/)
```
Nama file layar & kelas `*Screen` **dipertahankan** agar `app_router.dart` tidak berubah.

---

## 11. Katalog Teks Status & Label (acuan enum)
- `AttemptStatus`: Sedang Dikerjakan · Dikirim · Menunggu Penilaian · Selesai Dinilai · Kedaluwarsa
- `QuestionType`: Pilihan Ganda · Esai
- `QuizStatus`: Draft · Dipublikasikan · Ditutup
- `QuizAccessMethod`: Kode Akses · Kelas · Kode & Kelas
- `UserRole`: teacher · student

---

## 12. Metrik Keberhasilan (acuan evaluasi)
| Metrik | Target |
|---|---|
| Siswa memulai kuis dari Beranda | ≤ 3 ketukan |
| Guru membuat kuis (judul → soal pertama) | ≤ 90 detik |
| Pengiriman kuis tidak sengaja | turun (ditekan dialog ringkasan + nomor belum dijawab) |
| Konsistensi komponen | 100% layar memakai komponen bersama |
| `flutter analyze` | 0 isu |
| Overflow di 360×640 & text-scale 1.3 | 0 |

---

## 13. Risiko & Catatan
- **Pemecahan file besar** rawan merusak state; pindahkan widget tanpa mengubah provider/controller.
- **Dark mode** pada brand oranye: uji kontras manual.
- **Layar kuis + kiosk:** jangan menambah dialog sistem/intent baru tanpa memanggil `AntiCheatService.pauseLockTask()`/`resumeLockTask()` (seperti pada kamera/galeri).
- **Ambang pelanggaran** & KKM: ambil dari kode/data existing; jika tidak ditemukan, jangan menebak — beri komentar `// TODO` dan pakai nilai konfigurasi.
- `available_quizzes_screen.dart` masih stub; `student/dashboard` memuat logika tab — periksa sebelum memecah.

---

## 14. Urutan Eksekusi untuk AI (kerjakan berurutan, commit per tahap, `flutter analyze` setelah tiap tahap)
1. **Fondasi:** `app_spacing.dart`, `app_text_styles.dart`, perbarui `AppTheme` (light + dark), `AppStrings`.
2. **Komponen bersama:** Bagian 4 (urut: `KuisinCard`, `StatusChip`, `KuisinButton`, `KuisinTextField`, `EmptyStateWidget`, `ErrorState`, `LoadingList`, `ConfirmDialog`, `KuisinBottomSheet`, `SectionHeader`, `StatTile`, `CodeBadge`, `KuisinSearchBar`, `FilterChipRow`, `ScoreRing`, `TimerPill`, `QuestionNumberGrid`, `XpLevelBadge`, `AttachmentPreview`, `AdaptiveScaffold`).
3. **Auth:** S-01, S-02, S-03.
4. **Siswa — alur ujian dulu:** S-13 → S-14 → S-10 → S-11 → S-12 → S-15.
5. **Guru — alur inti:** T-10 → T-11 → T-12 → T-13 → T-14 → T-15 → T-16.
6. **Guru — kelas & nilai:** T-17 → T-18 → T-19 → T-20 → T-21.
7. **Analitik:** T-22.
8. **Polesan:** dark mode, animasi, aksesibilitas (Semantics), responsif tablet, offline banner.
9. **Pengujian:** widget test + uji manual di 360×640, 412×915, tablet, text-scale 1.3, TalkBack.

### Definition of Done (per layar)
- [ ] Memakai token & komponen bersama, tanpa warna/ukuran/string hard-code
- [ ] State loading / empty / error / sukses lengkap
- [ ] Tidak overflow pada 360×640 dan text-scale 1.3
- [ ] Target sentuh ≥ 48 dp, `Semantics` terpasang pada elemen kunci
- [ ] Light & dark mode tampil benar
- [ ] Logika bisnis/provider tidak berubah; route tidak berubah
- [ ] `flutter analyze` bersih

---

## 15. Prompt Siap Pakai untuk AI Coding Agent
> Kamu adalah engineer Flutter senior. Baca `PRD_UIUX_REDESIGN_KUISIN.md` secara utuh. Bangun ulang seluruh UI/UX aplikasi Kuisin sesuai PRD tersebut dengan mengikuti **Bagian 14 (Urutan Eksekusi)**. Aturan keras: (1) jangan ubah logika bisnis, provider, repository, datasource, Edge Function, skema DB, atau nama route; (2) pertahankan perilaku anti-kecurangan, autosave, dan timer di layar pengerjaan kuis; (3) semua layar wajib punya state loading/empty/error; (4) gunakan hanya token warna/ukuran dari design system dan komponen bersama; (5) pecah file layar besar menjadi widget < 300 baris; (6) jalankan `flutter analyze` di setiap tahap dan perbaiki sampai 0 isu. Kerjakan satu tahap per iterasi, laporkan file yang diubah, lalu lanjut ke tahap berikutnya.
