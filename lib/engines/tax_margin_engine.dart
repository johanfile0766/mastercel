import 'package:decimal/decimal.dart';

class VatWhtResult {
  final Decimal netBeforeVat;
  final Decimal vatAmount;
  final Decimal grossWithVat;
  final Decimal whtAmount;
  final Decimal netCashReceived;

  const VatWhtResult({
    required this.netBeforeVat,
    required this.vatAmount,
    required this.grossWithVat,
    required this.whtAmount,
    required this.netCashReceived,
  });
}

class MarginMarkupResult {
  final Decimal cost;
  final Decimal sellingPrice;
  final Decimal profit;
  final Decimal markupPercent; // profit / cost * 100
  final Decimal marginPercent; // profit / sellingPrice * 100

  const MarginMarkupResult({
    required this.cost,
    required this.sellingPrice,
    required this.profit,
    required this.markupPercent,
    required this.marginPercent,
  });
}

class PlatformBreakEvenResult {
  final Decimal totalDirectCost;
  final Decimal breakEvenPrice;
  final Decimal targetSellingPrice;
  final Decimal platformFeeAtTarget;
  final Decimal netProfitAtTarget;

  const PlatformBreakEvenResult({
    required this.totalDirectCost,
    required this.breakEvenPrice,
    required this.targetSellingPrice,
    required this.platformFeeAtTarget,
    required this.netProfitAtTarget,
  });
}

class TaxMarginEngine {
  static final Decimal _hundred = Decimal.fromInt(100);

  /// Calculates Thai VAT (default 7%) and Withholding Tax (WHT: 0, 1, 2, 3, 5%).
  /// WHT in Thailand is always calculated on the pre-VAT base (`netBeforeVat`).
  static VatWhtResult calculateVatAndWht({
    required Decimal amount,
    required bool amountIncludesVat,
    Decimal? vatRatePercent,
    Decimal? whtRatePercent,
  }) {
    if (amount < Decimal.zero) {
      throw ArgumentError('จำนวนเงินต้องไม่ติดลบ');
    }
    final vatRate = vatRatePercent ?? Decimal.fromInt(7);
    final whtRate = whtRatePercent ?? Decimal.zero;
    if (vatRate < Decimal.zero || whtRate < Decimal.zero) {
      throw ArgumentError('อัตราภาษีต้องไม่ติดลบ');
    }

    final vatFactor =
        (vatRate / _hundred).toDecimal(scaleOnInfinitePrecision: 12);
    final whtFactor =
        (whtRate / _hundred).toDecimal(scaleOnInfinitePrecision: 12);

    final Decimal netBeforeVat;
    final Decimal grossWithVat;
    if (amountIncludesVat) {
      grossWithVat = amount;
      netBeforeVat = (amount / (Decimal.one + vatFactor))
          .toDecimal(scaleOnInfinitePrecision: 12)
          .round(scale: 6);
    } else {
      netBeforeVat = amount;
      grossWithVat = (amount * (Decimal.one + vatFactor)).round(scale: 6);
    }

    final vatAmount = (grossWithVat - netBeforeVat).round(scale: 6);
    final whtAmount = (netBeforeVat * whtFactor).round(scale: 6);
    final netCashReceived = (grossWithVat - whtAmount).round(scale: 6);

    return VatWhtResult(
      netBeforeVat: netBeforeVat,
      vatAmount: vatAmount,
      grossWithVat: grossWithVat,
      whtAmount: whtAmount,
      netCashReceived: netCashReceived,
    );
  }

  /// Calculates distinct Markup (% of cost) and Margin (% of selling price).
  static MarginMarkupResult calculateMarkupAndMargin({
    required Decimal cost,
    required Decimal sellingPrice,
  }) {
    if (cost <= Decimal.zero) {
      throw ArgumentError('ต้นทุนต้องมากกว่า 0');
    }
    if (sellingPrice <= Decimal.zero) {
      throw ArgumentError('ราคาขายต้องมากกว่า 0');
    }

    final profit = (sellingPrice - cost).round(scale: 6);
    final markupPercent = ((profit / cost)
                .toDecimal(scaleOnInfinitePrecision: 12) *
            _hundred)
        .round(scale: 6);
    final marginPercent = ((profit / sellingPrice)
                .toDecimal(scaleOnInfinitePrecision: 12) *
            _hundred)
        .round(scale: 6);

    return MarginMarkupResult(
      cost: cost,
      sellingPrice: sellingPrice,
      profit: profit,
      markupPercent: markupPercent,
      marginPercent: marginPercent,
    );
  }

  /// Computes selling price needed to break even and hit [targetMarginPercent]
  /// after platform fee (%), payment fee (%), fixed cost, and shipping cost.
  static PlatformBreakEvenResult calculatePlatformBreakEven({
    required Decimal productCost,
    required Decimal shippingCost,
    required Decimal platformFeePercent,
    Decimal? paymentFeePercent,
    Decimal? fixedCost,
    Decimal? targetMarginPercent,
  }) {
    final fixed = fixedCost ?? Decimal.zero;
    final payFeePct = paymentFeePercent ?? Decimal.zero;
    if (productCost < Decimal.zero ||
        shippingCost < Decimal.zero ||
        fixed < Decimal.zero) {
      throw ArgumentError('ต้นทุน ค่าส่ง และต้นทุนคงที่ต้องไม่ติดลบ');
    }
    final targetMargin = targetMarginPercent ?? Decimal.zero;
    if (platformFeePercent < Decimal.zero ||
        payFeePct < Decimal.zero ||
        targetMargin < Decimal.zero) {
      throw ArgumentError('เปอร์เซ็นต์ค่าธรรมเนียมและกำไรเป้าหมายต้องไม่ติดลบ');
    }
    final totalFeePct = platformFeePercent + payFeePct;
    if (totalFeePct >= _hundred) {
      throw ArgumentError('ผลรวมค่าธรรมเนียมแพลตฟอร์มและชำระเงินต้องน้อยกว่า 100%');
    }
    if (totalFeePct + targetMargin >= _hundred) {
      throw ArgumentError(
        'ผลรวมค่าธรรมเนียม + กำไรเป้าหมาย (%) ต้องน้อยกว่า 100%',
      );
    }

    final totalDirectCost = (productCost + shippingCost + fixed).round(scale: 6);
    final feeRate =
        (totalFeePct / _hundred).toDecimal(scaleOnInfinitePrecision: 12);
    final marginRate =
        (targetMargin / _hundred).toDecimal(scaleOnInfinitePrecision: 12);

    final breakEvenPrice = (totalDirectCost / (Decimal.one - feeRate))
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);

    final targetSellingPrice =
        (totalDirectCost / (Decimal.one - feeRate - marginRate))
            .toDecimal(scaleOnInfinitePrecision: 12)
            .round(scale: 6);

    final platformFeeAtTarget = (targetSellingPrice * feeRate).round(scale: 6);
    final netProfitAtTarget =
        (targetSellingPrice - platformFeeAtTarget - totalDirectCost)
            .round(scale: 6);

    return PlatformBreakEvenResult(
      totalDirectCost: totalDirectCost,
      breakEvenPrice: breakEvenPrice,
      targetSellingPrice: targetSellingPrice,
      platformFeeAtTarget: platformFeeAtTarget,
      netProfitAtTarget: netProfitAtTarget,
    );
  }
}
