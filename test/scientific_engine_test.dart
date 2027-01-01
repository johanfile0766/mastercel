import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/scientific_engine.dart';

void main() {
  group('ScientificEngine (Casio 991 & Modern Dark)', () {
    test('evaluates trig & inverse trig in DEG, RAD, and GRAD', () {
      expect(
        ScientificEngine.evaluate('sin(30) + cos(60)', unit: AngleUnit.deg),
        closeTo(1.0, 1e-9),
      );
      expect(
        ScientificEngine.evaluate('sin⁻¹(0.5)', unit: AngleUnit.deg),
        closeTo(30.0, 1e-6),
      );
      expect(
        ScientificEngine.evaluate('sin(100)', unit: AngleUnit.grad),
        closeTo(1.0, 1e-9),
      );
      // Nested same-name trig in DEG: sin(sin(30)) = sin(0.5 deg)
      expect(
        ScientificEngine.evaluate('sin(sin(30))', unit: AngleUnit.deg),
        closeTo(0.008726535, 1e-6),
      );
      // Reciprocal trig & inverses
      expect(
        ScientificEngine.evaluate('sec(60)', unit: AngleUnit.deg),
        closeTo(2.0, 1e-9),
      );
      expect(
        ScientificEngine.evaluate('cosec(30)', unit: AngleUnit.deg),
        closeTo(2.0, 1e-9),
      );
      expect(
        ScientificEngine.evaluate('cot(45)', unit: AngleUnit.deg),
        closeTo(1.0, 1e-9),
      );
      expect(
        ScientificEngine.evaluate('sec⁻¹(2)', unit: AngleUnit.deg),
        closeTo(60.0, 1e-6),
      );
      expect(
        ScientificEngine.evaluate('cosec⁻¹(2)', unit: AngleUnit.deg),
        closeTo(30.0, 1e-6),
      );
      expect(
        ScientificEngine.evaluate('cot⁻¹(1)', unit: AngleUnit.deg),
        closeTo(45.0, 1e-6),
      );
      // Casio ALPHA variables A..F, X, Y
      expect(
        ScientificEngine.evaluate(
          '2A + B - C',
          variables: const {'A': 5, 'B': 3, 'C': 4},
        ),
        closeTo(9.0, 1e-9),
      );
    });

    test('evaluates log10/lg, ln, hyperbolic, cbrt, mod, %, nPr/nCr, and implicit mult', () {
      expect(ScientificEngine.evaluate('lg(100)'), closeTo(2.0, 1e-9));
      expect(ScientificEngine.evaluate('lg(lg(10000))'), closeTo(0.60205999, 1e-5));
      expect(ScientificEngine.evaluate('log(1000)'), closeTo(3.0, 1e-9));
      expect(ScientificEngine.evaluate('ln(e)'), closeTo(1.0, 1e-9));
      expect(ScientificEngine.evaluate('2e'), closeTo(5.436563656, 1e-6));
      expect(ScientificEngine.evaluate('³√(27)'), closeTo(3.0, 1e-9));
      expect(ScientificEngine.evaluate('³√(-27)'), closeTo(-3.0, 1e-9));
      expect(ScientificEngine.evaluate('10 mod 3'), closeTo(1.0, 1e-9));
      expect(ScientificEngine.evaluate('5P2'), closeTo(20.0, 1e-9));
      expect(ScientificEngine.evaluate('5C2'), closeTo(10.0, 1e-9));
      expect(ScientificEngine.evaluate('50% × 200'), closeTo(100.0, 1e-9));
      expect(ScientificEngine.evaluate('2(3+4)'), closeTo(14.0, 1e-9));
      expect(ScientificEngine.evaluate('(3)2'), closeTo(6.0, 1e-9));
      expect(ScientificEngine.evaluate('sinh(0) + cosh(0)'), closeTo(1.0, 1e-9));
      expect(ScientificEngine.evaluate('tanh(1000)'), closeTo(1.0, 1e-9));
      expect(
        ScientificEngine.evaluate('Ans + 5', ans: 10),
        closeTo(15.0, 1e-9),
      );
    });

    test('formats scientific results and reduced fractions accurately', () {
      expect(ScientificEngine.formatResult(1e10), '1e+10');
      expect(ScientificEngine.formatResult(1e-15), '1e-15');
      expect(ScientificEngine.toFractionString(0.75), '3/4');
      expect(ScientificEngine.toFractionString(1 / 3), '1/3');
      expect(ScientificEngine.toFractionString(-1.25), '-5/4');
      expect(ScientificEngine.toMixedFractionString(2.5), '2 1/2');
      expect(ScientificEngine.toMixedFractionString(-7 / 3), '-2 1/3');
      expect(ScientificEngine.toFractionString(4.0), isNull);
      expect(ScientificEngine.toFractionString(5e-10), isNull);
    });

    test('computes symbolic derivative d/dx including implicit 2x^2', () {
      final deriv = ScientificEngine.differentiate('2x^2 + 3x');
      expect(deriv, isNotEmpty);
    });
  });
}
