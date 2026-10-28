/// Menerjemahkan LaTeX yang tidak dikenal flutter_math_fork ke LaTeX yang
/// dikenalnya, supaya rumus kimia (mhchem: `\ce`, `\pu`) dan satuan
/// (siunitx: `\SI`, `\si`, `\ohm`, ...) tetap tergambar rapi.
String siapkanLatex(String tex) {
  var s = tex;
  s = _gantiPerintah(s, 'ce', (isi) => _kimia(isi));
  s = _gantiPerintah(s, 'pu', (isi) => _pu(isi));
  s = _gantiPerintahDua(s, 'SI', (angka, satuan) => '$angka\\,${_si(satuan)}');
  s = _gantiPerintah(s, 'si', _si);
  s = s.replaceAllMapped(
    RegExp(r'\\(degreeCelsius|celsius|ohm|micro|angstrom|AA)(?![A-Za-z])'),
    (m) => _satuanTunggal[m[1]]!,
  );
  return s;
}

const _satuanTunggal = {
  'degreeCelsius': r'{}^{\circ}\mathrm{C}',
  'celsius': r'{}^{\circ}\mathrm{C}',
  'ohm': r'\Omega',
  'micro': r'\mu',
  'angstrom': r'\text{Å}',
  'AA': r'\text{Å}',
};

// ── Pencari \perintah{...} dengan kurung berpasangan ───────────────────

/// Indeks kurung tutup yang memasangkan `{` di [buka], atau -1.
int _tutup(String s, int buka) {
  var dalam = 0;
  for (var i = buka; i < s.length; i++) {
    if (s[i] == '\\') {
      i++;
      continue;
    }
    if (s[i] == '{') dalam++;
    if (s[i] == '}' && --dalam == 0) return i;
  }
  return -1;
}

String _gantiPerintah(String s, String nama, String Function(String) ubah) {
  final pola = RegExp('\\\\$nama\\s*\\{');
  while (true) {
    final m = pola.firstMatch(s);
    if (m == null) return s;
    final t = _tutup(s, m.end - 1);
    if (t < 0) return s;
    s =
        s.substring(0, m.start) +
        ubah(s.substring(m.end, t)) +
        s.substring(t + 1);
  }
}

String _gantiPerintahDua(
  String s,
  String nama,
  String Function(String, String) ubah,
) {
  final pola = RegExp('\\\\$nama\\s*\\{');
  while (true) {
    final m = pola.firstMatch(s);
    if (m == null) return s;
    final t1 = _tutup(s, m.end - 1);
    if (t1 < 0 || t1 + 1 >= s.length || s[t1 + 1] != '{') return s;
    final t2 = _tutup(s, t1 + 1);
    if (t2 < 0) return s;
    s =
        s.substring(0, m.start) +
        ubah(s.substring(m.end, t1), s.substring(t1 + 2, t2)) +
        s.substring(t2 + 1);
  }
}

// ── Satuan (siunitx) ───────────────────────────────────────────────────

const _awalan = {
  'kilo': 'k',
  'mega': 'M',
  'giga': 'G',
  'milli': 'm',
  'micro': r'\mu ',
  'nano': 'n',
  'centi': 'c',
  'deci': 'd',
  'pico': 'p',
};

const _satuan = {
  'metre': 'm',
  'meter': 'm',
  'gram': 'g',
  'second': 's',
  'ampere': 'A',
  'kelvin': 'K',
  'mole': 'mol',
  'newton': 'N',
  'joule': 'J',
  'watt': 'W',
  'pascal': 'Pa',
  'volt': 'V',
  'ohm': r'\Omega ',
  'coulomb': 'C',
  'hertz': 'Hz',
  'litre': 'L',
  'liter': 'L',
  'tesla': 'T',
  'farad': 'F',
  'henry': 'H',
  'electronvolt': 'eV',
  'hour': 'h',
  'minute': 'min',
  'candela': 'cd',
  'percent': r'\%',
  'degree': r'^{\circ}',
  'degreeCelsius': r'^{\circ}C',
  'celsius': r'^{\circ}C',
  'angstrom': r'\text{Å}',
  'calorie': 'cal',
  'atmosphere': 'atm',
};

/// `\kilo\gram\per\second\squared` → `\mathrm{kg/s^{2}}`; `m/s^2` tetap.
String _si(String isi) {
  var s = isi.trim();
  if (!s.contains('\\')) {
    return '\\mathrm{${s.replaceAll('.', r'\cdot ').replaceAll('~', r'\,')}}';
  }
  final hasil = StringBuffer();
  // Satuan kedua dst. diberi titik kali, kecuali tepat setelah awalan
  // (kilo+gram = kg) atau setelah \per (m/s).
  var perluTitik = false;
  for (final m in RegExp(r'\\([A-Za-z]+)|([^\\]+)').allMatches(s)) {
    final kata = m[1];
    if (kata == null) {
      hasil.write(m[2]!.trim());
      continue;
    }
    if (kata == 'per') {
      perluTitik = false;
      hasil.write('/');
    } else if (kata == 'squared') {
      hasil.write('^{2}');
    } else if (kata == 'cubed') {
      hasil.write('^{3}');
    } else if (_awalan.containsKey(kata)) {
      if (perluTitik) hasil.write(r'\cdot ');
      perluTitik = false;
      hasil.write(_awalan[kata]);
    } else if (_satuan.containsKey(kata)) {
      if (perluTitik) hasil.write(r'\cdot ');
      perluTitik = true;
      hasil.write(_satuan[kata]);
    } else {
      hasil.write('\\$kata ');
    }
  }
  return '\\mathrm{$hasil}';
}

