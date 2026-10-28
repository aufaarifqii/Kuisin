import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kuisin/core/utils/latex.dart';
import 'package:kuisin/presentation/shared/widgets/teks_rumus.dart';

// Rumus lintas mapel (MTK, fisika, kimia, ekonomi) yang mungkin ditulis AI
// atau guru. Semuanya harus tergambar tanpa galat setelah siapkanLatex.
const rumus = <String>[
  // MTK
  r'\frac{a}{b}',
  r'\dfrac{a}{b}',
  r'\tfrac{1}{2}',
  r'\sqrt[3]{x}',
  r'x^{2}',
  r'a_{n}',
  r'\sum_{i=1}^{n} i',
  r'\prod_{i=1}^{n} i',
  r'\int_{0}^{1} x\,dx',
  r'\iint f\,dA',
  r'\oint',
  r'\lim_{x \to \infty} f(x)',
  r'\log_{2} 8',
  r'\ln x',
  r'\sin^{2}\theta + \cos^{2}\theta = 1',
  r'\binom{n}{k}',
  r'{}_{n}C_{k}',
  r'\begin{pmatrix} 1 & 2 \\ 3 & 4 \end{pmatrix}',
  r'\begin{vmatrix} a & b \\ c & d \end{vmatrix}',
  r'\begin{bmatrix} 1 \\ 2 \end{bmatrix}',
  r'\begin{cases} x+y=1 \\ x-y=3 \end{cases}',
  r'\left| x \right|',
  r'\lfloor x \rfloor',
  r'\overline{AB}',
  r'\overrightarrow{AB}',
  r'\vec{v}',
  r'\hat{i}',
  r'\angle ABC',
  r'\triangle ABC',
  r'\perp',
  r'\parallel',
  r'\cong',
  r'\sim',
  r'\in',
  r'\notin',
  r'\subset',
  r'\subseteq',
  r'\cup',
  r'\cap',
  r'\emptyset',
  r'\varnothing',
  r'\mathbb{R}',
  r'\forall',
  r'\exists',
  r'\Rightarrow',
  r'\Leftrightarrow',
  r'\iff',
  r'\therefore',
  r'\because',
  r'\pm',
  r'\mp',
  r'\leq',
  r'\geq',
  r'\neq',
  r'\approx',
  r'\equiv',
  r'\propto',
  r'\infty',
  r'\%',
  r'90^\circ',
  r'90^{\circ}',
  r'\degree',
  r'f^{-1}(x)',
  r"f'(x)",
  r'\frac{dy}{dx}',
  r'\frac{\partial f}{\partial x}',
  r'\nabla',
  r'\bar{x}',
  r'\tilde{x}',
  r'\sigma^{2}',
  r'\mu',
  r'P(A \mid B)',
  r'3{,}14',
  r'\cdots',
  r'\ldots',
  r'\overset{\frown}{AB}',
  r'\stackrel{?}{=}',
  r'\boxed{x=2}',
  r'\text{luas}',
  r'\mathrm{cm}^{2}',
  r'\operatorname{arcsin} x',
  r'\not\equiv',
  r'\pmod{5}',
  r'a \bmod b',
  r'\overbrace{x+y}^{n}',
  r'\underbrace{x+y}_{n}',
  r'\displaystyle\sum_{k=1}^{n} k',
  r'\dots',
  r'\cdot',
  r'\div',
  r'\times',
  // Fisika
  r'\vec{F} = m\vec{a}',
  r'E_k = \frac{1}{2}mv^{2}',
  r'\Delta t',
  r'\lambda',
  r'\Omega',
  r'\omega',
  r'\rho',
  r'\eta',
  r'\epsilon_0',
  r'\varepsilon',
  r'\hbar',
  r'\mu_0',
  r'\tau',
  r'\phi',
  r'\varphi',
  r'\psi',
  r'\Phi',
  r'v_{A}^{\prime}',
  r'10^{-19}\,\text{C}',
  r'\SI{9.8}{m/s^2}',
  r'\si{\ohm}',
  r'\,\mathrm{m/s^{2}}',
  r'\Omega\ \text{(ohm)}',
  r'\text{Â°C}',
  r'^{\circ}\text{C}',
  r'\celsius',
  r'\ohm',
  r'\micro',
  r'\AA',
  r'\angstrom',
  r'\overrightarrow{F}_{\text{net}}',
  r'F \propto \frac{1}{r^2}',
  r'\langle x \rangle', r'\left( \frac{a}{b} \right)', r'\xrightarrow{\Delta}',
  // Kimia
  r'\ce{H2O}',
  r'\ce{H2SO4 -> 2H+ + SO4^2-}',
  r'\ce{N2 + 3H2 <=> 2NH3}',
  r'\ce{CaCO3 ->[\Delta] CaO + CO2 ^}',
  r'\pu{1 mol L-1}',
  r'\mathrm{H_2O}',
  r'\mathrm{SO_4^{2-}}',
  r'\rightleftharpoons',
  r'\longrightarrow',
  r'\xrightarrow{\text{katalis}}',
  r'\uparrow',
  r'\downarrow',
  r'\Delta H = -286\ \text{kJ/mol}',
  r'\mathrm{pH} = -\log[\mathrm{H^+}]',
  r'K_c = \frac{[C]^c[D]^d}{[A]^a[B]^b}',
  r'^{14}_{6}\mathrm{C}',
  r'{}^{235}_{92}\mathrm{U}',
  r'\mathrm{e^-}',
  r'\leftrightarrow',
  r'\rightarrow',
  // Ekonomi / statistik / lain
  r'\text{Rp}\,10.000',
  r'\overline{X}',
  r'\hat{p}',
  r'\chi^{2}',
  r'Q_{1}',
  r'\sqrt{\frac{\sum (x_i-\bar{x})^2}{n-1}}',
  r'\textbf{tebal}',
  r'\textit{miring}',
  r'\color{red}{x}',
  r'\cancel{x}',
  r'\checkmark',
  r'\square',
];

