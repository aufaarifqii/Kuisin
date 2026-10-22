/// Konfigurasi Supabase — JANGAN taruh service_role key di sini.
/// Isi SUPABASE_URL dan SUPABASE_ANON_KEY dengan nilai dari project Supabase Anda.
/// Gunakan --dart-define atau file .env yang tidak di-commit ke repository.
class SupabaseConfig {
  SupabaseConfig._();

  /// URL project Supabase Anda.
  /// Contoh: https://xyzabcdef.supabase.co
  /// Set via: flutter run --dart-define=SUPABASE_URL=https://...
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hkdxvwxqtruzkgcajnnh.supabase.co',
  );

  /// Anon/publishable key — AMAN untuk ada di client.
  /// JANGAN gunakan service_role key di sini.
  /// Set via: flutter run --dart-define=SUPABASE_ANON_KEY=eyJ...
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhrZHh2d3hxdHJ1emtnY2Fqbm5oIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTE1MTE0MjcsImV4cCI6MjEwNzA4NzQyN30.x-CFTtgHzj93Kd85ECmA-RNqHOSRhmGqU208kMb4ulA',
  );

  /// Deep link tujuan link email "Lupa Kata Sandi". Harus terdaftar di
  /// Supabase Dashboard → Authentication → URL Configuration → Redirect URLs,
  /// dan cocok dengan intent-filter di AndroidManifest.xml.
  static const String passwordResetRedirect =
      'id.kuisin.kuisin://reset-password';

  // Table names
  static const String tableProfiles = 'profiles';
  static const String tableClasses = 'classes';
  static const String tableClassMembers = 'class_members';
  static const String tableQuizzes = 'quizzes';
  static const String tableQuizClasses = 'quiz_classes';
  static const String tableQuestions = 'questions';
  static const String tableAnswerOptions = 'answer_options';
  static const String tableQuestionAnswerKeys = 'question_answer_keys';
  static const String tableQuizAttempts = 'quiz_attempts';
  static const String tableAttemptAnswers = 'attempt_answers';

  // Edge Function names
  static const String fnStartAttempt = 'start-attempt';
  static const String fnSaveAnswer = 'save-answer';
  static const String fnSubmitAttempt = 'submit-attempt';
  static const String fnGradeEssay = 'grade-essay';
}
