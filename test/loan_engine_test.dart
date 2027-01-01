import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/loan_engine.dart';

void main() {
  group('LoanEngine', () {
    test('Flat <-> Effective rate round-trip is consistent', () {
      final eff = LoanEngine.flatToEffectiveAnnualRate(
        flatAnnualPercent: 3.5,
        months: 60,
      );
      expect(eff, greaterThan(6.0));

      final flatBack = LoanEngine.effectiveToFlatAnnualRate(
        effectiveAnnualPercent: eff,
        months: 60,
      );
      expect(flatBack, closeTo(3.5, 1e-3));
    });

    test('Early payoff saves interest and reduces months', () {
      final res = LoanEngine.calculateEarlyPayoff(
        principal: Decimal.parse('500000'),
        effectiveAnnualPercent: 6.5,
        months: 60,
        extraMonthlyPayment: Decimal.parse('2000'),
      );

      expect(res.baseLoan.months, 60);
      expect(res.acceleratedLoan.months, lessThan(60));
      expect(res.monthsSaved, greaterThan(0));
      expect(res.interestSaved > Decimal.zero, isTrue);
      expect(res.acceleratedLoan.schedule.last.remainingBalance, Decimal.zero);
    });

    test('rejects zero/negative principal or months', () {
      expect(
        () => LoanEngine.calculateAmortization(
          principal: Decimal.zero,
          effectiveAnnualPercent: 5,
          months: 12,
        ),
        throwsArgumentError,
      );
      expect(
        () => LoanEngine.flatToEffectiveAnnualRate(
          flatAnnualPercent: 3,
          months: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => LoanEngine.flatToEffectiveAnnualRate(
          flatAnnualPercent: double.nan,
          months: 12,
        ),
        throwsArgumentError,
      );
    });
  });
}
