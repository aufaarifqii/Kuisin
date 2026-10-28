import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../../../core/utils/latex.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Potongan teks soal: teks biasa, atau rumus LaTeX di antara `$…$`.
class PotonganRumus {
  const PotonganRumus(this.isi, {required this.rumus});
  final String isi;
  final bool rumus;
}

/// Memecah teks menjadi teks biasa dan rumus. `\$` dibaca sebagai tanda
/// dolar biasa (mis. harga). `$` tanpa pasangan dibiarkan sebagai teks.
List<PotonganRumus> pecahRumus(String teks) {
  final hasil = <PotonganRumus>[];
  final biasa = StringBuffer();
  var i = 0;
  while (i < teks.length) {
    if (teks.startsWith(r'\$', i)) {
      biasa.write(r'$');
      i += 2;
      continue;
    }
    if (teks[i] == r'$') {
      final tutup = _cariTutup(teks, i + 1);
      if (tutup > i + 1) {
        if (biasa.isNotEmpty) {
          hasil.add(PotonganRumus(biasa.toString(), rumus: false));
          biasa.clear();
        }
        hasil.add(
          PotonganRumus(teks.substring(i + 1, tutup).trim(), rumus: true),
        );
        i = tutup + 1;
        continue;
      }
    }
    biasa.write(teks[i]);
    i++;
  }
  if (biasa.isNotEmpty) {
    hasil.add(PotonganRumus(biasa.toString(), rumus: false));
  }
  return hasil;
}

