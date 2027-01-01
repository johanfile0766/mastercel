import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../../engines/tax_margin_engine.dart';
import '../../widgets/shared_widgets.dart';

class TaxMarginScreen extends StatefulWidget {
  final String memoryValue;
  final ValueChanged<String> onSendToMemory;

  const TaxMarginScreen({
    super.key,
    required this.memoryValue,
    required this.onSendToMemory,
  });

  @override
  State<TaxMarginScreen> createState() => _TaxMarginScreenState();
}

class _TaxMarginScreenState extends State<TaxMarginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Tab 1: VAT & WHT
  final _amountCtrl = TextEditingController(text: '10000');
  final _whtCustomCtrl = TextEditingController(text: '3');
  bool _includesVat = false;
  int _whtRate = 3;
  VatWhtResult? _vatResult;
  String? _vatError;

  // Tab 2: Markup vs Margin & Platform Break-even
  final _costCtrl = TextEditingController(text: '200');
  final _sellCtrl = TextEditingController(text: '300');
  MarginMarkupResult? _marginResult;
  String? _marginError;

  final _shipCtrl = TextEditingController(text: '35');
  final _fixedCostCtrl = TextEditingController(text: '0');
  final _feeCtrl = TextEditingController(text: '12');
  final _payFeeCtrl = TextEditingController(text: '3');
  final _targetMarginCtrl = TextEditingController(text: '20');
  PlatformBreakEvenResult? _beResult;
  String? _beError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _amountCtrl.dispose();
    _whtCustomCtrl.dispose();
    _costCtrl.dispose();
    _sellCtrl.dispose();
    _shipCtrl.dispose();
    _fixedCostCtrl.dispose();
    _feeCtrl.dispose();
    _payFeeCtrl.dispose();
    _targetMarginCtrl.dispose();
    super.dispose();
  }

  Decimal _parseDec(String raw, String field) {
    final v = Decimal.tryParse(raw.trim().replaceAll(',', ''));
    if (v == null) throw ArgumentError('กรุณากรอก $field ให้ถูกต้อง');
    return v;
  }

  void _calcVatWht() {
    setState(() {
      _vatError = null;
      _vatResult = null;
    });
    try {
      final whtDec = _parseDec(_whtCustomCtrl.text, 'อัตราหัก ณ ที่จ่าย (%)');
      final res = TaxMarginEngine.calculateVatAndWht(
        amount: _parseDec(_amountCtrl.text, 'จำนวนเงิน'),
        amountIncludesVat: _includesVat,
        whtRatePercent: whtDec,
      );
      setState(() => _vatResult = res);
    } on ArgumentError catch (e) {
      setState(() => _vatError = e.message.toString());
    }
  }

  void _calcMargin() {
    setState(() {
      _marginError = null;
      _marginResult = null;
    });
    try {
      final res = TaxMarginEngine.calculateMarkupAndMargin(
        cost: _parseDec(_costCtrl.text, 'ต้นทุน'),
        sellingPrice: _parseDec(_sellCtrl.text, 'ราคาขาย'),
      );
      setState(() => _marginResult = res);
    } on ArgumentError catch (e) {
      setState(() => _marginError = e.message.toString());
    }
  }

  void _calcBreakEven() {
    setState(() {
      _beError = null;
      _beResult = null;
    });
    try {
      final res = TaxMarginEngine.calculatePlatformBreakEven(
        productCost: _parseDec(_costCtrl.text, 'ต้นทุนสินค้า'),
        shippingCost: _parseDec(_shipCtrl.text, 'ค่าส่ง'),
        fixedCost: _parseDec(_fixedCostCtrl.text, 'ต้นทุนคงที่'),
        platformFeePercent: _parseDec(_feeCtrl.text, 'ค่าธรรมเนียมแพลตฟอร์ม %'),
        paymentFeePercent: _parseDec(_payFeeCtrl.text, 'ค่าธรรมเนียมชำระเงิน %'),
        targetMarginPercent: _parseDec(_targetMarginCtrl.text, 'กำไรเป้าหมาย %'),
      );
      setState(() => _beResult = res);
    } on ArgumentError catch (e) {
      setState(() => _beError = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'VAT 7% & หัก ณ ที่จ่าย'),
            Tab(text: 'Markup/Margin & จุดคุ้มทุน'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildVatWhtTab(context),
              _buildMarginBreakEvenTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVatWhtTab(BuildContext context) {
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
                SafeNumberField(
                  controller: _amountCtrl,
                  label: 'จำนวนเงิน (บาท)',
                  onPasteMemory: () => _amountCtrl.text = widget.memoryValue,
                ),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('ยังไม่รวม VAT')),
                    ButtonSegment(value: true, label: Text('รวม VAT 7% แล้ว')),
                  ],
                  selected: {_includesVat},
                  onSelectionChanged: (s) => setState(() {
                    _includesVat = s.first;
                    _vatResult = null;
                  }),
                ),
                const SizedBox(height: 12),
                Text('หัก ณ ที่จ่าย (WHT)', style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [0, 1, 2, 3, 5]
                      .map(
                        (r) => ChoiceChip(
                          label: Text('$r%'),
                          selected: _whtRate == r,
                          onSelected: (_) => setState(() {
                            _whtRate = r;
                            _whtCustomCtrl.text = '$r';
                            _vatResult = null;
                          }),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                SafeNumberField(
                  controller: _whtCustomCtrl,
                  label: 'อัตราหัก ณ ที่จ่ายกำหนดเอง (%)',
                  suffixText: '%',
                  onChanged: (_) => setState(() => _vatResult = null),
                ),
                if (_vatError != null) ...[
                  const SizedBox(height: 8),
                  Text(_vatError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _calcVatWht,
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('คำนวณภาษี (Decimal)'),
                ),
              ],
            ),
          ),
        ),
        if (_vatResult != null) ...[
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
                      Text('สรุปยอดภาษีไทย', style: theme.textTheme.titleMedium),
                      IconButton(
                        tooltip: 'ส่งยอดรับสุทธิไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(
                          _vatResult!.netCashReceived.toStringAsFixed(3),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'ฐานภาษีก่อน VAT: ${_vatResult!.netBeforeVat.toStringAsFixed(3)} บาท',
                  ),
                  Text(
                    'VAT 7%: ${_vatResult!.vatAmount.toStringAsFixed(3)} บาท',
                  ),
                  Text(
                    'ยอดรวม VAT: ${_vatResult!.grossWithVat.toStringAsFixed(3)} บาท',
                  ),
                  Text(
                    'หัก ณ ที่จ่าย (${_whtCustomCtrl.text.trim()}% จากฐานก่อน VAT): ${_vatResult!.whtAmount.toStringAsFixed(3)} บาท',
                  ),
                  const Divider(),
                  Text(
                    'ยอดเงินสุทธิที่รับ/จ่ายจริง: ${_vatResult!.netCashReceived.toStringAsFixed(3)} บาท',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMarginBreakEvenTab(BuildContext context) {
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
                Text('เทียบ Markup vs Margin',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _costCtrl,
                        label: 'ต้นทุนสินค้า (บาท)',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _sellCtrl,
                        label: 'ราคาขาย (บาท)',
                      ),
                    ),
                  ],
                ),
                if (_marginError != null) ...[
                  const SizedBox(height: 8),
                  Text(_marginError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 10),
                FilledButton.tonal(
                  onPressed: _calcMargin,
                  child: const Text('คำนวณ Markup & Margin'),
                ),
                if (_marginResult != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'กำไร: ${_marginResult!.profit.toStringAsFixed(3)} บาท',
                  ),
                  Text(
                    'Markup (% ของต้นทุน): ${_marginResult!.markupPercent.toStringAsFixed(3)}%',
                  ),
                  Text(
                    'Margin (% ของราคาขาย): ${_marginResult!.marginPercent.toStringAsFixed(3)}%',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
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
                Text('จุดคุ้มทุนแพลตฟอร์ม (Shopee/Lazada/TikTok)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _shipCtrl,
                        label: 'ค่าส่ง/แพ็ก (บาท)',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _fixedCostCtrl,
                        label: 'ต้นทุนคงที่ (บาท)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _feeCtrl,
                        label: 'ค่าธรรมเนียมแพลตฟอร์ม (%)',
                        suffixText: '%',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _payFeeCtrl,
                        label: 'ค่าธรรมเนียมชำระเงิน (%)',
                        suffixText: '%',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _targetMarginCtrl,
                  label: 'กำไรสุทธิเป้าหมาย (% ของราคาขาย)',
                  suffixText: '%',
                ),
                if (_beError != null) ...[
                  const SizedBox(height: 8),
                  Text(_beError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _calcBreakEven,
                  icon: const Icon(Icons.price_check),
                  label: const Text('คำนวณราคาขายคุ้มทุน'),
                ),
                if (_beResult != null) ...[
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ราคาขายคุ้มทุน (กำไร 0): ${_beResult!.breakEvenPrice.toStringAsFixed(3)} บาท',
                            ),
                            Text(
                              'ราคาขายตามเป้า Margin: ${_beResult!.targetSellingPrice.toStringAsFixed(3)} บาท',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'ค่าธรรมเนียมแพลตฟอร์ม: ${_beResult!.platformFeeAtTarget.toStringAsFixed(3)} บาท',
                            ),
                            Text(
                              'กำไรสุทธิต่อชิ้น: ${_beResult!.netProfitAtTarget.toStringAsFixed(3)} บาท',
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'ส่งราคาขายไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(
                          _beResult!.targetSellingPrice.toStringAsFixed(3),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
