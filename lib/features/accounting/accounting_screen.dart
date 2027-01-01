import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../../engines/accounting_engine.dart';
import '../../services/ocr_number_scanner.dart';
import '../../widgets/shared_widgets.dart';

class AccountingScreen extends StatefulWidget {
  final String memoryValue;
  final ValueChanged<String> onSendToMemory;

  const AccountingScreen({
    super.key,
    required this.memoryValue,
    required this.onSendToMemory,
  });

  @override
  State<AccountingScreen> createState() => _AccountingScreenState();
}

class _AccountingScreenState extends State<AccountingScreen> {
  final _engine = AccountingEngine(scale: 3);
  final _aCtrl = TextEditingController();
  final _bCtrl = TextEditingController();
  final _taxCtrl = TextEditingController(text: '7');

  String _output = '0.000';
  String? _detail;
  String? _error;

  @override
  void dispose() {
    _aCtrl.dispose();
    _bCtrl.dispose();
    _taxCtrl.dispose();
    super.dispose();
  }

  Decimal _parseDec(String raw, String field) {
    final v = Decimal.tryParse(raw.trim().replaceAll(',', ''));
    if (v == null) {
      throw ArgumentError('กรุณากรอก $field เป็นตัวเลขที่ถูกต้อง');
    }
    return v;
  }

  void _syncTaxRate() {
    final rate = Decimal.tryParse(_taxCtrl.text.trim());
    if (rate == null || rate < Decimal.zero) {
      throw ArgumentError('อัตราภาษีต้องไม่ติดลบ');
    }
    _engine.taxRatePercent = rate;
  }

  Future<void> _scanInto(TextEditingController target) async {
    final scanned = await OcrNumberScanner.showNumberScannerModal(context);
    if (scanned != null && mounted) {
      setState(() => target.text = scanned);
    }
  }

  void _run(void Function() action) {
    setState(() {
      _error = null;
      _detail = null;
    });
    try {
      action();
    } on ArgumentError catch (e) {
      setState(() => _error = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text('ความละเอียดทศนิยม:',
                        style: theme.textTheme.labelLarge),
                    const SizedBox(width: 12),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 2, label: Text('2')),
                        ButtonSegment(value: 3, label: Text('3')),
                        ButtonSegment(value: 4, label: Text('4')),
                      ],
                      selected: {_engine.scale},
                      onSelectionChanged: (s) => setState(() {
                        _engine.scale = s.first;
                        if (_engine.lastResult != null) {
                          _output = _engine.format(_engine.lastResult!);
                        }
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _output,
                  textAlign: TextAlign.right,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_detail != null)
                  Text(
                    _detail!,
                    textAlign: TextAlign.right,
                    style: TextStyle(color: theme.colorScheme.tertiary),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Chip(
                      label: Text('GT: ${_engine.format(_engine.grandTotal)}'),
                    ),
                    Chip(
                      label: Text('Mem: ${_engine.format(_engine.memory)}'),
                    ),
                    TextButton.icon(
                      onPressed: () => widget.onSendToMemory(_output),
                      icon: const Icon(Icons.memory, size: 16),
                      label: const Text('ส่งไป Global M'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SafeNumberField(
                  controller: _aCtrl,
                  label: 'จำนวนหลัก A (ยอดเงิน/ต้นทุน)',
                  allowNegative: true,
                  onPasteMemory: () => _aCtrl.text = widget.memoryValue,
                  onScanNumber: () => _scanInto(_aCtrl),
                ),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _bCtrl,
                  label: 'จำนวนรอง B / อัตรา MU (%)',
                  allowNegative: true,
                  onScanNumber: () => _scanInto(_bCtrl),
                ),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _taxCtrl,
                  label: 'อัตราภาษี TAX (%)',
                  suffixText: '%',
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonal(
                      onPressed: () => _run(() {
                        final res = _engine.add(
                          _parseDec(_aCtrl.text, 'A'),
                          _parseDec(_bCtrl.text, 'B'),
                        );
                        setState(() => _output = _engine.format(res));
                      }),
                      child: const Text('A + B'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => _run(() {
                        final res = _engine.subtract(
                          _parseDec(_aCtrl.text, 'A'),
                          _parseDec(_bCtrl.text, 'B'),
                        );
                        setState(() => _output = _engine.format(res));
                      }),
                      child: const Text('A − B'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => _run(() {
                        final res = _engine.multiply(
                          _parseDec(_aCtrl.text, 'A'),
                          _parseDec(_bCtrl.text, 'B'),
                        );
                        setState(() => _output = _engine.format(res));
                      }),
                      child: const Text('A × B'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => _run(() {
                        final res = _engine.divide(
                          _parseDec(_aCtrl.text, 'A'),
                          _parseDec(_bCtrl.text, 'B'),
                        );
                        setState(() => _output = _engine.format(res));
                      }),
                      child: const Text('A ÷ B'),
                    ),
                    FilledButton(
                      onPressed: () => _run(() {
                        final cost = _parseDec(_aCtrl.text, 'ต้นทุน A');
                        final mu = _parseDec(_bCtrl.text, 'MU % (B)');
                        final price = _engine.markUp(cost, mu);
                        setState(() {
                          _output = _engine.format(price);
                          _detail = 'ราคาขาย MU $mu% = $_output บาท';
                        });
                      }),
                      child: const Text('MU%'),
                    ),
                    FilledButton(
                      onPressed: () => _run(() {
                        _syncTaxRate();
                        final net = _parseDec(_aCtrl.text, 'A');
                        final gross = _engine.taxPlus(net);
                        final vat = gross - net;
                        setState(() {
                          _output = _engine.format(gross);
                          _detail = 'ภาษี = ${_engine.format(vat)} บาท';
                        });
                      }),
                      child: const Text('TAX+'),
                    ),
                    FilledButton(
                      onPressed: () => _run(() {
                        _syncTaxRate();
                        final gross = _parseDec(_aCtrl.text, 'A');
                        final net = _engine.taxMinus(gross);
                        final vat = gross - net;
                        setState(() {
                          _output = _engine.format(net);
                          _detail = 'ถอดภาษี = ${_engine.format(vat)} บาท';
                        });
                      }),
                      child: const Text('TAX−'),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _run(() {
                        _engine.memoryAdd(_parseDec(_output, 'ผลลัพธ์'));
                        setState(() {});
                      }),
                      child: const Text('M+'),
                    ),
                    OutlinedButton(
                      onPressed: () => _run(() {
                        _engine.memorySubtract(_parseDec(_output, 'ผลลัพธ์'));
                        setState(() {});
                      }),
                      child: const Text('M−'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _output = _engine.format(_engine.memoryRecall());
                        _aCtrl.text = _output;
                      }),
                      child: const Text('MRC'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _engine.memoryClear();
                      }),
                      child: const Text('MC'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _output = _engine.format(_engine.grandTotal);
                        _aCtrl.text = _output;
                      }),
                      child: const Text('GT'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _engine.clearGrandTotal();
                      }),
                      child: const Text('ล้าง GT'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
