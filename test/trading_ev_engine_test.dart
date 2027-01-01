import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/trading_ev_engine.dart';

void main() {
  group('TradingEvEngine', () {
    test('calculates multi-tranche DCA weighted average and fee-adjusted break-even', () {
      final res = TradingEvEngine.calculateDca(
        tranches: [
          DcaTranche(price: Decimal.parse('100'), quantity: Decimal.parse('2')),
          DcaTranche(price: Decimal.parse('90'), quantity: Decimal.parse('3')),
        ],
        entryFeePercent: Decimal.parse('0.1'),
        exitFeePercent: Decimal.parse('0.1'),
      );
      // Total notional = 200 + 270 = 470, qty = 5, avg = 94.000
      expect(res.totalQuantity.toStringAsFixed(3), '5.000');
      expect(res.weightedAverageEntry.toStringAsFixed(3), '94.000');
      expect(res.feeAdjustedBreakEvenLong > res.weightedAverageEntry, isTrue);
      expect(res.feeAdjustedBreakEvenShort < res.weightedAverageEntry, isTrue);
    });

    test('calculates EV, R:R, position size, and liquidation price', () {
      final res = TradingEvEngine.calculateEvAndRisk(
        winRatePercent: Decimal.parse('50'),
        rewardAmount: Decimal.parse('200'),
        riskAmount: Decimal.parse('100'),
        maxAccountRisk: Decimal.parse('1000'),
        entryPrice: Decimal.parse('100'),
        stopLossPrice: Decimal.parse('95'),
        leverage: Decimal.parse('5'),
        maintenanceMarginPercent: Decimal.parse('0.5'),
        isLong: true,
      );
      // EV = 0.5*200 - 0.5*100 = 50.000
      // R:R = 2.000, Position Size = 1000 / 5 = 200.000
      // Liq (Long) = 100 * (1 - 0.2 + 0.005) = 80.500
      expect(res.expectedValue.toStringAsFixed(3), '50.000');
      expect(res.riskRewardRatio.toStringAsFixed(3), '2.000');
      expect(res.positionSizeUnits.toStringAsFixed(3), '200.000');
      expect(res.estimatedLiquidationPrice.toStringAsFixed(3), '80.500');
    });

    test('rejects entry == stopLoss and wrong-side stopLoss', () {
      expect(
        () => TradingEvEngine.calculateEvAndRisk(
          winRatePercent: Decimal.parse('50'),
          rewardAmount: Decimal.parse('200'),
          riskAmount: Decimal.parse('100'),
          maxAccountRisk: Decimal.parse('1000'),
          entryPrice: Decimal.parse('100'),
          stopLossPrice: Decimal.parse('100'),
          leverage: Decimal.parse('5'),
          maintenanceMarginPercent: Decimal.parse('0.5'),
          isLong: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => TradingEvEngine.calculateEvAndRisk(
          winRatePercent: Decimal.parse('50'),
          rewardAmount: Decimal.parse('200'),
          riskAmount: Decimal.parse('100'),
          maxAccountRisk: Decimal.parse('1000'),
          entryPrice: Decimal.parse('100'),
          stopLossPrice: Decimal.parse('105'),
          leverage: Decimal.parse('5'),
          maintenanceMarginPercent: Decimal.parse('0.5'),
          isLong: true,
        ),
        throwsArgumentError,
      );
    });
  });
}
