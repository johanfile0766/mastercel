import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../engines/split_bill_engine.dart';
import '../../widgets/shared_widgets.dart';

class SplitBillScreen extends StatefulWidget {
  final ValueChanged<String> onSendToMemory;

  const SplitBillScreen({
    super.key,
    required this.onSendToMemory,
  });

  @override
  State<SplitBillScreen> createState() => _SplitBillScreenState();
}

class _SplitBillScreenState extends State<SplitBillScreen> {
  final _personCtrl = TextEditingController();
  final _itemTitleCtrl = TextEditingController();
  final _itemPriceCtrl = TextEditingController();
  final _scCtrl = TextEditingController(text: '10');
  final _vatCtrl = TextEditingController(text: '7');
  final _deliveryCtrl = TextEditingController(text: '0');

  final List<String> _people = ['เอ', 'บี', 'ซี'];
  final List<BillItem> _items = [];
  String _selectedPayer = 'เอ';
  String _deliveryPayer = 'เอ';
  final Set<String> _selectedSharers = {'เอ', 'บี', 'ซี'};

  SplitBillResult? _result;
  String? _error;

  @override
  void dispose() {
    _personCtrl.dispose();
    _itemTitleCtrl.dispose();
    _itemPriceCtrl.dispose();
    _scCtrl.dispose();
    _vatCtrl.dispose();
    _deliveryCtrl.dispose();
    super.dispose();
  }

  void _addPerson() {
    final name = _personCtrl.text.trim();
    if (name.isEmpty || _people.contains(name)) return;
    setState(() {
      _people.add(name);
      _selectedSharers.add(name);
      _personCtrl.clear();
      _result = null;
    });
  }

  void _addItem() {
    setState(() => _error = null);
    final title = _itemTitleCtrl.text.trim();
    final price =
        Decimal.tryParse(_itemPriceCtrl.text.trim().replaceAll(',', ''));
    if (title.isEmpty || price == null || price <= Decimal.zero) {
      setState(() => _error = 'กรุณากรอกชื่อรายการและราคาที่มากกว่า 0');
      return;
    }
    if (_selectedSharers.isEmpty) {
      setState(() => _error = 'กรุณาเลือกผู้ร่วมหารอย่างน้อย 1 คน');
      return;
    }
    setState(() {
      _items.add(
        BillItem(
          title: title,
          price: price,
          paidBy: _selectedPayer,
          sharedBy: _selectedSharers.toList(),
        ),
      );
      _itemTitleCtrl.clear();
      _itemPriceCtrl.clear();
      _result = null;
    });
  }