/// `\pu{1 mol L-1}` → `1\,\mathrm{mol}\,\mathrm{L^{-1}}`.
String _pu(String isi) {
  return isi
      .trim()
      .split(RegExp(r'\s+'))
      .map((t) {
        if (RegExp(r'^[-+]?[\d.,]+([eE][-+]?\d+)?$').hasMatch(t)) {
          return t.replaceAllMapped(
            RegExp(r'[eE]([-+]?\d+)$'),
            (m) => '\\times 10^{${m[1]}}',
          );
        }
        final p = RegExp(r'^(.*?[A-Za-zÅΩμ])(-?\d+)$').firstMatch(t);
        return p == null ? '\\mathrm{$t}' : '\\mathrm{${p[1]}^{${p[2]}}}';
      })
      .join(r'\,');
}

// ── Kimia (mhchem) ─────────────────────────────────────────────────────

final _panah = RegExp(
  r'(<=>|<-->|<->|->|<-)(?:\[([^\]]*)\])?(?:\[([^\]]*)\])?',
);

const _simbolPanah = {
  '<=>': r'\rightleftharpoons',
  '<-->': r'\leftrightarrow',
  '<->': r'\leftrightarrow',
  '->': r'\rightarrow',
  '<-': r'\leftarrow',
};

String _label(String? l) {
  if (l == null || l.trim().isEmpty) return '';
  final t = l.trim();
  return t.contains('\\') || t.contains('^') || t.contains('_')
      ? t
      : '\\text{$t}';
}

/// Subset mhchem yang dipakai di soal sekolah: rumus molekul, koefisien,
/// muatan ion, wujud zat, hidrat, panah reaksi (dengan label), ↑ dan ↓.
String _kimia(String isi) {
  // Panah dipisah dulu karena labelnya bisa berisi spasi.
  final s = isi.replaceAllMapped(_panah, (m) {
    final atas = _label(m[2]);
    final bawah = _label(m[3]);
    final simbol = _simbolPanah[m[1]]!;
    if (atas.isEmpty && bawah.isEmpty) return ' \u0000$simbol ';
    if (m[1] == '->') {
      return ' \u0000\\xrightarrow[$bawah]{$atas} ';
    }
    if (m[1] == '<-') return ' \u0000\\xleftarrow[$bawah]{$atas} ';
    return ' \u0000\\overset{$atas}{\\underset{$bawah}{$simbol}} ';
  });

  return s
      .trim()
      .split(RegExp(r'\s+'))
      .map((t) {
        if (t.startsWith('\u0000')) return t.substring(1);
        if (t == '+') return '+';
        if (t == '=') return '=';
        if (t == '^') return r'\uparrow';
        if (t == 'v') return r'\downarrow';
        if (t.startsWith('\\') || t.startsWith('{')) return t;
        return _zat(t);
      })
      .join(' ');
}

/// `2H2SO4`, `SO4^2-`, `Cu^{2+}`, `OH-`, `NaCl(aq)`, `CuSO4.5H2O`.
String _zat(String t) {
  final koef = RegExp(r'^(\d+(?:/\d+)?)(?=[A-Z(\[])').firstMatch(t);
  final depan = koef?[1] ?? '';
  var f = t.substring(depan.length);

  // Hidrat: CuSO4.5H2O / CuSO4*5H2O
  final titik = RegExp(r'[.*·](\d*)(?=[A-Z(])').firstMatch(f);
  if (titik != null) {
    final kiri = _zat(f.substring(0, titik.start));
    final kanan = _zat(f.substring(titik.start + 1));
    return '$depan$kiri\\cdot $kanan';
  }

  var wujud = '';
  final w = RegExp(r'\((aq|s|l|g)\)$').firstMatch(f);
  if (w != null) {
    wujud = '\\,(\\mathrm{${w[1]}})';
    f = f.substring(0, w.start);
  }

  var muatan = '';
  final mBerkurung = RegExp(r'\^\{([^}]*)\}$').firstMatch(f);
  final mPangkat = RegExp(r'\^(\d*[+-])$').firstMatch(f);
  final mAkhir = RegExp(r'(?<=[A-Za-z)\]])([+-])$').firstMatch(f);
  final m = mBerkurung ?? mPangkat ?? mAkhir;
  if (m != null) {
    muatan = '^{${m[1]}}';
    f = f.substring(0, m.start);
  }

  final inti = f.replaceAllMapped(
    RegExp(r'(?<=[A-Za-z)\]])(\d+)'),
    (x) => '_{${x[1]}}',
  );
  return '$depan\\mathrm{$inti$muatan}$wujud';
}