void main() {
  testWidgets('semua rumus mapel tergambar', (t) async {
    final gagal = <String>[];
    for (final r in rumus) {
      Object? galat;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Math.tex(
              siapkanLatex(r),
              onErrorFallback: (e) {
                galat = e;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      final ex = t.takeException();
      if (galat != null || ex != null) gagal.add('$r -> ${galat ?? ex}');
    }
    expect(gagal, isEmpty, reason: gagal.join('\n'));
  });

  test('kimia dan satuan diterjemahkan ke LaTeX biasa', () {
    expect(siapkanLatex(r'\ce{H2SO4}'), r'\mathrm{H_{2}SO_{4}}');
    expect(siapkanLatex(r'\ce{SO4^2-}'), r'\mathrm{SO_{4}^{2-}}');
    expect(
      siapkanLatex(r'\si{\metre\per\second\squared}'),
      r'\mathrm{m/s^{2}}',
    );
    expect(siapkanLatex(r'\si{\kilo\gram\metre}'), r'\mathrm{kg\cdot m}');
    expect(siapkanLatex(r'\si{\metre\second}'), r'\mathrm{m\cdot s}');
  });

  test('versi teks polos terbaca manusia', () {
    String t(String r) => rumusKeTeks('\$$r\$');
    expect(t(r'\ce{2H2 + O2 -> 2H2O}'), '2H₂ + O₂ → 2H₂O');
    expect(t(r'\ce{N2 + 3H2 <=> 2NH3}'), 'N₂ + 3H₂ ⇌ 2NH₃');
    expect(t(r'\ce{SO4^2-}'), 'SO₄²⁻');
    expect(t(r'\frac{1}{2}mv^{2}'), '1/2mv²');
    expect(t(r'\leftarrow \le'), '← ≤');
    expect(t(r'\SI{9,8}{m/s^2}'), '9,8 m/s²');
  });
}
