import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/date_trip_engine.dart';

void main() {
  group('DateTripEngine', () {
    test('calculates duration in days/weeks and date offset', () {
      final diff = DateTripEngine.durationBetween(
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 18),
      );
      expect(diff.totalDays, 17);
      expect(diff.weeks, 2);
      expect(diff.remainingDays, 3);

      final target = DateTripEngine.addDays(DateTime(2026, 1, 1), 30);
      expect(target.year, 2026);
      expect(target.month, 1);
      expect(target.day, 31);
    });

    test('calculates fuel used, cost per km, and total trip cost to 3 decimals', () {
      final res = DateTripEngine.calculateTripFuel(
        label: 'ทริปเชียงใหม่',
        distanceKm: Decimal.parse('320'),
        kmPerLiter: Decimal.parse('16'),
        fuelPricePerLiter: Decimal.parse('35.5'),
      );
      // 320 / 16 = 20.000 L, total = 710.000 THB, per km = 2.21875 -> 2.219
      expect(res.litersUsed.toStringAsFixed(3), '20.000');
      expect(res.totalFuelCost.toStringAsFixed(3), '710.000');
      expect(res.costPerKm.toStringAsFixed(3), '2.219');
    });
  });
}
