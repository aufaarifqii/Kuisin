/// String constants untuk Kuisin
class AppStrings {
  AppStrings._();

  // App
  static const String appName = 'Kuisin';
  static const String appTagline = 'Belajar seru, progres terukur.';

  // Auth
  static const String login = 'Masuk';
  static const String logout = 'Keluar';
  static const String register = 'Daftar';
  static const String email = 'Email';
  static const String password = 'Kata Sandi';
  static const String confirmPassword = 'Konfirmasi Kata Sandi';
  static const String fullName = 'Nama Lengkap';
  static const String forgotPassword = 'Lupa Kata Sandi?';
  static const String loginWithGoogle = 'Masuk dengan Google';
  static const String dontHaveAccount = 'Belum punya akun?';
  static const String alreadyHaveAccount = 'Sudah punya akun?';
  static const String registerHere = 'Daftar di sini';
  static const String loginHere = 'Masuk di sini';

  // Roles
  static const String teacher = 'Guru';
  static const String student = 'Siswa';

  // Dashboard
  static const String dashboard = 'Dashboard';
  static const String myQuizzes = 'Kuis Saya';
  static const String myClasses = 'Kelas Saya';
  static const String analytics = 'Analitik';
  static const String results = 'Hasil';

  // Quiz
  static const String quiz = 'Kuis';
  static const String quizzes = 'Kuis';
  static const String createQuiz = 'Buat Kuis';
  static const String editQuiz = 'Edit Kuis';
  static const String deleteQuiz = 'Hapus Kuis';
  static const String publishQuiz = 'Publikasikan Kuis';
  static const String quizTitle = 'Judul Kuis';
  static const String quizDescription = 'Deskripsi';
  static const String quizAccessCode = 'Kode Akses';
  static const String quizTimeLimitMinutes = 'Batas Waktu (menit)';
  static const String quizNoTimeLimit = 'Tanpa Batas Waktu';
  static const String quizMaxAttempts = 'Jumlah Percobaan';
  static const String quizAccessMethod = 'Metode Akses';
  static const String quizDraft = 'Draft';
  static const String quizPublished = 'Dipublikasikan';
  static const String quizClosed = 'Ditutup';
  static const String enterAccessCode = 'Masukkan Kode Akses';
  static const String joinQuiz = 'Ikuti Kuis';

  // Questions
  static const String question = 'Soal';
  static const String questions = 'Soal';
  static const String addQuestion = 'Tambah Soal';
  static const String editQuestion = 'Edit Soal';
  static const String deleteQuestion = 'Hapus Soal';
  static const String questionText = 'Teks Soal';
  static const String questionType = 'Tipe Soal';
  static const String multipleChoice = 'Pilihan Ganda';
  static const String essay = 'Esai';
  static const String answerOptions = 'Pilihan Jawaban';
  static const String correctAnswer = 'Jawaban Benar';
  static const String addOption = 'Tambah Pilihan';
  static const String points = 'Poin';

  // Attempts
  static const String startQuiz = 'Mulai Kuis';
  static const String submitQuiz = 'Kirim Kuis';
  static const String continueQuiz = 'Lanjutkan Kuis';
  static const String attempt = 'Percobaan';
  static const String attempts = 'Percobaan';
  static const String attemptsRemaining = 'Percobaan Tersisa';
  static const String timeRemaining = 'Sisa Waktu';

  // Attempt Status
  static const String statusInProgress = 'Sedang Dikerjakan';
  static const String statusSubmitted = 'Dikirim';
  static const String statusPendingGrading = 'Menunggu Penilaian';
  static const String statusGraded = 'Selesai';
  static const String statusExpired = 'Kedaluwarsa';

  // Classes
  static const String classRoom = 'Kelas';
  static const String classes = 'Kelas';
  static const String createClass = 'Buat Kelas';
  static const String editClass = 'Edit Kelas';
  static const String className = 'Nama Kelas';
  static const String classDescription = 'Deskripsi Kelas';
  static const String joinCode = 'Kode Bergabung';
  static const String joinClass = 'Bergabung ke Kelas';
  static const String members = 'Anggota';
  static const String students = 'Siswa';

  // Grading
  static const String gradeEssay = 'Nilai Esai';
  static const String grading = 'Penilaian';
  static const String pendingGrading = 'Menunggu Penilaian';
  static const String score = 'Nilai';
  static const String maxScore = 'Nilai Maksimal';
  static const String averageScore = 'Rata-rata Nilai';
  static const String submitGrade = 'Simpan Nilai';

  // Analytics
  static const String scoreDistribution = 'Distribusi Nilai';
  static const String participantsCount = 'Jumlah Peserta';
  static const String completionRate = 'Tingkat Penyelesaian';
  static const String topPerformers = 'Nilai Tertinggi';

  // Autosave
  static const String saving = 'Menyimpan...';
  static const String saved = 'Tersimpan';
  static const String saveFailed = 'Gagal menyimpan';
  static const String retry = 'Coba Lagi';

  // General
  static const String save = 'Simpan';
  static const String cancel = 'Batal';
  static const String confirm = 'Konfirmasi';
  static const String delete = 'Hapus';
  static const String edit = 'Edit';
  static const String add = 'Tambah';
  static const String next = 'Selanjutnya';
  static const String back = 'Kembali';
  static const String done = 'Selesai';
  static const String loading = 'Memuat...';
  static const String error = 'Terjadi kesalahan';
  static const String noData = 'Belum ada data';
  static const String noQuizzes = 'Belum ada kuis';
  static const String noClasses = 'Belum ada kelas';
  static const String noResults = 'Belum ada hasil';
  static const String tryAgain = 'Coba lagi';
  static const String noInternet = 'Tidak ada koneksi internet';

  // Errors
  static const String errorRequired = 'Wajib diisi';
  static const String errorInvalidEmail = 'Email tidak valid';
  static const String errorPasswordTooShort =
      'Kata sandi minimal 8 karakter';
  static const String errorPasswordMismatch = 'Kata sandi tidak cocok';
  static const String errorPasswordWeak =
      'Kata sandi harus berisi huruf kecil, huruf besar, dan angka';
  static const String errorNetworkGeneral =
      'Terjadi gangguan jaringan. Silakan coba lagi.';
  static const String errorUnauthorized =
      'Anda tidak memiliki akses ke halaman ini.';
  static const String errorSessionExpired =
      'Sesi Anda telah berakhir. Silakan masuk kembali.';
  static const String errorQuizNotFound = 'Kuis tidak ditemukan.';
  static const String errorAccessCodeInvalid =
      'Kode akses tidak valid atau kuis tidak tersedia.';
  static const String errorAttemptLimitReached =
      'Anda telah mencapai batas percobaan untuk kuis ini.';
  static const String errorQuizExpired =
      'Waktu pengerjaan kuis telah habis.';
  static const String errorAlreadySubmitted =
      'Kuis ini sudah dikirim.';
}
