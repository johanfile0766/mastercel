import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../../engines/trading_ev_engine.dart';
import '../../widgets/shared_widgets.dart';

class _TrancheRowCtrl {
  final TextEditingController price;
  final TextEditingController qty;

  _TrancheRowCtrl(String p, String q)
      : price = TextEditingController(text: p),
        qty = TextEditingController(text: q);

  void dispose() {
    price.dispose();
    qty.dispose();
  }
}

class TradingEvScreen extends StatefulWidget {
  final String memoryValue;
  final ValueChanged<String> onSendToMemory;

  const TradingEvScreen({
    super.key,
    required this.memoryValue,
    required this.onSendToMemory,
  });

  @override
  State<TradingEvScreen> createState() => _TradingEvScreenState();
}

class _TradingEvScreenState extends State<TradingEvScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // DCA Tab
  final List<_TrancheRowCtrl> _tranches = [
    _TrancheRowCtrl('100', '2'),
    _TrancheRowCtrl('90', '3'),
  ];
  final _entryFeeCtrl = TextEditingController(text: '0.1');
  final _exitFeeCtrl = TextEditingController(text: '0.1');
  DcaSummary? _dcaResult;
  String? _dcaError;

  // EV & Risk Tab
  final _winRateCtrl = TextEditingController(text: '45');
  final _rewardCtrl = TextEditingController(text: '300');
  final _riskCtrl = TextEditingController(text: '100');
  final _maxRiskCtrl = TextEditingController(text: '1000');
  final _entryCtrl = TextEditingController(text: '100');
  final _stopCtrl = TextEditingController(text: '95');
  final _levCtrl = TextEditingController(text: '5');
  final _mmrCtrl = TextEditingController(text: '0.5');
  bool _isLong = true;
  EvPositionResult? _evResult;
  String? _evError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    for (final t in _tranches) {
      t.dispose();
    }
    _entryFeeCtrl.dispose();
    _exitFeeCtrl.dispose();
    _winRateCtrl.dispose();
    _rewardCtrl.dispose();
    _riskCtrl.dispose();
    _maxRiskCtrl.dispose();
    _entryCtrl.dispose();
    _stopCtrl.dispose();
    _levCtrl.dispose();
    _mmrCtrl.dispose();
    super.dispose();
  }

  Decimal _parseDec(String raw, String field) {
    final v = Decimal.tryParse(raw.trim().replaceAll(',', ''));
    if (v == null) throw ArgumentError('กรุณากรอก $field เป็นตัวเลข');
    return v;
  }

  void _calcDca() {
    setState(() {
      _dcaError = null;
      _dcaResult = null;
    });
    try {
      final list = <DcaTranche>[];
      for (var i = 0; i < _tranches.length; i++) {
        list.add(
          DcaTranche(
            price: _parseDec(_tranches[i].price.text, 'ราคาไม้ ${i + 1}'),
            quantity: _parseDec(_tranches[i].qty.text, 'จำนวนไม้ ${i + 1}'),
          ),
        );
      }
      final res = TradingEvEngine.calculateDca(
        tranches: list,
        entryFeePercent: _parseDec(_entryFeeCtrl.text, 'ค่าธรรมเนียมเข้า'),
        exitFeePercent: _parseDec(_exitFeeCtrl.text, 'ค่าธรรมเนียมออก'),
      );
      setState(() => _dcaResult = res);
    } on ArgumentError catch (e) {
      setState(() => _dcaError = e.message.toString());
    }
  }

  void _calcEv() {
    setState(() {
      _evError = null;
      _evResult = null;
    });
    try {
      final res = TradingEvEngine.calculateEvAndRisk(
        winRatePercent: _parseDec(_winRateCtrl.text, 'Win Rate'),
        rewardAmount: _parseDec(_rewardCtrl.text, 'Reward'),
        riskAmount: _parseDec(_riskCtrl.text, 'Risk'),
        maxAccountRisk: _parseDec(_maxRiskCtrl.text, 'Max Risk'),
        entryPrice: _parseDec(_entryCtrl.text, 'Entry Price'),
        stopLossPrice: _parseDec(_stopCtrl.text, 'Stop Loss'),
        leverage: _parseDec(_levCtrl.text, 'Leverage'),
        maintenanceMarginPercent: _parseDec(_mmrCtrl.text, 'MMR %'),
        isLong: _isLong,
      );
      setState(() => _evResult = res);
    } on ArgumentError catch (e) {
      setState(() => _evError = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'DCA เฉลี่ย & Break-even'),
            Tab(text: 'EV / Position Size / Liq'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildDcaTab(context),
              _buildEvTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDcaTab(BuildContext context) {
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('ไม้ DCA (${_tranches.length} ไม้)',
                        style: theme.textTheme.titleMedium),
                    TextButton.icon(
                      onPressed: () => setState(
                        () => _tranches.add(_TrancheRowCtrl('', '')),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('เพิ่มไม้'),
                    ),
                  ],
                ),
                for (var i = 0; i < _tranches.length; i++) ...[
                  Row(
                    children: [
                      Expanded(
                        child: SafeNumberField(
                          controller: _tranches[i].price,
                          label: 'ราคาไม้ ${i + 1}',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SafeNumberField(
                          controller: _tranches[i].qty,
                          label: 'จำนวนไม้ ${i + 1}',
                        ),
                      ),
                      if (_tranches.length > 1)
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () => setState(() {
                            _tranches[i].dispose();
                            _tranches.removeAt(i);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _entryFeeCtrl,
                        label: 'ค่าธรรมเนียมเข้า (%)',
                        suffixText: '%',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _exitFeeCtrl,
                        label: 'ค่าธรรมเนียมออก (%)',
                        suffixText: '%',
                      ),
                    ),
                  ],
                ),
                if (_dcaError != null) ...[
                  const SizedBox(height: 8),
                  Text(_dcaError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _calcDca,
                  icon: const Icon(Icons.candlestick_chart),
                  label: const Text('คำนวณต้นทุนเฉลี่ย DCA'),
                ),
              ],
            ),
          ),
        ),
        if (_dcaResult != null) ...[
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
                      Text('ผลลัพธ์ DCA (ทศนิยม 3 ตำแหน่ง)',
                          style: theme.textTheme.titleMedium),
                      IconButton(
                        tooltip: 'ส่งราคาเฉลี่ยไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(
                          _dcaResult!.weightedAverageEntry.toStringAsFixed(3),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'จำนวนรวม: ${_dcaResult!.totalQuantity.toStringAsFixed(3)} หน่วย',
                  ),
                  Text(
                    'มูลค่ารวม: ${_dcaResult!.totalNotional.toStringAsFixed(3)}',
                  ),
                  Text(
                    'ราคาเฉลี่ยถ่วงน้ำหนัก: ${_dcaResult!.weightedAverageEntry.toStringAsFixed(3)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'ค่าธรรมเนียมขาเข้า: ${_dcaResult!.entryFeeAmount.toStringAsFixed(3)}',
                  ),
                  const Divider(),
                  Text(
                    'Break-even สุทธิ (Long): ${_dcaResult!.feeAdjustedBreakEvenLong.toStringAsFixed(3)}',
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                  Text(
                    'Break-even สุทธิ (Short): ${_dcaResult!.feeAdjustedBreakEvenShort.toStringAsFixed(3)}',
                    style: TextStyle(color: theme.colorScheme.tertiary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEvTab(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Long')),
            ButtonSegment(value: false, label: Text('Short')),
          ],
          selected: {_isLong},
          onSelectionChanged: (s) => setState(() {
            _isLong = s.first;
            _evResult = null;
            _evError = null;
          }),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _winRateCtrl,
                        label: 'Win Rate (%)',
                        suffixText: '%',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _rewardCtrl,
                        label: 'Reward',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _riskCtrl,
                        label: 'Risk',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _maxRiskCtrl,
                  label: 'ความเสี่ยงสูงสุดที่ยอมรับได้ต่อไม้ (Max Risk)',
                  onPasteMemory: () => _maxRiskCtrl.text = widget.memoryValue,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _entryCtrl,
                        label: 'Entry Price',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _stopCtrl,
                        label: 'Stop Loss',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _levCtrl,
                        label: 'Leverage (x)',
                        suffixText: 'x',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _mmrCtrl,
                        label: 'MMR (%)',
                        suffixText: '%',
                      ),
                    ),
                  ],
                ),
                if (_evError != null) ...[
                  const SizedBox(height: 8),
                  Text(_evError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _calcEv,
                  icon: const Icon(Icons.analytics),
                  label: const Text('คำนวณ EV & Position Size'),
                ),
              ],
            ),
          ),
        ),
        if (_evResult != null) ...[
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
                      Text('ผลวิเคราะห์เชิงคณิตศาสตร์',
                          style: theme.textTheme.titleMedium),
                      IconButton(
                        tooltip: 'ส่ง EV ไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(
                          _evResult!.expectedValue.toStringAsFixed(3),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Expected Value (EV): ${_evResult!.expectedValue.toStringAsFixed(3)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _evResult!.expectedValue >= Decimal.zero
                          ? Colors.greenAccent
                          : theme.colorScheme.error,
                    ),
                  ),
                  Text(
                    'Risk : Reward = 1 : ${_evResult!.riskRewardRatio.toStringAsFixed(3)} '
                    '(Win Rate คุ้มทุน ${_evResult!.breakevenWinRatePercent.toStringAsFixed(3)}%)',
                  ),
                  const Divider(),
                  Text(
                    'ขนาดสัญญา (Position Size): ${_evResult!.positionSizeUnits.toStringAsFixed(3)} หน่วย',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'มูลค่า Position (Notional): ${_evResult!.notionalValue.toStringAsFixed(3)}',
                  ),
                  Text(
                    'ราคา Liquidation โดยประมาณ (${_isLong ? 'Long' : 'Short'}): '
                    '${_evResult!.estimatedLiquidationPrice.toStringAsFixed(3)}',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
