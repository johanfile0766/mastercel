import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/accounting_engine.dart';

void main() {
  group('AccountingEngine (Decimal precision)', () {
    test('0.1 + 0.2 equals exact 0.300 without floating-point drift', () {
      final engine = AccountingEngine(scale: 3);
      final res = engine.add(Decimal.parse('0.1'), Decimal.parse('0.2'));
      expect(engine.format(res), '0.300');
      expect(res, Decimal.parse('0.3'));
    });

    test('TAX+ and TAX- round-trip accurately at 7%', () {
      final engine = AccountingEngine(scale: 3);
      final gross = engine.taxPlus(Decimal.parse('1000'));
      expect(engine.format(gross), '1070.000');

      final net = engine.taxMinus(gross);
      expect(engine.format(net), '1000.000');
    });

    test('MU% computes selling price and rejects >= 100%', () {
      final engine = AccountingEngine(scale: 3);
      final price = engine.markUp(Decimal.parse('75'), Decimal.parse('25'));
      expect(engine.format(price), '100.000');

      expect(
        () => engine.markUp(Decimal.parse('100'), Decimal.parse('100')),
        throwsArgumentError,
      );
    });

    test('GT, M+, M-, MRC accumulate correctly', () {
      final engine = AccountingEngine(scale: 2);
      final r1 = engine.add(Decimal.parse('10'), Decimal.parse('5'));
      final r2 = engine.multiply(Decimal.parse('4'), Decimal.parse('2.5'));
      expect(engine.format(engine.grandTotal), '25.00');

      engine.memoryAdd(r1);
      engine.memorySubtract(r2);
      expect(engine.format(engine.memoryRecall()), '5.00');
    });
  });
}
