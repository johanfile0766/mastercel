import 'package:decimal/decimal.dart';

class BillItem {
  final String title;
  final Decimal price;
  final String paidBy;
  final List<String> sharedBy; // empty means shared by all participants

  const BillItem({
    required this.title,
    required this.price,
    required this.paidBy,
    required this.sharedBy,
  });
}

class DebtTransfer {
  final String fromPerson;
  final String toPerson;
  final Decimal amount;

  const DebtTransfer({
    required this.fromPerson,
    required this.toPerson,
    required this.amount,
  });
}

class SplitBillResult {
  final Decimal subtotal;
  final Decimal serviceChargeAmount;
  final Decimal vatAmount;
  final Decimal deliveryFee;
  final Decimal grandTotal;
  final Map<String, Decimal> owedByPerson;
  final Map<String, Decimal> paidByPerson;
  final List<DebtTransfer> transfers;

  const SplitBillResult({
    required this.subtotal,
    required this.serviceChargeAmount,
    required this.vatAmount,
    required this.deliveryFee,
    required this.grandTotal,
    required this.owedByPerson,
    required this.paidByPerson,
    required this.transfers,
  });

  String buildThaiChatSummary() {
    final buf = StringBuffer()
      ..writeln('📋 สรุปหารบิล (OmniCalc Offline)')
      ..writeln('ยอดอาหารรวม: ${subtotal.toStringAsFixed(3)} บาท');
    if (serviceChargeAmount > Decimal.zero) {
      buf.writeln('Service Charge: ${serviceChargeAmount.toStringAsFixed(3)} บาท');
    }
    if (vatAmount > Decimal.zero) {
      buf.writeln('VAT: ${vatAmount.toStringAsFixed(3)} บาท');
    }
    if (deliveryFee > Decimal.zero) {
      buf.writeln('ค่าส่ง: ${deliveryFee.toStringAsFixed(3)} บาท');
    }
    buf
      ..writeln('รวมสุทธิ: ${grandTotal.toStringAsFixed(3)} บาท')
      ..writeln('')
      ..writeln('👤 ยอดของแต่ละคน:');
    for (final entry in owedByPerson.entries) {
      buf.writeln('- ${entry.key}: ${entry.value.toStringAsFixed(3)} บาท');
    }
    buf.writeln('');
    if (transfers.isEmpty) {
      buf.writeln('✅ เคลียร์ยอดครบแล้ว ไม่ต้องโอนเพิ่ม');
    } else {
      buf.writeln('💸 สรุปการโอนเงิน (จำนวนครั้งน้อยสุด):');
      for (final t in transfers) {
        buf.writeln(
          '- ${t.fromPerson} → โอนให้ ${t.toPerson}: ${t.amount.toStringAsFixed(3)} บาท',
        );
      }
    }
    return buf.toString().trimRight();
  }
}

class SplitBillEngine {
  static final Decimal _hundred = Decimal.fromInt(100);

