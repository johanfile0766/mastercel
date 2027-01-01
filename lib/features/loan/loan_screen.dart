import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../engines/loan_engine.dart';
import '../../widgets/shared_widgets.dart';

class LoanScreen extends StatefulWidget {
  final String memoryValue;
  final ValueChanged<String> onSendToMemory;

  const LoanScreen({
    super.key,
    required this.memoryValue,
    required this.onSendToMemory,
  });

  @override
  State<LoanScreen> createState() => _LoanScreenState();
}

class _LoanScreenState extends State<LoanScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Converter tab
  final _convRateCtrl = TextEditingController(text: '3.5');
  final _convMonthsCtrl = TextEditingController(text: '60');
  bool _flatToEffective = true;
  String? _convResult;
  String? _convError;

  // Amortization & Early Payoff tab
  final _principalCtrl = TextEditingController(text: '500000');
  final _effRateCtrl = TextEditingController(text: '6.5');
  final _monthsCtrl = TextEditingController(text: '60');
  final _extraCtrl = TextEditingController(text: '2000');
  EarlyPayoffResult? _payoffResult;
  String? _loanError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _convRateCtrl.dispose();
    _convMonthsCtrl.dispose();
    _principalCtrl.dispose();
    _effRateCtrl.dispose();
    _monthsCtrl.dispose();
    _extraCtrl.dispose();
    super.dispose();
  }

  void _convertRate() {
    setState(() {
      _convError = null;
      _convResult = null;
    });
    try {
      final rate = double.tryParse(_convRateCtrl.text.trim());
      final months = int.tryParse(_convMonthsCtrl.text.trim());
      if (rate == null || months == null) {
        throw ArgumentError('กรุณากรอกอัตราดอกเบี้ยและจำนวนงวดให้ถูกต้อง');
      }
      final res = _flatToEffective
          ? LoanEngine.flatToEffectiveAnnualRate(
              flatAnnualPercent: rate,
              months: months,
            )
          : LoanEngine.effectiveToFlatAnnualRate(
              effectiveAnnualPercent: rate,
              months: months,
            );
      setState(() => _convResult = res.toStringAsFixed(3));
    } on ArgumentError catch (e) {
      setState(() => _convError = e.message.toString());
    }
  }

  void _calcLoan() {
    setState(() {
      _loanError = null;
      _payoffResult = null;
    });
    try {
      final principal =
          Decimal.tryParse(_principalCtrl.text.trim().replaceAll(',', ''));
      final rate = double.tryParse(_effRateCtrl.text.trim());
      final months = int.tryParse(_monthsCtrl.text.trim());
      final extraRaw = _extraCtrl.text.trim().replaceAll(',', '');
      final extra = Decimal.tryParse(extraRaw.isEmpty ? '0' : extraRaw);
      if (principal == null || rate == null || months == null || extra == null) {
        throw ArgumentError('กรุณากรอกข้อมูลสินเชื่อให้ครบและถูกต้อง');
      }
      final res = LoanEngine.calculateEarlyPayoff(
        principal: principal,
        effectiveAnnualPercent: rate,
        months: months,
        extraMonthlyPayment: extra,
      );
      setState(() => _payoffResult = res);
    } on ArgumentError catch (e) {
      setState(() => _loanError = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'ตารางผ่อน & โปะหนี้'),
            Tab(text: 'แปลง Flat ↔ Effective'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildAmortizationTab(context),
              _buildConverterTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConverterTab(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Flat → Effective')),
            ButtonSegment(value: false, label: Text('Effective → Flat')),
          ],
          selected: {_flatToEffective},
          onSelectionChanged: (s) => setState(() {
            _flatToEffective = s.first;
            _convResult = null;
            _convError = null;
          }),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SafeNumberField(
                  controller: _convRateCtrl,
                  label: _flatToEffective
                      ? 'ดอกเบี้ยคงที่ Flat Rate (%/ปี)'
                      : 'ดอกเบี้ยลดต้นลดดอก Effective Rate (%/ปี)',
                  suffixText: '%',
                ),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _convMonthsCtrl,
                  label: 'จำนวนงวด (เดือน)',
                  allowDecimal: false,
                ),
                if (_convError != null) ...[
                  const SizedBox(height: 8),
                  Text(_convError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _convertRate,
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('แปลงอัตราดอกเบี้ย'),
                ),
                if (_convResult != null) ...[
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _flatToEffective
                              ? 'Effective Rate ≈ $_convResult% ต่อปี'
                              : 'Flat Rate ≈ $_convResult% ต่อปี',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'ส่งไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(_convResult!),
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

  Widget _buildAmortizationTab(BuildContext context) {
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
                  controller: _principalCtrl,
                  label: 'เงินต้น (บาท)',
                  onPasteMemory: () => _principalCtrl.text = widget.memoryValue,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _effRateCtrl,
                        label: 'ดอกเบี้ยลดต้นลดดอก (%/ปี)',
                        suffixText: '%',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _monthsCtrl,
                        label: 'จำนวนงวด (เดือน)',
                        allowDecimal: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _extraCtrl,
                  label: 'โปะเพิ่มต่อเดือน (บาท, 0 = ไม่โปะ)',
                ),
                if (_loanError != null) ...[
                  const SizedBox(height: 8),
                  Text(_loanError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _calcLoan,
                  icon: const Icon(Icons.calculate),
                  label: const Text('คำนวณตารางผ่อนและยอดโปะ'),
                ),
              ],
            ),
          ),
        ),
        if (_payoffResult != null) ...[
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
                      Text('สรุปสินเชื่อ (ทศนิยม 3 ตำแหน่ง)',
                          style: theme.textTheme.titleMedium),
                      IconButton(
                        tooltip: 'ส่งค่างวดไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(
                          _payoffResult!.baseLoan.monthlyPayment
                              .toStringAsFixed(3),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'ค่างวดปกติ: ${_payoffResult!.baseLoan.monthlyPayment.toStringAsFixed(3)} บาท/เดือน',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'ดอกเบี้ยรวม (ไม่โปะ): ${_payoffResult!.baseLoan.totalInterest.toStringAsFixed(3)} บาท (${_payoffResult!.baseLoan.months} งวด)',
                  ),
                  Text(
                    'ดอกเบี้ยรวม (โปะเพิ่ม): ${_payoffResult!.acceleratedLoan.totalInterest.toStringAsFixed(3)} บาท (${_payoffResult!.acceleratedLoan.months} งวด)',
                  ),
                  const Divider(),
                  Text(
                    'ประหยัดดอกเบี้ยได้: ${_payoffResult!.interestSaved.toStringAsFixed(3)} บาท '
                    '(หมดไวขึ้น ${_payoffResult!.monthsSaved} เดือน)',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildBalanceComparisonChart(context, _payoffResult!),
          const SizedBox(height: 12),
          Card(
            child: ExpansionTile(
              title: Text(
                _payoffResult!.acceleratedLoan.schedule.length > 120
                    ? 'ตารางผ่อนรายเดือน (แสดง 120 จาก ${_payoffResult!.acceleratedLoan.schedule.length} งวด)'
                    : 'ตารางผ่อนรายเดือน (${_payoffResult!.acceleratedLoan.schedule.length} งวด)',
              ),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('งวด')),
                      DataColumn(label: Text('จ่ายรวม')),
                      DataColumn(label: Text('ตัดต้น')),
                      DataColumn(label: Text('ดอกเบี้ย')),
                      DataColumn(label: Text('คงเหลือ')),
                    ],
                    rows: _payoffResult!.acceleratedLoan.schedule
                        .take(120)
                        .map(
                          (row) => DataRow(
                            cells: [
                              DataCell(Text('${row.month}')),
                              DataCell(Text(row.payment.toStringAsFixed(3))),
                              DataCell(
                                  Text(row.principalPaid.toStringAsFixed(3))),
                              DataCell(
                                  Text(row.interestPaid.toStringAsFixed(3))),
                              DataCell(Text(
                                  row.remainingBalance.toStringAsFixed(3))),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBalanceComparisonChart(
    BuildContext context,
    EarlyPayoffResult result,
  ) {
    final theme = Theme.of(context);
    final baseSchedule = result.baseLoan.schedule;
    final accelSchedule = result.acceleratedLoan.schedule;
    final principalDouble = baseSchedule.isNotEmpty
        ? (baseSchedule.first.remainingBalance +
                baseSchedule.first.principalPaid)
            .toDouble()
        : 100.0;

    final baseSpots = <FlSpot>[
      FlSpot(0, principalDouble),
      for (final r in baseSchedule)
        FlSpot(r.month.toDouble(), r.remainingBalance.toDouble()),
    ];
    final accelSpots = <FlSpot>[
      FlSpot(0, principalDouble),
      for (final r in accelSchedule)
        FlSpot(r.month.toDouble(), r.remainingBalance.toDouble()),
    ];

    final maxX = (baseSchedule.isNotEmpty ? baseSchedule.length : 1).toDouble();
    final maxY = principalDouble <= 0 ? 1.0 : principalDouble * 1.05;
    final xInterval = (maxX / 4).ceilToDouble().clamp(1.0, 120.0);
    final accelColor = theme.colorScheme.primary;
    const baseColor = Colors.orange;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'กราฟเทียบหนี้คงเหลือ: ไม่โปะ vs โปะเพิ่ม',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 14, height: 3, color: baseColor),
                    const SizedBox(width: 6),
                    Text('ไม่โปะ (${result.baseLoan.months} งวด)',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 14, height: 3, color: accelColor),
                    const SizedBox(width: 6),
                    Text('โปะเพิ่ม (${result.acceleratedLoan.months} งวด)',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 210,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: maxX,
                  minY: 0,
                  maxY: maxY,
                  gridData: const FlGridData(show: true),
                  borderData: FlBorderData(show: true),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      axisNameWidget: const Text('งวด (เดือน)',
                          style: TextStyle(fontSize: 11)),
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        interval: xInterval,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        getTitlesWidget: (v, meta) {
                          if (v >= 1000000) {
                            return Text('${(v / 1000000).toStringAsFixed(1)}M',
                                style: const TextStyle(fontSize: 10));
                          }
                          if (v >= 1000) {
                            return Text('${(v / 1000).toStringAsFixed(0)}k',
                                style: const TextStyle(fontSize: 10));
                          }
                          return Text(v.toStringAsFixed(0),
                              style: const TextStyle(fontSize: 10));
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: baseSpots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: baseColor,
                      barWidth: 2.5,
                      dashArray: const [6, 4],
                      dotData: const FlDotData(show: false),
                    ),
                    LineChartBarData(
                      spots: accelSpots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: accelColor,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: accelColor.withValues(alpha: 0.14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
