"""Bantu memindahkan satu file layar ke dark mode.

    python tool/pindah_warna.py lib/presentation/auth/login_screen.dart

Mengganti warna tetap yang berubah antar mode dengan `context.warna.*`
(lihat lib/core/theme/warna_kuisin.dart) dan menambahkan import-nya.
Warna merek (oranye, putih di atas oranye, merah/hijau status) sengaja tidak
disentuh. Setelah dijalankan, perbaiki `const` yang kini tidak valid dengan
bantuan `flutter analyze`, lalu periksa tampilannya di mode terang & gelap.
"""
import os
import re
import sys

PETA = [
    # Urutan penting: nama yang lebih panjang dulu.
    (r'AppColors\.onSurfaceVariant\b', 'context.warna.teksKedua'),
    (r'AppColors\.onSurface\b', 'context.warna.teks'),
    (r'AppColors\.onBackground\b', 'context.warna.teks'),
    (r'AppColors\.surfaceVariant\b', 'context.warna.permukaanLembut'),
    (r'AppColors\.surface\b', 'context.warna.permukaan'),
    (r'AppColors\.background\b', 'context.warna.latar'),
    (r'AppColors\.primaryContainer\b', 'context.warna.aksenLembut'),
    (r'AppColors\.primaryDark\b', 'context.warna.aksenTeks'),
    (r'AppColors\.errorContainer\b', 'context.warna.galatLembut'),
    (r'AppColors\.successContainer\b', 'context.warna.suksesLembut'),
    (r'AppColors\.infoContainer\b', 'context.warna.infoLembut'),
    # Krem tepi kartu, krem latar, krem lembut, cokelat teks yang ditulis langsung.
    (r'Color\(0xFFF6E3CC\)', 'context.warna.tepi'),
    (r'Color\(0xFFFFD2AE\)', 'context.warna.tepiAksen'),
    (r'Color\(0xFFFDF8EE\)', 'context.warna.latar'),
    (r'Color\(0xFFFFF5EA\)', 'context.warna.permukaanLembut'),
    (r'Color\(0xFFFFEBDC\)', 'context.warna.aksenLembut'),
    (r'Color\(0xFF2E1E17\)', 'context.warna.teks'),
    (r'Color\(0xFF756055\)', 'context.warna.teksKedua'),
]


def pindah(path: str) -> int:
    with open(path, encoding='utf-8') as f:
        s = f.read()
    total = 0
    for pola, ganti in PETA:
        s, n = re.subn(pola, ganti, s)
        total += n
    if total and 'warna_kuisin.dart' not in s:
        depth = path.replace('\\', '/').split('lib/', 1)[1].count('/')
        imp = "import '" + '../' * depth + "core/theme/warna_kuisin.dart';\n"
        imports = list(re.finditer(r"^import '[^']+';\n", s, re.M))
        s = s[:imports[-1].end()] + imp + s[imports[-1].end():]
    s = s.replace('const context.warna', 'context.warna')
    with open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(s)
    return total


if __name__ == '__main__':
    for p in sys.argv[1:]:
        print(f'{pindah(p):4d}  {os.path.normpath(p)}')
