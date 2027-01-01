import 'dart:math' as math;
import 'package:decimal/decimal.dart';

class AmortizationRow {
  final int month;
  final Decimal payment;
  final Decimal principalPaid;
  final Decimal interestPaid;
  final Decimal remainingBalance;

  const AmortizationRow({
    required this.month,
    required this.payment,
    required this.principalPaid,
    required this.interestPaid,
    required this.remainingBalance,
  });
}

class LoanSummary {
  final Decimal monthlyPayment;
  final Decimal totalPayment;
  final Decimal totalInterest;
  final int months;
  final List<AmortizationRow> schedule;

  const LoanSummary({
    required this.monthlyPayment,
    required this.totalPayment,
    required this.totalInterest,
    required this.months,
    required this.schedule,
  });
}

class EarlyPayoffResult {
  final LoanSummary baseLoan;
  final LoanSummary acceleratedLoan;
  final Decimal interestSaved;
  final int monthsSaved;

  const EarlyPayoffResult({
    required this.baseLoan,
    required this.acceleratedLoan,
    required this.interestSaved,
    required this.monthsSaved,
  });
}

class LoanEngine {
  static Decimal _fromDouble(double v) =>
      Decimal.parse(v.toStringAsFixed(6));

  /// Converts annual Flat Rate (%) over [months] into annual Effective Rate (%)
  /// using Newton-Raphson IRR solver.
  static double flatToEffectiveAnnualRate({
    required double flatAnnualPercent,
    required int months,
  }) {
    if (!flatAnnualPercent.isFinite || flatAnnualPercent < 0) {
      throw ArgumentError('อัตราดอกเบี้ยต้องเป็นตัวเลขที่ไม่ติดลบ');
    }
    if (months <= 0) {
      throw ArgumentError('จำนวนงวดต้องมากกว่า 0');
    }
    if (flatAnnualPercent == 0) return 0.0;

    final years = months / 12.0;
    // Per 1 unit principal: monthly payment = (1 + flat * years) / months
    final pmt = (1.0 + (flatAnnualPercent / 100.0) * years) / months;

    // Solve f(r) = pmt * (1 - (1 + r)^-n) / r - 1 = 0 for monthly rate r
    var r = (flatAnnualPercent / 100.0) / 12.0 * 1.8;
    if (r <= 0) r = 0.005;

    for (var i = 0; i < 60; i++) {
      final powTerm = math.pow(1.0 + r, -months).toDouble();
      final f = pmt * (1.0 - powTerm) / r - 1.0;
      final df = pmt *
          ((months * math.pow(1.0 + r, -months - 1) * r) - (1.0 - powTerm)) /
          (r * r);
      if (df.abs() < 1e-14) break;
      final nextR = r - f / df;
      if ((nextR - r).abs() < 1e-11) {
        r = nextR;
        break;
      }
      r = nextR.clamp(1e-9, 5.0);
    }

    return r * 12.0 * 100.0;
  }

  /// Converts annual Effective Rate (%) over [months] into equivalent annual Flat Rate (%).
  static double effectiveToFlatAnnualRate({
    required double effectiveAnnualPercent,
    required int months,
  }) {
    if (!effectiveAnnualPercent.isFinite || effectiveAnnualPercent < 0) {
      throw ArgumentError('อัตราดอกเบี้ยต้องเป็นตัวเลขที่ไม่ติดลบ');
    }
    if (months <= 0) {
      throw ArgumentError('จำนวนงวดต้องมากกว่า 0');
    }
    if (effectiveAnnualPercent == 0) return 0.0;

    final r = (effectiveAnnualPercent / 100.0) / 12.0;
    final pmt = r / (1.0 - math.pow(1.0 + r, -months).toDouble());
    final totalInterestPerUnit = pmt * months - 1.0;
    final years = months / 12.0;
    return (totalInterestPerUnit / years) * 100.0;
  }

