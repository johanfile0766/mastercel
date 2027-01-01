import 'package:decimal/decimal.dart';

class DcaTranche {
  final Decimal price;
  final Decimal quantity;

  const DcaTranche({required this.price, required this.quantity});
}

class DcaSummary {
  final Decimal totalQuantity;
  final Decimal totalNotional;
  final Decimal weightedAverageEntry;
  final Decimal entryFeeAmount;
  final Decimal feeAdjustedBreakEvenLong;
  final Decimal feeAdjustedBreakEvenShort;

  const DcaSummary({
    required this.totalQuantity,
    required this.totalNotional,
    required this.weightedAverageEntry,
    required this.entryFeeAmount,
    required this.feeAdjustedBreakEvenLong,
    required this.feeAdjustedBreakEvenShort,
  });
}

class EvPositionResult {
  final Decimal expectedValue; // EV = P(win)*Reward - P(loss)*Risk
  final Decimal riskRewardRatio; // Reward / Risk
  final Decimal breakevenWinRatePercent; // 1 / (1 + R:R) * 100
  final Decimal positionSizeUnits;
  final Decimal notionalValue;
  final Decimal estimatedLiquidationPrice;

  const EvPositionResult({
    required this.expectedValue,
    required this.riskRewardRatio,
    required this.breakevenWinRatePercent,
    required this.positionSizeUnits,
    required this.notionalValue,
    required this.estimatedLiquidationPrice,
  });
}

class TradingEvEngine {
  static final Decimal _hundred = Decimal.fromInt(100);

  /// Calculates weighted average DCA entry and fee-adjusted net break-even
  /// for both Long and Short positions.
  static DcaSummary calculateDca({
    required List<DcaTranche> tranches,
    required Decimal entryFeePercent,
    required Decimal exitFeePercent,
  }) {
    if (tranches.isEmpty) {
      throw ArgumentError('กรุณาเพิ่มไม้ DCA อย่างน้อย 1 รายการ');
    }
    if (entryFeePercent < Decimal.zero || exitFeePercent < Decimal.zero) {
      throw ArgumentError('ค่าธรรมเนียมต้องไม่ติดลบ');
    }
    if (entryFeePercent >= _hundred || exitFeePercent >= _hundred) {
      throw ArgumentError('ค่าธรรมเนียมขาเข้าและขาออกต้องน้อยกว่า 100%');
    }

    var totalQty = Decimal.zero;
    var totalNotional = Decimal.zero;
    for (final t in tranches) {
      if (t.price <= Decimal.zero || t.quantity <= Decimal.zero) {
        throw ArgumentError('ราคาและจำนวนในทุกไม้ต้องมากกว่า 0');
      }
      totalQty += t.quantity;
      totalNotional += t.price * t.quantity;
    }

    final avgEntry = (totalNotional / totalQty)
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);

    final fIn =
        (entryFeePercent / _hundred).toDecimal(scaleOnInfinitePrecision: 12);
    final fOut =
        (exitFeePercent / _hundred).toDecimal(scaleOnInfinitePrecision: 12);

    final entryFeeAmount = (totalNotional * fIn).round(scale: 6);

