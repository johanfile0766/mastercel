import 'package:decimal/decimal.dart';

class UnitCostInput {
  final int? id;
  final String name;
  final Decimal price;
  final Decimal ship1;
  final Decimal ship2;
  final Decimal units;
  final Decimal proteinPerUnit;
  final Decimal yieldPercent;

  const UnitCostInput({
    this.id,
    required this.name,
    required this.price,
    required this.ship1,
    required this.ship2,
    required this.units,
    required this.proteinPerUnit,
    required this.yieldPercent,
  });
}

class UnitCostResult {
  final UnitCostInput input;
  final Decimal totalCost;
  final Decimal costPerUnit;
  final Decimal? costPer100gProtein;

  const UnitCostResult({
    required this.input,
    required this.totalCost,
    required this.costPerUnit,
    this.costPer100gProtein,
  });

  String get totalCostText => formatDecimal3(totalCost);
  String get costPerUnitText => formatDecimal3(costPerUnit);
  String? get costPer100gProteinText =>
      costPer100gProtein == null ? null : formatDecimal3(costPer100gProtein!);
}

/// Formats a [Decimal] strictly to 3 decimal places.
String formatDecimal3(Decimal value) {
  return value.toStringAsFixed(3);
}

/// Computes Unit Cost and optional Cost per 100g Protein using fixed-point [Decimal].
/// Throws [ArgumentError] with Thai validation messages on invalid inputs.
UnitCostResult calculateUnitCost(UnitCostInput input) {
  if (input.name.trim().isEmpty) {
    throw ArgumentError('กรุณาระบุชื่อสินค้า');
  }
  if (input.price < Decimal.zero) {
    throw ArgumentError('ราคาสินค้าต้องไม่ติดลบ');
  }
  if (input.ship1 < Decimal.zero || input.ship2 < Decimal.zero) {
    throw ArgumentError('ค่าส่งต้องไม่ติดลบ');
  }
  if (input.units <= Decimal.zero) {
    throw ArgumentError('จำนวนหน่วยต้องมากกว่า 0');
  }
  if (input.proteinPerUnit < Decimal.zero) {
    throw ArgumentError('มูลค่า/ปริมาณต่อหน่วยต้องไม่ติดลบ');
  }
  if (input.yieldPercent <= Decimal.zero ||
      input.yieldPercent > Decimal.fromInt(100)) {
    throw ArgumentError('Real Yield (%) ต้องอยู่ระหว่างมากกว่า 0 ถึง 100');
  }

  final totalCost = input.price + input.ship1 + input.ship2;
  final costPerUnit = (totalCost / input.units).toDecimal(
    scaleOnInfinitePrecision: 12,
  );

  Decimal? costPer100gProtein;
  if (input.proteinPerUnit > Decimal.zero) {
    final yieldFactor = (input.yieldPercent / Decimal.fromInt(100)).toDecimal(
      scaleOnInfinitePrecision: 12,
    );
    final effectiveProtein = input.units * input.proteinPerUnit * yieldFactor;
    if (effectiveProtein <= Decimal.zero) {
      throw ArgumentError('มูลค่า/ปริมาณสุทธิต้องมากกว่า 0');
    }
    costPer100gProtein = ((totalCost / effectiveProtein).toDecimal(
              scaleOnInfinitePrecision: 12,
            ) *
            Decimal.fromInt(100))
        .round(scale: 6);
  }

  return UnitCostResult(
    input: input,
    totalCost: totalCost,
    costPerUnit: costPerUnit.round(scale: 6),
    costPer100gProtein: costPer100gProtein,
  );
}

enum UnitCostSortMode { costPerUnit, costPer100gProtein }

/// Sorts items cheapest-first by either `costPerUnit` or `costPer100gProtein`.
List<UnitCostResult> sortUnitCostsCheapestFirst(
  List<UnitCostResult> items, {
  UnitCostSortMode mode = UnitCostSortMode.costPerUnit,
}) {
  final copy = List<UnitCostResult>.from(items);
  copy.sort((a, b) {
    if (mode == UnitCostSortMode.costPer100gProtein) {
      final ap = a.costPer100gProtein;
      final bp = b.costPer100gProtein;
      if (ap != null && bp != null) {
        final pCmp = ap.compareTo(bp);
        if (pCmp != 0) return pCmp;
      } else if (ap != null) {
        return -1;
      } else if (bp != null) {
        return 1;
      }
      return a.costPerUnit.compareTo(b.costPerUnit);
    }

    final unitCmp = a.costPerUnit.compareTo(b.costPerUnit);
    if (unitCmp != 0) return unitCmp;
    final ap = a.costPer100gProtein;
    final bp = b.costPer100gProtein;
    if (ap != null && bp != null) return ap.compareTo(bp);
    return 0;
  });
  return copy;
}
