import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/equation_solver_engine.dart';

void main() {
  group('EquationSolverEngine', () {
    test('solves quadratic with two real roots and vertex', () {
      // x^2 - 5x + 6 = 0 -> roots 3, 2; vertex (2.5, -0.25)
      final res = solveQuadratic(1, -5, 6);
      expect(res.discriminant, closeTo(1.0, 1e-9));
      expect(res.vertexX, closeTo(2.5, 1e-9));
      expect(res.vertexY, closeTo(-0.25, 1e-9));
      expect(res.roots.first.real, closeTo(3.0, 1e-9));
      expect(res.roots.last.real, closeTo(2.0, 1e-9));
    });

    test('solves quadratic with complex roots', () {
      // x^2 + 1 = 0 -> ±i
      final res = solveQuadratic(1, 0, 1);
      expect(res.discriminant, closeTo(-4.0, 1e-9));
      expect(res.roots.first.isReal, isFalse);
      expect(res.roots.first.format(), '0.000 + 1.000i');
      expect(res.roots.last.format(), '0.000 - 1.000i');
    });

    test('solves cubic with three real roots', () {
      // (x - 1)(x - 2)(x - 3) = x^3 - 6x^2 + 11x - 6
      final res = solveCubic(1, -6, 11, -6);
      final reals = res.roots.map((r) => r.real).toList()..sort();
      expect(reals[0], closeTo(1.0, 1e-6));
      expect(reals[1], closeTo(2.0, 1e-6));
      expect(reals[2], closeTo(3.0, 1e-6));
    });

    test('solves 2x2 and 3x3 linear systems and guards singular matrix', () {
      final sol2 = solveLinearSystem(
        [
          [2, 1],
          [1, -1],
        ],
        [5, 1],
      );
      expect(sol2.values[0], closeTo(2.0, 1e-9));
      expect(sol2.values[1], closeTo(1.0, 1e-9));

      expect(
        () => solveLinearSystem(
          [
            [1, 2],
            [2, 4],
          ],
          [3, 6],
        ),
        throwsArgumentError,
      );
    });

    test('calculates stats and linear regression', () {
      final s = calculateStats([2, 4, 6, 8], xs: [1, 2, 3, 4]);
      expect(s.count, 4);
      expect(s.mean, closeTo(5.0, 1e-9));
      expect(s.median, closeTo(5.0, 1e-9));
      expect(s.slope, closeTo(2.0, 1e-9));
      expect(s.intercept, closeTo(0.0, 1e-9));
      expect(s.rSquared, closeTo(1.0, 1e-9));
      expect(s.populationStandardDeviation, greaterThan(0));
    });

    test('solves quartic, Brent numerical root, and Simpson definite integral', () {
      // (x^2 - 1)(x^2 - 4) = x^4 - 5x^2 + 4 -> roots -2, -1, 1, 2
      final q = solveQuartic(1, 0, -5, 0, 4);
      final reals = q.roots.map((r) => r.real).toList()..sort();
      expect(reals[0], closeTo(-2.0, 1e-5));
      expect(reals[1], closeTo(-1.0, 1e-5));
      expect(reals[2], closeTo(1.0, 1e-5));
      expect(reals[3], closeTo(2.0, 1e-5));

      // Root of x^3 - x - 2 on [1, 2] is ~1.5213797
      final root = findNumericalRootBrent(
        expression: 'x^3 - x - 2',
        lowerBound: 1,
        upperBound: 2,
      );
      expect(root, closeTo(1.5213797, 1e-5));

      // Integral of x^2 from 0 to 3 = 9.0
      final area = integrateSimpson(
        expression: 'x^2',
        lowerBound: 0,
        upperBound: 3,
      );
      expect(area, closeTo(9.0, 1e-6));
    });
  });
}
