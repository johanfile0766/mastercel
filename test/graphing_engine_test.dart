import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/graphing_engine.dart';

void main() {
  group('GraphingEngine (CompiledFunction)', () {
    test('compiles and evaluates quadratic and finds X-intercepts', () {
      final fn = CompiledFunction.compile('x^2 - 4');
      expect(fn.evaluate(0), closeTo(-4.0, 1e-9));
      expect(fn.evaluate(2), closeTo(0.0, 1e-9));

      final roots = fn.findXIntercepts(-5, 5);
      expect(roots.length, 2);
      expect(roots[0], closeTo(-2.0, 1e-2));
      expect(roots[1], closeTo(2.0, 1e-2));
    });

    test('handles asymptote gracefully without crashing', () {
      final fn = CompiledFunction.compile('1/x');
      expect(fn.evaluate(0), isNull);
      expect(fn.evaluate(2), closeTo(0.5, 1e-9));
    });

    test('throws ArgumentError on empty or invalid expression', () {
      expect(() => CompiledFunction.compile(''), throwsArgumentError);
      expect(() => CompiledFunction.compile('sin('), throwsArgumentError);
    });

    test('compiles and evaluates implicit hyperbola 5y^2 - 3x^2 = 4', () {
      final hyperbola = CompiledFunction.compile('5y^2 - 3x^2 = 4');
      expect(hyperbola.isImplicit, isTrue);
      // At x = 0, y = sqrt(4/5): 5*(4/5) - 0 - 4 = 0
      expect(hyperbola.evaluateXY(0, 0), closeTo(-4.0, 1e-9));
      expect(hyperbola.evaluateXY(1, 2), closeTo(5 * 4 - 3 * 1 - 4, 1e-9));

      // Explicit y = x^2 - 4 stays explicit
      final explicit = CompiledFunction.compile('y = x^2 - 4');
      expect(explicit.isImplicit, isFalse);
      expect(explicit.evaluate(2), closeTo(0.0, 1e-9));

      // Implicit with y on RHS and 2xy
      final rhsY = CompiledFunction.compile('y = 2y + x');
      expect(rhsY.isImplicit, isTrue);
      final prodXY = CompiledFunction.compile('2xy = 1');
      expect(prodXY.isImplicit, isTrue);
      expect(prodXY.evaluateXY(1, 0.5), closeTo(0.0, 1e-9));
    });
  });
}
