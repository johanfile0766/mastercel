import 'package:decimal/decimal.dart';

class DateDurationResult {
  final int totalDays;
  final int weeks;
  final int remainingDays;

  const DateDurationResult({
    required this.totalDays,
    required this.weeks,
    required this.remainingDays,
  });
}

class TripFuelResult {
  final String label;
  final Decimal distanceKm;
  final Decimal kmPerLiter;
  final Decimal fuelPricePerLiter;
  final Decimal litersUsed;
  final Decimal totalFuelCost;
  final Decimal costPerKm;

  const TripFuelResult({
    required this.label,
    required this.distanceKm,
    required this.kmPerLiter,
    required this.fuelPricePerLiter,
    required this.litersUsed,
    required this.totalFuelCost,
    required this.costPerKm,
  });
}

class DateTripEngine {
  static DateDurationResult durationBetween(DateTime start, DateTime end) {
    final s = DateTime.utc(start.year, start.month, start.day);
    final e = DateTime.utc(end.year, end.month, end.day);
    final days = e.difference(s).inDays.abs();
    return DateDurationResult(
      totalDays: days,
      weeks: days ~/ 7,
      remainingDays: days % 7,
    );
  }

  static DateTime addDays(DateTime base, int offsetDays) {
    final normalized = DateTime.utc(base.year, base.month, base.day);
    return normalized.add(Duration(days: offsetDays));
  }

  static TripFuelResult calculateTripFuel({
    required String label,
    required Decimal distanceKm,
    required Decimal kmPerLiter,
    required Decimal fuelPricePerLiter,
  }) {
    if (distanceKm <= Decimal.zero) {
      throw ArgumentError('ระยะทาง (กม.) ต้องมากกว่า 0');
    }
    if (kmPerLiter <= Decimal.zero) {
      throw ArgumentError('อัตราสิ้นเปลือง (กม./ลิตร) ต้องมากกว่า 0');
    }
    if (fuelPricePerLiter < Decimal.zero) {
      throw ArgumentError('ราคาน้ำมัน (บาท/ลิตร) ต้องไม่ติดลบ');
    }

    final litersUsed = (distanceKm / kmPerLiter)
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);
    final totalCost = ((distanceKm * fuelPricePerLiter) / kmPerLiter)
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);
    final costPerKm = (fuelPricePerLiter / kmPerLiter)
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);

    return TripFuelResult(
      label: label.trim().isEmpty ? 'ทริป' : label.trim(),
      distanceKm: distanceKm,
      kmPerLiter: kmPerLiter,
      fuelPricePerLiter: fuelPricePerLiter,
      litersUsed: litersUsed,
      totalFuelCost: totalCost,
      costPerKm: costPerKm,
    );
  }
}
