import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/matrix_engine.dart';

void main() {
  group('MatrixEngine', () {
    test('computes determinant, trace, and inverse for non-singular 2x2', () {
      final a = MatrixEngine.fromList([
        [4, 7],
        [2, 6],
      ]);
      expect(MatrixEngine.determinant(a), closeTo(10.0, 1e-9));
      expect(MatrixEngine.trace(a), closeTo(10.0, 1e-9));

      final inv = MatrixEngine.inverse(a);
      expect(inv(0, 0), closeTo(0.6, 1e-9));
      expect(inv(0, 1), closeTo(-0.7, 1e-9));
      expect(inv(1, 0), closeTo(-0.2, 1e-9));
      expect(inv(1, 1), closeTo(0.4, 1e-9));
    });

    test('guards singular matrix (det == 0) on inverse and LU', () {
      final singular = MatrixEngine.fromList([
        [1, 2],
        [2, 4],
      ]);
      expect(MatrixEngine.determinant(singular), closeTo(0.0, 1e-9));
      expect(() => MatrixEngine.inverse(singular), throwsArgumentError);
      expect(() => MatrixEngine.luDecomposition(singular), throwsArgumentError);
    });

    test('rejects incompatible dimensions on add and multiply', () {
      final m2 = MatrixEngine.fromList([
        [1, 0],
        [0, 1],
      ]);
      final m3 = MatrixEngine.fromList([
        [1, 0, 0],
        [0, 1, 0],
        [0, 0, 1],
      ]);
      expect(() => MatrixEngine.add(m2, m3), throwsArgumentError);
      expect(() => MatrixEngine.multiply(m2, m3), throwsArgumentError);
    });

    test('solves Ax = b via MatrixEngine.solveLinearSystem', () {
      final a = MatrixEngine.fromList([
        [2, 1],
        [1, -1],
      ]);
      final x = MatrixEngine.solveLinearSystem(a, [5, 1]);
      expect(x[0], closeTo(2.0, 1e-9));
      expect(x[1], closeTo(1.0, 1e-9));
    });
  });
}