    // Long break-even: P_exit * (1 - fOut) = P_entry * (1 + fIn)
    final beLong = ((avgEntry * (Decimal.one + fIn)) / (Decimal.one - fOut))
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);

    // Short break-even: P_exit * (1 + fOut) = P_entry * (1 - fIn)
    final beShort = ((avgEntry * (Decimal.one - fIn)) / (Decimal.one + fOut))
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);

    return DcaSummary(
      totalQuantity: totalQty.round(scale: 6),
      totalNotional: totalNotional.round(scale: 6),
      weightedAverageEntry: avgEntry,
      entryFeeAmount: entryFeeAmount,
      feeAdjustedBreakEvenLong: beLong,
      feeAdjustedBreakEvenShort: beShort,
    );
  }

  /// Calculates Expected Value, Risk:Reward, Position Size by max risk,
  /// and estimated isolated liquidation price.
  static EvPositionResult calculateEvAndRisk({
    required Decimal winRatePercent,
    required Decimal rewardAmount,
    required Decimal riskAmount,
    required Decimal maxAccountRisk,
    required Decimal entryPrice,
    required Decimal stopLossPrice,
    required Decimal leverage,
    required Decimal maintenanceMarginPercent,
    required bool isLong,
  }) {
    if (winRatePercent < Decimal.zero || winRatePercent > _hundred) {
      throw ArgumentError('Win Rate (%) ต้องอยู่ระหว่าง 0 ถึง 100');
    }
    if (rewardAmount < Decimal.zero || riskAmount <= Decimal.zero) {
      throw ArgumentError('Risk ต้องมากกว่า 0 และ Reward ต้องไม่ติดลบ');
    }
    if (maxAccountRisk <= Decimal.zero) {
      throw ArgumentError('ความเสี่ยงสูงสุดต่อไม้ต้องมากกว่า 0');
    }
    if (entryPrice <= Decimal.zero || stopLossPrice <= Decimal.zero) {
      throw ArgumentError('ราคาเข้าและ Stop Loss ต้องมากกว่า 0');
    }
    if (leverage <= Decimal.zero) {
      throw ArgumentError('Leverage ต้องมากกว่า 0');
    }
    if (maintenanceMarginPercent < Decimal.zero ||
        maintenanceMarginPercent >= _hundred) {
      throw ArgumentError('Maintenance Margin (%) ต้องอยู่ระหว่าง 0 ถึงน้อยกว่า 100');
    }

    final stopDistance = (entryPrice - stopLossPrice).abs();
    if (stopDistance <= Decimal.zero) {
      throw ArgumentError('ราคาเข้าและ Stop Loss ต้องไม่เท่ากัน');
    }
    if (isLong && stopLossPrice >= entryPrice) {
      throw ArgumentError('ฝั่ง Long ต้องตั้ง Stop Loss ต่ำกว่าราคาเข้า');
    }
    if (!isLong && stopLossPrice <= entryPrice) {
      throw ArgumentError('ฝั่ง Short ต้องตั้ง Stop Loss สูงกว่าราคาเข้า');
    }

    final pWin =
        (winRatePercent / _hundred).toDecimal(scaleOnInfinitePrecision: 12);
    final pLoss = Decimal.one - pWin;

    // EV = P(win)*Reward - P(loss)*Risk
    final ev = (pWin * rewardAmount - pLoss * riskAmount).round(scale: 6);
    final rr = (rewardAmount / riskAmount)
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);
    final breakevenWr = ((Decimal.one / (Decimal.one + rr))
                .toDecimal(scaleOnInfinitePrecision: 12) *
            _hundred)
        .round(scale: 6);

    final posSize = (maxAccountRisk / stopDistance)
        .toDecimal(scaleOnInfinitePrecision: 12)
        .round(scale: 6);
    final notional = (posSize * entryPrice).round(scale: 6);

    // Isolated margin approximate liquidation price:
    // Long:  entry * (1 - 1/L + MMR)
    // Short: entry * (1 + 1/L - MMR)
    final invLev =
        (Decimal.one / leverage).toDecimal(scaleOnInfinitePrecision: 12);
    final mmr = (maintenanceMarginPercent / _hundred)
        .toDecimal(scaleOnInfinitePrecision: 12);

    var liqPrice = isLong
        ? (entryPrice * (Decimal.one - invLev + mmr)).round(scale: 6)
        : (entryPrice * (Decimal.one + invLev - mmr)).round(scale: 6);
    if (liqPrice < Decimal.zero) {
      liqPrice = Decimal.zero;
    }

    return EvPositionResult(
      expectedValue: ev,
      riskRewardRatio: rr,
      breakevenWinRatePercent: breakevenWr,
      positionSizeUnits: posSize,
      notionalValue: notional,
      estimatedLiquidationPrice: liqPrice,
    );
  }
}
