import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/split_bill_engine.dart';

void main() {
  group('SplitBillEngine', () {
    test('calculates SC + VAT + delivery and simplifies transfers', () {
      final res = SplitBillEngine.calculate(
        participants: ['A', 'B', 'C'],
        items: [
          BillItem(
            title: 'หมูกระทะ',
            price: Decimal.parse('300'),
            paidBy: 'A',
            sharedBy: ['A', 'B', 'C'],
          ),
        ],
        serviceChargePercent: Decimal.fromInt(10),
        vatPercent: Decimal.fromInt(7),
        deliveryFee: Decimal.parse('30'),
        deliveryPaidBy: 'A',
      );

      // subtotal = 300, SC 10% = 30, VAT 7% on 330 = 23.1, delivery = 30
      // grandTotal = 383.100
      expect(res.subtotal.toStringAsFixed(3), '300.000');
      expect(res.serviceChargeAmount.toStringAsFixed(3), '30.000');
      expect(res.vatAmount.toStringAsFixed(3), '23.100');
      expect(res.grandTotal.toStringAsFixed(3), '383.100');

      // B and C each owe A 127.700 -> 2 transfers total
      expect(res.transfers.length, 2);
      expect(res.transfers.every((t) => t.toPerson == 'A'), isTrue);
      expect(res.transfers.first.amount.toStringAsFixed(3), '127.700');
      expect(res.buildThaiChatSummary(), contains('สรุปหารบิล'));
    });

    test('simplifies multi-payer chain into minimal transfers', () {
      // A paid 300, B paid 150, C paid 0 (each owes 150) -> only C pays A 150
      final transfers = SplitBillEngine.simplifyDebts(
        paidByPerson: {
          'A': Decimal.fromInt(300),
          'B': Decimal.fromInt(150),
          'C': Decimal.zero,
        },
        owedByPerson: {
          'A': Decimal.fromInt(150),
          'B': Decimal.fromInt(150),
          'C': Decimal.fromInt(150),
        },
      );
      expect(transfers.length, 1);
      expect(transfers.first.fromPerson, 'C');
      expect(transfers.first.toPerson, 'A');
      expect(transfers.first.amount.toStringAsFixed(3), '150.000');
    });
  });
}