  Decimal _parseOptionalDecimal(String raw, String field) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return Decimal.zero;
    final parsed = Decimal.tryParse(cleaned);
    if (parsed == null) {
      throw ArgumentError('กรุณากรอก $field เป็นตัวเลขที่ถูกต้อง');
    }
    return parsed;
  }

  void _calculate() {
    setState(() {
      _error = null;
      _result = null;
    });
    try {
      final sc = _parseOptionalDecimal(_scCtrl.text, 'Service Charge (%)');
      final vat = _parseOptionalDecimal(_vatCtrl.text, 'VAT (%)');
      final delivery = _parseOptionalDecimal(_deliveryCtrl.text, 'ค่าส่ง (บาท)');

      final res = SplitBillEngine.calculate(
        participants: _people,
        items: _items,
        serviceChargePercent: sc,
        vatPercent: vat,
        deliveryFee: delivery,
        deliveryPaidBy: _deliveryPayer,
      );
      setState(() => _result = res);
    } on ArgumentError catch (e) {
      setState(() => _error = e.message.toString());
    }
  }

  void _copySummary() {
    if (_result == null) return;
    final text = _result!.buildThaiChatSummary();
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('คัดลอกสรุปหารบิลภาษาไทยลงคลิปบอร์ดแล้ว'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('1. ผู้ร่วมหาร (${_people.length} คน)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _personCtrl,
                        decoration: const InputDecoration(
                          labelText: 'ชื่อผู้ร่วมหาร',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _addPerson(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: _addPerson,
                      child: const Text('เพิ่ม'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _people
                      .map(
                        (p) => InputChip(
                          label: Text(p),
                          onDeleted: _people.length <= 2
                              ? null
                              : () => setState(() {
                                    _people.remove(p);
                                    _selectedSharers.remove(p);
                                    if (_selectedPayer == p) {
                                      _selectedPayer = _people.first;
                                    }
                                    if (_deliveryPayer == p) {
                                      _deliveryPayer = _people.first;
                                    }
                                    _items.removeWhere((it) => it.paidBy == p);
                                    for (var idx = _items.length - 1;
                                        idx >= 0;
                                        idx--) {
                                      final remainingSharers = _items[idx]
                                          .sharedBy
                                          .where((s) => s != p)
                                          .toList();
                                      if (remainingSharers.isEmpty) {
                                        _items.removeAt(idx);
                                      } else {
                                        _items[idx] = BillItem(
                                          title: _items[idx].title,
                                          price: _items[idx].price,
                                          paidBy: _items[idx].paidBy,
                                          sharedBy: remainingSharers,
                                        );
                                      }
                                    }
                                    _result = null;
                                  }),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('2. เพิ่มรายการอาหาร/ค่าใช้จ่าย',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _itemTitleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'ชื่อรายการ',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _itemPriceCtrl,
                        label: 'ราคา (บาท)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey('payer_${_people.join('|')}_$_selectedPayer'),
                  initialValue: _people.contains(_selectedPayer)
                      ? _selectedPayer
                      : _people.first,
                  decoration: const InputDecoration(
                    labelText: 'คนจ่ายเงินสำรอง',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _people
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedPayer = v);
                  },
                ),
                const SizedBox(height: 8),
                Text('คนที่ร่วมหารรายการนี้:', style: theme.textTheme.labelLarge),
                Wrap(
                  spacing: 6,
                  children: _people
                      .map(
                        (p) => FilterChip(
                          label: Text(p),
                          selected: _selectedSharers.contains(p),
                          onSelected: (sel) => setState(() {
                            if (sel) {
                              _selectedSharers.add(p);
                            } else {
                              _selectedSharers.remove(p);
                            }
                          }),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('เพิ่มรายการ'),
                ),
                if (_items.isNotEmpty) ...[
                  const Divider(height: 18),
                  for (var i = 0; i < _items.length; i++)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${_items[i].title} (${_items[i].price.toStringAsFixed(3)} บาท)',
                      ),
                      subtitle: Text(
                        'จ่ายโดย: ${_items[i].paidBy} • หาร: ${_items[i].sharedBy.join(', ')}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () => setState(() {
                          _items.removeAt(i);
                          _result = null;
                        }),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _scCtrl,
                        label: 'Service (%)',
                        suffixText: '%',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SafeNumberField(
                        controller: _vatCtrl,
                        label: 'VAT (%)',
                        suffixText: '%',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SafeNumberField(
                        controller: _deliveryCtrl,
                        label: 'ค่าส่ง (บาท)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey('deliv_${_people.join('|')}_$_deliveryPayer'),
                  initialValue: _people.contains(_deliveryPayer)
                      ? _deliveryPayer
                      : _people.first,
                  decoration: const InputDecoration(
                    labelText: 'ผู้จ่ายค่าส่ง',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: _people
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _deliveryPayer = v);
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _calculate,
                  icon: const Icon(Icons.groups),
                  label: const Text('คำนวณหารบิลและลดรอบโอนเงิน'),
                ),
              ],
            ),
          ),
        ),
        if (_result != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('สรุปการโอนเงิน', style: theme.textTheme.titleMedium),
                      Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'ส่งยอดรวมไป M',
                            icon: const Icon(Icons.memory),
                            onPressed: () => widget.onSendToMemory(
                              _result!.grandTotal.toStringAsFixed(3),
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _copySummary,
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('คัดลอกส่งแชต'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(_result!.buildThaiChatSummary()),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