  /// Generates amortization schedule using fixed-point [Decimal] for monetary totals.
  static LoanSummary calculateAmortization({
    required Decimal principal,
    required double effectiveAnnualPercent,
    required int months,
    Decimal? extraMonthlyPayment,
  }) {
    if (principal <= Decimal.zero) {
      throw ArgumentError('เงินต้นต้องมากกว่า 0');
    }
    if (!effectiveAnnualPercent.isFinite || effectiveAnnualPercent < 0) {
      throw ArgumentError('อัตราดอกเบี้ยต้องเป็นตัวเลขที่ไม่ติดลบ');
    }
    if (months <= 0) {
      throw ArgumentError('จำนวนงวดต้องมากกว่า 0');
    }
    final extra = extraMonthlyPayment ?? Decimal.zero;
    if (extra < Decimal.zero) {
      throw ArgumentError('ยอดโปะเพิ่มต่อเดือนต้องไม่ติดลบ');
    }

    final monthlyRateDouble = (effectiveAnnualPercent / 100.0) / 12.0;
    final monthlyRate = (Decimal.parse(effectiveAnnualPercent.toString()) /
            Decimal.fromInt(1200))
        .toDecimal(scaleOnInfinitePrecision: 12);

    final Decimal basePayment;
    if (monthlyRateDouble == 0) {
      basePayment = (principal / Decimal.fromInt(months))
          .toDecimal(scaleOnInfinitePrecision: 12)
          .round(scale: 6);
    } else {
      final pDouble = principal.toDouble();
      final pmtDouble = pDouble *
          monthlyRateDouble /
          (1.0 - math.pow(1.0 + monthlyRateDouble, -months).toDouble());
      basePayment = _fromDouble(pmtDouble);
    }

    final rows = <AmortizationRow>[];
    var balance = principal;
    var totalPaid = Decimal.zero;
    var totalInterest = Decimal.zero;

    var month = 0;
    // Cap loop at months + 1200 to prevent infinite loops on tiny payments
    final maxIter = months + 1200;
    final dustThreshold = Decimal.parse('0.00001');
    while (balance > dustThreshold && month < maxIter) {
      month++;
      final interest = (balance * monthlyRate).round(scale: 6);
      var scheduledPayment = basePayment + extra;
      var principalPaid = scheduledPayment - interest;

      if (principalPaid <= Decimal.zero && monthlyRate > Decimal.zero) {
        throw ArgumentError('ค่างวดน้อยกว่าดอกเบี้ยรายเดือน ไม่สามารถปิดหนี้ได้');
      }

      // On the final scheduled month without extra payment, absorb any sub-cent rounding dust
      final isFinalScheduledBaseMonth =
          extra == Decimal.zero && month == months;
      if (principalPaid >= balance || isFinalScheduledBaseMonth) {
        principalPaid = balance;
        scheduledPayment = (principalPaid + interest).round(scale: 6);
        balance = Decimal.zero;
      } else {
        balance = (balance - principalPaid).round(scale: 6);
      }

      totalPaid = (totalPaid + scheduledPayment).round(scale: 6);
      totalInterest = (totalInterest + interest).round(scale: 6);

      rows.add(
        AmortizationRow(
          month: month,
          payment: scheduledPayment,
          principalPaid: principalPaid,
          interestPaid: interest,
          remainingBalance: balance,
        ),
      );
    }

    return LoanSummary(
      monthlyPayment: basePayment,
      totalPayment: totalPaid,
      totalInterest: totalInterest,
      months: rows.length,
      schedule: rows,
    );
  }

  /// Compares base loan against paying [extraMonthlyPayment] every month.
  static EarlyPayoffResult calculateEarlyPayoff({
    required Decimal principal,
    required double effectiveAnnualPercent,
    required int months,
    required Decimal extraMonthlyPayment,
  }) {
    final base = calculateAmortization(
      principal: principal,
      effectiveAnnualPercent: effectiveAnnualPercent,
      months: months,
    );
    final accel = calculateAmortization(
      principal: principal,
      effectiveAnnualPercent: effectiveAnnualPercent,
      months: months,
      extraMonthlyPayment: extraMonthlyPayment,
    );
    final saved = (base.totalInterest - accel.totalInterest).round(scale: 6);
    return EarlyPayoffResult(
      baseLoan: base,
      acceleratedLoan: accel,
      interestSaved: saved < Decimal.zero ? Decimal.zero : saved,
      monthsSaved: math.max(0, base.months - accel.months),
    );
  }
}
