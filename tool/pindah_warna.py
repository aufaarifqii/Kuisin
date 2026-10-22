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
    # Pasangan "container": latar pastel & teks gelapnya (tidak dibungkus dua kali).
    (r'(?<!Nada\()AppColors\.(on(?:Primary|Secondary|Error|Tertiary)Container)\b',
     r'context.teksNada(AppColors.\1)'),
    (r'(?<!Nada\()AppColors\.((?:secondary|tertiary|warning)Container|status\w+Bg)\b',
     r'context.latarNada(AppColors.\1)'),
    (r'(?<!Nada\()AppColors\.(outline(?:Variant)?)\b', r'context.tepiNada(AppColors.\1)'),
    # Teks status percobaan (statusGraded, statusExpired, ...), bukan latarnya.
    (r'(?<!Nada\()AppColors\.(status(?:InProgress|Submitted|PendingGrading|Graded|Expired))\b(?!Bg)',
     r'context.teksNada(AppColors.\1)'),
    # Krem tepi kartu, krem latar, krem lembut, cokelat teks yang ditulis langsung.
    (r'Color\(0xFFF6E3CC\)', 'context.warna.tepi'),
    (r'Color\(0xFFFFD2AE\)', 'context.warna.tepiAksen'),
    (r'Color\(0xFFFDF8EE\)', 'context.warna.latar'),
    (r'Color\(0xFFFFF5EA\)', 'context.warna.permukaanLembut'),
    (r'Color\(0xFFFFEBDC\)', 'context.warna.aksenLembut'),
    (r'Color\(0xFF2E1E17\)', 'context.warna.teks'),
    (r'Color\(0xFF756055\)', 'context.warna.teksKedua'),
]


LEWATI = re.compile(r'([ \t]*// pindah_warna: lewati\n.*?// pindah_warna: selesai\n)', re.S)


def _per_bagian(s, ubah):
    """Terapkan ubah() hanya di luar blok '// pindah_warna: lewati ... selesai'."""
    bagian = LEWATI.split(s)
    return ''.join(b if LEWATI.fullmatch(b) else ubah(b) for b in bagian)


def pindah(path: str) -> int:
    with open(path, encoding='utf-8') as f:
        s = f.read()
    total = 0

    def ubah(teks):
        nonlocal total
        for pola, ganti in PETA:
            teks, n = re.subn(pola, ganti, teks)
            total += n
        return teks

    s = _per_bagian(s, ubah)
    if total and 'warna_kuisin.dart' not in s:
        depth = path.replace('\\', '/').split('lib/', 1)[1].count('/')
        imp = "import '" + '../' * depth + "core/theme/warna_kuisin.dart';\n"
        imports = list(re.finditer(r"^import '[^']+';\n", s, re.M))
        s = s[:imports[-1].end()] + imp + s[imports[-1].end():]
    s = s.replace('const context.warna', 'context.warna')
    with open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(s)
    return total


# Warna merek/aksen yang sama di kedua mode: tidak disentuh tahap nada.
TETAP = {
    'FF6B00', 'FF8A1F', 'FF5500', 'FF914D', 'FFA23F', 'E85A00', 'C24A00',
    'FFB800', 'FBBF24', 'F5B400', 'FFD54F', 'E5A100', '10B981', 'EF4444',
    'F59E0B', '3B82F6', '2563EB', '9333EA', 'FFFFFF', '000000', 'EA580C',
    'DC2626', 'F87171', 'FB923C',
}


def _kecerahan(hexrgb: str) -> float:
    r, g, b = (int(hexrgb[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return (max(r, g, b) + min(r, g, b)) / 2


def nada(path: str) -> int:
    """Tahap 2: palet pastel & teks gelap -> context.latarNada/tepiNada/teksNada.

    Di mode terang fungsi-fungsi itu mengembalikan warna asli, jadi tampilan
    terang tidak berubah.
    """
    with open(path, encoding='utf-8') as f:
        s = f.read()
    total = 0

    def ganti(m):
        nonlocal total
        argb = m.group(2).upper()
        if argb[:2] != 'FF' or argb[2:] in TETAP:
            return m.group(0)
        rgb = argb[2:]
        if rgb == 'D95200':
            total += 1
            return 'context.warna.aksenTeks'
        terang = _kecerahan(rgb)
        if terang >= 0.88:
            fungsi = 'latarNada'
        elif terang >= 0.6:
            fungsi = 'tepiNada'
        elif terang < 0.47:
            fungsi = 'teksNada'
        else:
            return m.group(0)
        total += 1
        return f'context.{fungsi}(const Color(0x{argb}))'

    # Tanpa lookbehind: "const Color(...)" juga diganti (const-nya dibuang).
    s = _per_bagian(s, lambda t: re.sub(r'(?<!Nada\()(?<!Nada\(const )(const\s+)?Color\(0x([0-9A-Fa-f]{8})\)', ganti, t))
    s = s.replace('const context.', 'context.')
    with open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(s)
    return total


if __name__ == '__main__':
    args = sys.argv[1:]
    tahap_nada = '--nada' in args
    for p in [a for a in args if a != '--nada']:
        n = nada(p) if tahap_nada else pindah(p)
        print(f'{n:4d}  {os.path.normpath(p)}')
