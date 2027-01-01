import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/basic_calc_engine.dart';

void main() {
  group('BasicCalcEngine', () {
    test('evaluates implicit multiplication such as 4(9)-3 and (2)(3)', () {
      expect(evaluateBasicExpression('4(9)-3'), closeTo(33.0, 1e-9));
      expect(evaluateBasicExpression('(2)(3)'), closeTo(6.0, 1e-9));
      expect(evaluateBasicExpression('(9)4'), closeTo(36.0, 1e-9));
      expect(evaluateBasicExpression('200 × 15%'), closeTo(30.0, 1e-9));
    });

    test('guards division by zero and empty input', () {
      expect(() => evaluateBasicExpression('5/0'), throwsArgumentError);
      expect(() => evaluateBasicExpression(''), throwsArgumentError);
    });
  });
}
