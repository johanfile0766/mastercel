import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/tax_margin_engine.dart';

void main() {
  group('TaxMarginEngine (Decimal precision)', () {
    test('VAT 7% add and 3% WHT calculated on pre-VAT base', () {
      final res = TaxMarginEngine.calculateVatAndWht(
        amount: Decimal.parse('10000'),
        amountIncludesVat: false,
        whtRatePercent: Decimal.fromInt(3),
      );
      expect(res.netBeforeVat.toStringAsFixed(3), '10000.000');
      expect(res.vatAmount.toStringAsFixed(3), '700.000');
      expect(res.grossWithVat.toStringAsFixed(3), '10700.000');
      expect(res.whtAmount.toStringAsFixed(3), '300.000');
      expect(res.netCashReceived.toStringAsFixed(3), '10400.000');
    });

    test('VAT 7% extraction from gross matches pre-VAT base', () {
      final res = TaxMarginEngine.calculateVatAndWht(
        amount: Decimal.parse('10700'),
        amountIncludesVat: true,
        whtRatePercent: Decimal.fromInt(3),
      );
      expect(res.netBeforeVat.toStringAsFixed(3), '10000.000');
      expect(res.vatAmount.toStringAsFixed(3), '700.000');
      expect(res.whtAmount.toStringAsFixed(3), '300.000');
      expect(res.netCashReceived.toStringAsFixed(3), '10400.000');
    });

    test('Markup vs Margin are distinct', () {
      final res = TaxMarginEngine.calculateMarkupAndMargin(
        cost: Decimal.parse('200'),
        sellingPrice: Decimal.parse('250'),
      );
      // Profit = 50 -> Markup = 50/200 = 25%, Margin = 50/250 = 20%
      expect(res.profit.toStringAsFixed(3), '50.000');
      expect(res.markupPercent.toStringAsFixed(3), '25.000');
      expect(res.marginPercent.toStringAsFixed(3), '20.000');
    });

    test('Platform break-even guards fee + target margin >= 100%', () {
      final res = TaxMarginEngine.calculatePlatformBreakEven(
        productCost: Decimal.parse('160'),
        shippingCost: Decimal.parse('40'),
        platformFeePercent: Decimal.parse('20'),
        targetMarginPercent: Decimal.parse('30'),
      );
      // Direct cost = 200. Break-even = 200 / 0.8 = 250. Target = 200 / 0.5 = 400.
      expect(res.breakEvenPrice.toStringAsFixed(3), '250.000');
      expect(res.targetSellingPrice.toStringAsFixed(3), '400.000');
      expect(res.platformFeeAtTarget.toStringAsFixed(3), '80.000');
      expect(res.netProfitAtTarget.toStringAsFixed(3), '120.000');

      final withPayFee = TaxMarginEngine.calculatePlatformBreakEven(
        productCost: Decimal.parse('100'),
        shippingCost: Decimal.parse('30'),
        fixedCost: Decimal.parse('20'),
        platformFeePercent: Decimal.parse('15'),
        paymentFeePercent: Decimal.parse('5'),
        targetMarginPercent: Decimal.parse('30'),
      );
      // Direct = 150, totalFee = 20%, target = 150 / 0.5 = 300.000
      expect(withPayFee.targetSellingPrice.toStringAsFixed(3), '300.000');

      expect(
        () => TaxMarginEngine.calculatePlatformBreakEven(
          productCost: Decimal.parse('100'),
          shippingCost: Decimal.zero,
          platformFeePercent: Decimal.parse('50'),
          targetMarginPercent: Decimal.parse('50'),
        ),
        throwsArgumentError,
      );
    });
  });
}