  /// Calculates per-person owed/paid totals with Service Charge, VAT, and Delivery Fee,
  /// then simplifies debts into the minimum number of transfers (greedy net-balance matching).
  static SplitBillResult calculate({
    required List<String> participants,
    required List<BillItem> items,
    required Decimal serviceChargePercent,
    required Decimal vatPercent,
    required Decimal deliveryFee,
    required String deliveryPaidBy,
  }) {
    final cleanPeople =
        participants.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    if (cleanPeople.length < 2) {
      throw ArgumentError('กรุณาเพิ่มผู้ร่วมหารอย่างน้อย 2 คน');
    }
    if (items.isEmpty) {
      throw ArgumentError('กรุณาเพิ่มรายการอย่างน้อย 1 รายการ');
    }
    if (serviceChargePercent < Decimal.zero ||
        vatPercent < Decimal.zero ||
        deliveryFee < Decimal.zero) {
      throw ArgumentError('Service Charge, VAT และค่าส่งต้องไม่ติดลบ');
    }

    final owed = {for (final p in cleanPeople) p: Decimal.zero};
    final paid = {for (final p in cleanPeople) p: Decimal.zero};

    final scRate = (serviceChargePercent / _hundred)
        .toDecimal(scaleOnInfinitePrecision: 12);
    final vatRate =
        (vatPercent / _hundred).toDecimal(scaleOnInfinitePrecision: 12);
    // Standard restaurant order: Service Charge applied first, then VAT on (item + SC)
    final taxMultiplier = (Decimal.one + scRate) * (Decimal.one + vatRate);

    var subtotal = Decimal.zero;
    for (final item in items) {
      if (item.price <= Decimal.zero) {
        throw ArgumentError('ราคาของ "${item.title}" ต้องมากกว่า 0');
      }
      if (!paid.containsKey(item.paidBy)) {
        throw ArgumentError('ผู้จ่าย "${item.paidBy}" ไม่อยู่ในรายชื่อผู้ร่วมหาร');
      }
      final sharers = item.sharedBy.isEmpty
          ? cleanPeople
          : item.sharedBy.where(owed.containsKey).toSet().toList();
      if (sharers.isEmpty) {
        throw ArgumentError('รายการ "${item.title}" ต้องมีผู้ร่วมหารอย่างน้อย 1 คน');
      }

      subtotal += item.price;
      final itemGross = (item.price * taxMultiplier).round(scale: 6);
      paid[item.paidBy] = (paid[item.paidBy]! + itemGross).round(scale: 6);

      final share = (itemGross / Decimal.fromInt(sharers.length))
          .toDecimal(scaleOnInfinitePrecision: 12)
          .round(scale: 6);
      for (final person in sharers) {
        owed[person] = (owed[person]! + share).round(scale: 6);
      }
    }

    final scAmount = (subtotal * scRate).round(scale: 6);
    final vatAmount = ((subtotal + scAmount) * vatRate).round(scale: 6);

    if (deliveryFee > Decimal.zero) {
      if (!paid.containsKey(deliveryPaidBy)) {
        throw ArgumentError('ผู้จ่ายค่าส่ง "$deliveryPaidBy" ไม่อยู่ในรายชื่อผู้ร่วมหาร');
      }
      paid[deliveryPaidBy] = (paid[deliveryPaidBy]! + deliveryFee).round(scale: 6);
      final deliveryShare = (deliveryFee / Decimal.fromInt(cleanPeople.length))
          .toDecimal(scaleOnInfinitePrecision: 12)
          .round(scale: 6);
      for (final person in cleanPeople) {
        owed[person] = (owed[person]! + deliveryShare).round(scale: 6);
      }
    }

    final grandTotal = (subtotal + scAmount + vatAmount + deliveryFee).round(scale: 6);
    final transfers = simplifyDebts(paidByPerson: paid, owedByPerson: owed);

    return SplitBillResult(
      subtotal: subtotal.round(scale: 6),
      serviceChargeAmount: scAmount,
      vatAmount: vatAmount,
      deliveryFee: deliveryFee.round(scale: 6),
      grandTotal: grandTotal,
      owedByPerson: owed,
      paidByPerson: paid,
      transfers: transfers,
    );
  }

  /// Minimum-transfer debt simplification using greedy matching of largest debtor & creditor.
  static List<DebtTransfer> simplifyDebts({
    required Map<String, Decimal> paidByPerson,
    required Map<String, Decimal> owedByPerson,
  }) {
    final epsilon = Decimal.parse('0.0005');
    final debtors = <MapEntry<String, Decimal>>[];
    final creditors = <MapEntry<String, Decimal>>[];

    final allPeople = {...owedByPerson.keys, ...paidByPerson.keys};
    for (final person in allPeople) {
      final net = (paidByPerson[person] ?? Decimal.zero) -
          (owedByPerson[person] ?? Decimal.zero);
      if (net < -epsilon) {
        debtors.add(MapEntry(person, -net));
      } else if (net > epsilon) {
        creditors.add(MapEntry(person, net));
      }
    }

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    final transfers = <DebtTransfer>[];
    var i = 0;
    var j = 0;
    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final transferAmt =
          debtor.value < creditor.value ? debtor.value : creditor.value;

      if (transferAmt > epsilon) {
        transfers.add(
          DebtTransfer(
            fromPerson: debtor.key,
            toPerson: creditor.key,
            amount: transferAmt.round(scale: 6),
          ),
        );
      }

      final remDebtor = (debtor.value - transferAmt).round(scale: 6);
      final remCreditor = (creditor.value - transferAmt).round(scale: 6);

      if (remDebtor <= epsilon) {
        i++;
      } else {
        debtors[i] = MapEntry(debtor.key, remDebtor);
      }

      if (remCreditor <= epsilon) {
        j++;
      } else {
        creditors[j] = MapEntry(creditor.key, remCreditor);
      }
    }

    return transfers;
  }
}
