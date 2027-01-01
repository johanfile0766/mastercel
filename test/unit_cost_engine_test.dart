import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/unit_cost_engine.dart';

void main() {
  group('UnitCostEngine', () {
    test('calculates total cost, cost per unit, and cost per 100g protein', () {
      final res = calculateUnitCost(
        UnitCostInput(
          name: 'อกไก่ 1 กก.',
          price: Decimal.parse('120'),
          ship1: Decimal.parse('20'),
          ship2: Decimal.parse('10'),
          units: Decimal.parse('10'),
          proteinPerUnit: Decimal.parse('25'),
          yieldPercent: Decimal.parse('80'),
        ),
      );

      // totalCost = 120 + 20 + 10 = 150
      // costPerUnit = 150 / 10 = 15.000
      // effectiveProtein = 10 * 25 * 0.8 = 200g
      // costPer100gProtein = (150 / 200) * 100 = 75.000
      expect(res.totalCostText, '150.000');
      expect(res.costPerUnitText, '15.000');
      expect(res.costPer100gProteinText, '75.000');
    });

    test('sorts items cheapest-first', () {
      final a = calculateUnitCost(
        UnitCostInput(
          name: 'แพงกว่า',
          price: Decimal.parse('100'),
          ship1: Decimal.zero,
          ship2: Decimal.zero,
          units: Decimal.parse('2'),
          proteinPerUnit: Decimal.zero,
          yieldPercent: Decimal.parse('100'),
        ),
      );
      final b = calculateUnitCost(
        UnitCostInput(
          name: 'ถูกกว่า',
          price: Decimal.parse('90'),
          ship1: Decimal.zero,
          ship2: Decimal.zero,
          units: Decimal.parse('3'),
          proteinPerUnit: Decimal.zero,
          yieldPercent: Decimal.parse('100'),
        ),
      );

      final sorted = sortUnitCostsCheapestFirst([a, b]);
      expect(sorted.first.input.name, 'ถูกกว่า');
      expect(sorted.last.input.name, 'แพงกว่า');

      final highProtein = calculateUnitCost(
        UnitCostInput(
          name: 'โปรตีนคุ้ม',
          price: Decimal.parse('100'),
          ship1: Decimal.zero,
          ship2: Decimal.zero,
          units: Decimal.parse('2'),
          proteinPerUnit: Decimal.parse('50'),
          yieldPercent: Decimal.parse('100'),
        ),
      );
      final sortedByProtein = sortUnitCostsCheapestFirst(
        [b, highProtein],
        mode: UnitCostSortMode.costPer100gProtein,
      );
      expect(sortedByProtein.first.input.name, 'โปรตีนคุ้ม');
    });

    test('throws on invalid zero units or out-of-range yield', () {
      expect(
        () => calculateUnitCost(
          UnitCostInput(
            name: 'Invalid',
            price: Decimal.parse('100'),
            ship1: Decimal.zero,
            ship2: Decimal.zero,
            units: Decimal.zero,
            proteinPerUnit: Decimal.zero,
            yieldPercent: Decimal.parse('100'),
          ),
        ),
        throwsArgumentError,
      );

      expect(
        () => calculateUnitCost(
          UnitCostInput(
            name: 'Invalid Yield',
            price: Decimal.parse('100'),
            ship1: Decimal.zero,
            ship2: Decimal.zero,
            units: Decimal.one,
            proteinPerUnit: Decimal.zero,
            yieldPercent: Decimal.parse('120'),
          ),
        ),
        throwsArgumentError,
      );
    });
  });
}