int _cariTutup(String teks, int mulai) {
  for (var j = mulai; j < teks.length; j++) {
    if (teks[j] == r'$' && teks[j - 1] != r'\') return j;
  }
  return -1;
}

bool adaRumus(String teks) => pecahRumus(teks).any((p) => p.rumus);

const _pembungkusPolos = {'mathrm', 'text', 'textbf', 'textit', 'operatorname'};

/// Rumus perlu digambar bila punya tata letak (pangkat, indeks, pecahan,
/// akar, limit, ...). `$128$`, `$8\,\mathrm{cm}$`, `$x = 2$` cukup ditulis
/// dengan huruf biasa, supaya tidak tampil dengan font serif yang berbeda.
bool perluDigambar(String tex) {
  final s = siapkanLatex(tex);
  if (s.contains('^') || s.contains('_')) return true;
  for (final m in RegExp(r'\\([A-Za-z]+)').allMatches(s)) {
    final nama = m[1]!;
    if (!_simbolPolos.containsKey(nama) && !_pembungkusPolos.contains(nama)) {
      return true;
    }
  }
  return false;
}

/// Versi teks polos untuk tempat yang tidak bisa menggambar rumus
/// (ekspor Excel, notifikasi, judul ringkas): `\frac{a}{b}` → `a/b`, dst.
String rumusKeTeks(String teks) {
  return pecahRumus(teks).map((p) {
    if (!p.rumus) return p.isi;
    var s = siapkanLatex(p.isi);
    void ulang(String pola, String Function(Match) ganti) {
      String lama;
      do {
        lama = s;
        s = s.replaceAllMapped(RegExp(pola), ganti);
      } while (s != lama);
    }

    // Kurung dalam dulu: perintah yang isinya sudah tanpa kurung kurawal.
    // Diulang sampai tetap, karena merapikan bagian dalam membuka luarnya.
    const isi = r'\{([^{}]*)\}';
    String sebelum;
    do {
      sebelum = s;
      ulang(
        r'\\(?:mathrm|text|textbf|textit|operatorname|mathbf|boxed)'
        '$isi',
        (m) => m[1]!,
      );
      ulang(
        r'\\[dt]?frac'
        '$isi$isi',
        (m) => '${_kurung(m[1]!)}/${_kurung(m[2]!)}',
      );
      ulang(
        r'\\sqrt\[([^\]]*)\]'
        '$isi',
        (m) => '${_atas(m[1]!)}√${_kurung(m[2]!)}',
      );
      ulang(
        r'\\sqrt'
        '$isi',
        (m) => '√${_kurung(m[1]!)}',
      );
      ulang(
        r'\\(?:vec|overrightarrow)'
        '$isi',
        (m) => '${m[1]}⃗',
      );
      ulang(
        r'\\(?:bar|overline)'
        '$isi',
        (m) => '${m[1]}̄',
      );
      ulang(
        r'\\hat'
        '$isi',
        (m) => '${m[1]}̂',
      );
      ulang(
        r'\\xrightarrow\[([^\]]*)\]'
        '$isi',
        (m) => ' →(${m[2]}) ',
      );
      ulang(
        r'\\xrightarrow'
        '$isi',
        (m) => ' →(${m[1]}) ',
      );
      ulang(
        r'\^'
        '$isi',
        (m) => _atas(m[1]!),
      );
      ulang(
        r'_'
        '$isi',
        (m) => _bawah(m[1]!),
      );
    } while (s != sebelum);
    s = s.replaceAllMapped(RegExp(r'\^([0-9A-Za-z+\-])'), (m) => _atas(m[1]!));
    s = s.replaceAllMapped(RegExp(r'_([0-9A-Za-z])'), (m) => _bawah(m[1]!));
    s = s.replaceAllMapped(
      RegExp(r'\\([A-Za-z]+)'),
      (m) => _simbolPolos[m[1]] ?? m[1]!,
    );
    s = s
        .replaceAll(RegExp(r'\\[,;: ]'), ' ')
        .replaceAll(r'\!', '')
        .replaceAllMapped(RegExp(r'\\([%#&{}$])'), (m) => m[1]!)
        .replaceAll(RegExp(r'[{}]'), '');
    return s.replaceAll(RegExp(r' {2,}'), ' ');
  }).join();
}

String _kurung(String s) =>
    RegExp(r'^[\w.,²³⁰¹⁴-⁹!πθ]+$').hasMatch(s) ? s : '($s)';

String _petakan(
  String s,
  String dari,
  String ke,
  String Function(String) cadangan,
) {
  final hasil = StringBuffer();
  for (final c in s.split('')) {
    final i = dari.indexOf(c);
    if (i < 0) return cadangan(s);
    hasil.write(ke[i]);
  }
  return hasil.toString();
}

String _atas(String s) =>
    _petakan(s, '0123456789+-=()ni', '⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾ⁿⁱ', (s) => '^($s)');
String _bawah(String s) =>
    _petakan(s, '0123456789+-=()', '₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎', (s) => '_$s');

const _simbolPolos = {
  'times': '×',
  'cdot': '·',
  'div': ':',
  'pm': '±',
  'mp': '∓',
  'leq': '≤',
  'le': '≤',
  'geq': '≥',
  'ge': '≥',
  'neq': '≠',
  'ne': '≠',
  'approx': '≈',
  'equiv': '≡',
  'cong': '≅',
  'sim': '∼',
  'propto': '∝',
  'infty': '∞',
  'to': '→',
  'rightarrow': '→',
  'leftarrow': '←',
  'Rightarrow': '⇒',
  'Leftrightarrow': '⇔',
  'iff': '⇔',
  'leftrightarrow': '↔',
  'rightleftharpoons': '⇌',
  'longrightarrow': '→',
  'uparrow': '↑',
  'downarrow': '↓',
  'therefore': '∴',
  'because': '∵',
  'in': '∈',
  'notin': '∉',
  'subset': '⊂',
  'subseteq': '⊆',
  'cup': '∪',
  'cap': '∩',
  'emptyset': '∅',
  'varnothing': '∅',
  'forall': '∀',
  'exists': '∃',
  'perp': '⊥',
  'parallel': '∥',
  'angle': '∠',
  'triangle': '△',
  'degree': '°',
  'circ': '°',
  'prime': '′',
  'sum': 'Σ',
  'prod': 'Π',
  'int': '∫',
  'oint': '∮',
  'partial': '∂',
  'nabla': '∇',
  'cdots': '⋯',
  'ldots': '…',
  'dots': '…',
  'alpha': 'α',
  'beta': 'β',
  'gamma': 'γ',
  'delta': 'δ',
  'epsilon': 'ε',
  'varepsilon': 'ε',
  'theta': 'θ',
  'lambda': 'λ',
  'mu': 'μ',
  'pi': 'π',
  'rho': 'ρ',
  'sigma': 'σ',
  'tau': 'τ',
  'phi': 'φ',
  'varphi': 'φ',
  'omega': 'ω',
  'eta': 'η',
  'psi': 'ψ',
  'chi': 'χ',
  'hbar': 'ħ',
  'Gamma': 'Γ',
  'Delta': 'Δ',
  'Theta': 'Θ',
  'Lambda': 'Λ',
  'Sigma': 'Σ',
  'Pi': 'Π',
  'Phi': 'Φ',
  'Psi': 'Ψ',
  'Omega': 'Ω',
  'left': '',
  'right': '',
  'displaystyle': '',
  'limits': '',
  'quad': ' ',
  'qquad': ' ',
  'checkmark': '✓',
  'square': '□',
};

/// Pratinjau di bawah kolom isian: muncul hanya bila isinya memuat rumus,
/// supaya guru melihat hasil `$\frac{2}{3}$` tanpa harus menyimpan dulu.
class PratinjauRumus extends StatelessWidget {
  const PratinjauRumus(this.controller, {super.key, this.fontSize = 14});

  final TextEditingController controller;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, v, _) {
        if (!adaRumus(v.text)) return const SizedBox.shrink();
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          decoration: BoxDecoration(
            color: context.warna.permukaanLembut,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pratinjau',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.warna.teksKedua,
                ),
              ),
              const SizedBox(height: 4),
              TeksRumus(
                v.text,
                style: TextStyle(fontSize: fontSize, height: 1.5),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Teks soal/opsi/pembahasan yang bisa memuat rumus `$…$`. Teks tanpa
/// rumus tampil persis seperti [Text] biasa.
class TeksRumus extends StatelessWidget {
  const TeksRumus(
    this.teks, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String teks;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final potongan = pecahRumus(teks);
    if (!potongan.any((p) => p.rumus)) {
      return Text(
        teks,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    // Daftar ringkas (maxLines) tidak cukup tinggi untuk pecahan bertumpuk;
    // rumus sederhana cukup huruf biasa.
    if (maxLines != null ||
        !potongan.any((p) => p.rumus && perluDigambar(p.isi))) {
      return Text(
        rumusKeTeks(teks),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final gaya = DefaultTextStyle.of(context).style.merge(style);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final p in potongan)
            if (!p.rumus)
              TextSpan(text: p.isi)
            else if (!perluDigambar(p.isi))
              TextSpan(text: rumusKeTeks('\$${p.isi}\$'))
            else
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Math.tex(
                      siapkanLatex(p.isi),
                      textStyle: gaya.copyWith(
                        fontSize: (gaya.fontSize ?? 14) * 1.05,
                      ),
                      // LaTeX dari AI kadang salah tulis: tampilkan apa adanya.
                      onErrorFallback: (_) =>
                          Text(rumusKeTeks('\$${p.isi}\$'), style: gaya),
                    ),
                  ),
                ),
              ),
        ],
      ),
      textAlign: textAlign,
    );
  }
}
