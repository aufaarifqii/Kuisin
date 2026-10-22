/// Daftar ikon yang bisa dipilih guru untuk kuis, kelas, dan mapel.
///
/// Yang disimpan di database hanyalah `key` (teks pendek), sehingga
/// gambar ikonnya bisa diperbarui kapan saja tanpa mengubah data.
class KuisinIconOption {
  const KuisinIconOption(this.key, this.label);
  final String key; // sama dengan nama ikon di AppIcon.named
  final String label;
}

class KuisinIcons {
  KuisinIcons._();

  static const options = <KuisinIconOption>[
    KuisinIconOption('book', 'Buku'),
    KuisinIconOption('calc', 'Matematika'),
    KuisinIconOption('flask', 'Kimia'),
    KuisinIconOption('atom', 'Fisika'),
    KuisinIconOption('leaf', 'Biologi'),
    KuisinIconOption('globe', 'Geografi'),
    KuisinIconOption('map', 'Peta'),
    KuisinIconOption('landmark', 'Sejarah'),
    KuisinIconOption('chat', 'Bahasa'),
    KuisinIconOption('edit', 'Menulis'),
    KuisinIconOption('palette', 'Seni'),
    KuisinIconOption('music', 'Musik'),
    KuisinIconOption('code', 'Informatika'),
    KuisinIconOption('ball', 'Olahraga'),
    KuisinIconOption('bulb', 'Ide'),
    KuisinIconOption('users', 'Kelas'),
    KuisinIconOption('cap', 'Akademik'),
    KuisinIconOption('trophy', 'Lomba'),
    KuisinIconOption('rocket', 'Proyek'),
    KuisinIconOption('heart', 'Agama & Budi'),
    KuisinIconOption('star', 'Bintang'),
  ];

  static bool isValid(String? key) =>
      key != null && options.any((o) => o.key == key);

  /// Kunci ikon yang dipakai: pilihan guru bila valid, selain itu [fallback].
  static String resolve(String? key, String fallback) =>
      isValid(key) ? key! : fallback;

  /// Tebakan ikon dari nama mapel/kuis, dipakai bila guru belum memilih.
  static String guessFromName(String name, {String fallback = 'book'}) {
    final n = name.toLowerCase();
    bool has(List<String> w) => w.any(n.contains);
    if (has(['matematika', 'mtk', 'math', 'aljabar', 'hitung'])) return 'calc';
    if (has(['kimia'])) return 'flask';
    if (has(['fisika'])) return 'atom';
    if (has(['biologi', 'ipa', 'sains', 'tumbuh'])) return 'leaf';
    if (has(['geografi'])) return 'globe';
    if (has(['sejarah', 'pkn', 'ppkn', 'kewarganegaraan'])) return 'landmark';
    if (has(['bahasa', 'b. ', 'inggris', 'indonesia', 'arab', 'jawa'])) {
      return 'chat';
    }
    if (has(['seni', 'sbk', 'rupa'])) return 'palette';
    if (has(['musik'])) return 'music';
    if (has(['informatika', 'tik', 'komputer', 'coding'])) return 'code';
    if (has(['olahraga', 'pjok', 'penjas'])) return 'ball';
    if (has(['agama', 'pai', 'akhlak', 'budi'])) return 'heart';
    return fallback;
  }
}
