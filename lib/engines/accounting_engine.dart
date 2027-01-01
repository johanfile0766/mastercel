import 'package:decimal/decimal.dart';

/// Fixed-point [Decimal] accounting calculator engine.
/// Avoids floating-point rounding drift for money arithmetic.
class AccountingEngine {
  int scale;
  Decimal taxRatePercent;
  Decimal grandTotal;
  Decimal memory;
  Decimal? lastResult;

  AccountingEngine({
    this.scale = 3,
    Decimal? taxRatePercent,
    Decimal? grandTotal,
    Decimal? memory,
  })  : taxRatePercent = taxRatePercent ?? Decimal.fromInt(7),
        grandTotal = grandTotal ?? Decimal.zero,
        memory = memory ?? Decimal.zero;

  String format(Decimal value) => value.toStringAsFixed(scale);

  Decimal add(Decimal a, Decimal b) => _commit(a + b);
  Decimal subtract(Decimal a, Decimal b) => _commit(a - b);
  Decimal multiply(Decimal a, Decimal b) => _commit(a * b);

  Decimal divide(Decimal a, Decimal b) {
    if (b == Decimal.zero) {
      throw ArgumentError('ไม่สามารถหารด้วย 0 ได้');
    }
    final res = (a / b).toDecimal(scaleOnInfinitePrecision: 12);
    return _commit(res.round(scale: 6));
  }

  /// Mark Up (MU): price = cost / (1 - marginPercent/100)
  /// Follows standard business calculator convention where MU% is profit margin on selling price.
  Decimal markUp(Decimal cost, Decimal marginPercent) {
    final hundred = Decimal.fromInt(100);
    if (marginPercent >= hundred) {
      throw ArgumentError('อัตรา MU (%) ต้องน้อยกว่า 100%');
    }
    final factor =
        ((hundred - marginPercent) / hundred).toDecimal(scaleOnInfinitePrecision: 12);
    if (factor <= Decimal.zero) {
      throw ArgumentError('ตัวหารจาก MU (%) ต้องมากกว่า 0');
    }
    final res = (cost / factor).toDecimal(scaleOnInfinitePrecision: 12);
    return _commit(res.round(scale: 6));
  }

  /// TAX+ : adds VAT (default 7%) to a pre-tax amount.
  Decimal taxPlus(Decimal amount) {
    final hundred = Decimal.fromInt(100);
    final multiplier = Decimal.one +
        (taxRatePercent / hundred).toDecimal(scaleOnInfinitePrecision: 12);
    return _commit((amount * multiplier).round(scale: 6));
  }

  /// TAX- : extracts pre-tax base from a tax-inclusive amount.
  Decimal taxMinus(Decimal grossAmount) {
    final hundred = Decimal.fromInt(100);
    final divisor = Decimal.one +
        (taxRatePercent / hundred).toDecimal(scaleOnInfinitePrecision: 12);
    if (divisor == Decimal.zero) {
      throw ArgumentError('อัตราภาษีไม่ถูกต้อง');
    }
    final res = (grossAmount / divisor).toDecimal(scaleOnInfinitePrecision: 12);
    return _commit(res.round(scale: 6));
  }

  Decimal taxAmountOf(Decimal netAmount) {
    final hundred = Decimal.fromInt(100);
    final rate = (taxRatePercent / hundred).toDecimal(scaleOnInfinitePrecision: 12);
    return (netAmount * rate).round(scale: 6);
  }

  Decimal _commit(Decimal value) {
    lastResult = value;
    grandTotal += value;
    return value;
  }

  void memoryAdd(Decimal value) => memory += value;
  void memorySubtract(Decimal value) => memory -= value;
  Decimal memoryRecall() => memory;
  void memoryClear() => memory = Decimal.zero;
  void clearGrandTotal() => grandTotal = Decimal.zero;
}
