import 'package:flutter/material.dart';
import '../../engines/equation_solver_engine.dart';
import '../../widgets/shared_widgets.dart';

class EquationSolverScreen extends StatefulWidget {
  final ValueChanged<String> onSendToMemory;
  final ValueChanged<String> onOpenInGraphing;

  const EquationSolverScreen({
    super.key,
    required this.onSendToMemory,
    required this.onOpenInGraphing,
  });

  @override
  State<EquationSolverScreen> createState() => _EquationSolverScreenState();
}

class _EquationSolverScreenState extends State<EquationSolverScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Polynomial state (degree 1..4)
  int _polyDegree = 2;
  final _aCtrl = TextEditingController(text: '1');
  final _bCtrl = TextEditingController(text: '-5');
  final _cCtrl = TextEditingController(text: '6');
  final _dCtrl = TextEditingController(text: '0');
  final _eCtrl = TextEditingController(text: '0');
  PolynomialSolution? _polyResult;
  String? _polyError;

  // Linear system state (2x2 to 4x4)
  int _sysSize = 2;
  late List<List<TextEditingController>> _matACtrls;
  late List<TextEditingController> _vecBCtrls;
  LinearSystemSolution? _sysResult;
  String? _sysError;

  // Calculus (Brent Root + Simpson Integral)
  final _calcExprCtrl = TextEditingController(text: 'x^3 - x - 2');
  final _calcACtrl = TextEditingController(text: '1');
  final _calcBCtrl = TextEditingController(text: '2');
  String? _calcResult;
  String? _calcError;

  // Stats state
  final _statsXCtrl = TextEditingController(text: '1, 2, 3, 4, 5');
  final _statsYCtrl = TextEditingController(text: '2.1, 3.9, 6.2, 8.0, 9.8');
  StatsSummary? _statsResult;
  String? _statsError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _matACtrls = List.generate(
      4,
      (r) => List.generate(
        4,
        (c) => TextEditingController(text: r == c ? '1' : '0'),
      ),
    );
    _vecBCtrls = List.generate(4, (i) => TextEditingController(text: '1'));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _aCtrl.dispose();
    _bCtrl.dispose();
    _cCtrl.dispose();
    _dCtrl.dispose();
    _eCtrl.dispose();
    _calcExprCtrl.dispose();
    _calcACtrl.dispose();
    _calcBCtrl.dispose();
    for (final row in _matACtrls) {
      for (final c in row) {
        c.dispose();
      }
    }
    for (final c in _vecBCtrls) {
      c.dispose();
    }
    _statsXCtrl.dispose();
    _statsYCtrl.dispose();
    super.dispose();
  }

  double _parseDouble(String s, {String field = 'ค่า'}) {
    final v = double.tryParse(s.trim().replaceAll(',', ''));
    if (v == null || v.isNaN || v.isInfinite) {
      throw ArgumentError('กรุณากรอก $field เป็นตัวเลขที่ถูกต้อง');
    }
    return v;
  }

  void _solvePoly() {
    setState(() {
      _polyError = null;
      _polyResult = null;
    });
    try {
      final a = _parseDouble(_aCtrl.text, field: 'a');
      final b = _parseDouble(_bCtrl.text, field: 'b');
      final res = switch (_polyDegree) {
        1 => solveLinear(a, b),
        2 => solveQuadratic(a, b, _parseDouble(_cCtrl.text, field: 'c')),
        3 => solveCubic(
            a,
            b,
            _parseDouble(_cCtrl.text, field: 'c'),
            _parseDouble(_dCtrl.text, field: 'd'),
          ),
        _ => solveQuartic(
            a,
            b,
            _parseDouble(_cCtrl.text, field: 'c'),
            _parseDouble(_dCtrl.text, field: 'd'),
            _parseDouble(_eCtrl.text, field: 'e'),
          ),
      };
      setState(() => _polyResult = res);
    } on ArgumentError catch (e) {
      setState(() => _polyError = e.message.toString());
    }
  }

  void _solveSystem() {
    setState(() {
      _sysError = null;
      _sysResult = null;
    });
    try {
      final a = List.generate(
        _sysSize,
        (r) => List.generate(
          _sysSize,
          (c) => _parseDouble(_matACtrls[r][c].text, field: 'A[$r,$c]'),
        ),
      );
      final b = List.generate(
        _sysSize,
        (i) => _parseDouble(_vecBCtrls[i].text, field: 'b[$i]'),
      );
      setState(() => _sysResult = solveLinearSystem(a, b));
    } on ArgumentError catch (e) {
      setState(() => _sysError = e.message.toString());
    }
  }

  List<double> _parseList(String raw, String field) {
    final parts = raw
        .split(RegExp(r'[\s,;]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return [];
    final out = <double>[];
    for (final p in parts) {
      final v = double.tryParse(p);
      if (v == null || v.isNaN || v.isInfinite) {
        throw ArgumentError('ค่าใน $field ไม่ถูกต้อง: "$p"');
      }
      out.add(v);
    }
    return out;
  }

  void _calcStats() {
    setState(() {
      _statsError = null;
      _statsResult = null;
    });
    try {
      final ys = _parseList(_statsYCtrl.text, 'Y');
      final xs = _parseList(_statsXCtrl.text, 'X');
      final res = calculateStats(ys, xs: xs.isEmpty ? null : xs);
      setState(() => _statsResult = res);
    } on ArgumentError catch (e) {
      setState(() => _statsError = e.message.toString());
    }
  }

  void _runBrentRoot() {
    setState(() {
      _calcError = null;
      _calcResult = null;
    });
    try {
      final r = findNumericalRootBrent(
        expression: _calcExprCtrl.text,
        lowerBound: _parseDouble(_calcACtrl.text, field: 'a'),
        upperBound: _parseDouble(_calcBCtrl.text, field: 'b'),
      );
      setState(() => _calcResult = 'รากสมการ (Brent): x ≈ ${r.toStringAsFixed(6)}');
    } on ArgumentError catch (e) {
      setState(() => _calcError = e.message.toString());
    }
  }

  void _runSimpsonIntegral() {
    setState(() {
      _calcError = null;
      _calcResult = null;
    });
    try {
      final area = integrateSimpson(
        expression: _calcExprCtrl.text,
        lowerBound: _parseDouble(_calcACtrl.text, field: 'a'),
        upperBound: _parseDouble(_calcBCtrl.text, field: 'b'),
      );
      setState(() =>
          _calcResult = 'อินทิกรัลจำกัดเขต (Simpson): ∫ ≈ ${area.toStringAsFixed(6)}');
    } on ArgumentError catch (e) {
      setState(() => _calcError = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'พหุนาม (1–4)'),
            Tab(text: 'ระบบสมการ 2–4'),
            Tab(text: 'แคลคูลัส (Root/∫)'),
            Tab(text: 'สถิติ & Regression'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildPolyTab(context),
              _buildLinearSystemTab(context),
              _buildCalculusTab(context),
              _buildStatsTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPolyTab(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 1, label: Text('ดีกรี 1')),
            ButtonSegment(value: 2, label: Text('ดีกรี 2')),
            ButtonSegment(value: 3, label: Text('ดีกรี 3')),
            ButtonSegment(value: 4, label: Text('ดีกรี 4')),
          ],
          selected: {_polyDegree},
          onSelectionChanged: (s) => setState(() => _polyDegree = s.first),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _polyDegree == 1
                      ? 'ax + b = 0'
                      : _polyDegree == 2
                          ? 'ax² + bx + c = 0'
                          : _polyDegree == 3
                              ? 'ax³ + bx² + cx + d = 0'
                              : 'ax⁴ + bx³ + cx² + dx + e = 0',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _aCtrl,
                        label: 'a',
                        allowNegative: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SafeNumberField(
                        controller: _bCtrl,
                        label: 'b',
                        allowNegative: true,
                      ),
                    ),
                    if (_polyDegree >= 2) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: SafeNumberField(
                          controller: _cCtrl,
                          label: 'c',
                          allowNegative: true,
                        ),
                      ),
                    ],
                    if (_polyDegree >= 3) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: SafeNumberField(
                          controller: _dCtrl,
                          label: 'd',
                          allowNegative: true,
                        ),
                      ),
                    ],
                    if (_polyDegree >= 4) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: SafeNumberField(
                          controller: _eCtrl,
                          label: 'e',
                          allowNegative: true,
                        ),
                      ),
                    ],
                  ],
                ),
                if (_polyError != null) ...[
                  const SizedBox(height: 10),
                  Text(_polyError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _solvePoly,
                  icon: const Icon(Icons.calculate),
                  label: const Text('หาคำตอบสมการ'),
                ),
              ],
            ),
          ),
        ),
        if (_polyResult != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ผลลัพธ์ (รากสมการ)',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _polyResult!.roots.length; i++)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('x${i + 1} = ${_polyResult!.roots[i].format()}'),
                        if (_polyResult!.roots[i].isReal)
                          IconButton(
                            tooltip: 'ส่งค่าไป M',
                            icon: const Icon(Icons.memory, size: 18),
                            onPressed: () => widget.onSendToMemory(
                              _polyResult!.roots[i].real.toStringAsFixed(3),
                            ),
                          ),
                      ],
                    ),
                  if (_polyResult!.discriminant != null) ...[
                    const Divider(),
                    Text(
                      'Discriminant (Δ) = ${_polyResult!.discriminant!.toStringAsFixed(3)}',
                    ),
                  ],
                  if (_polyResult!.vertexX != null &&
                      _polyResult!.vertexY != null)
                    Text(
                      'จุดยอด (Vertex) = (${_polyResult!.vertexX!.toStringAsFixed(3)}, '
                      '${_polyResult!.vertexY!.toStringAsFixed(3)})',
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        widget.onOpenInGraphing(_polyResult!.graphExpression),
                    icon: const Icon(Icons.show_chart),
                    label: const Text('เปิดกราฟในโหมด 2D Graphing'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLinearSystemTab(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 2, label: Text('2×2')),
            ButtonSegment(value: 3, label: Text('3×3')),
            ButtonSegment(value: 4, label: Text('4×4')),
          ],
          selected: {_sysSize},
          onSelectionChanged: (s) => setState(() => _sysSize = s.first),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Ax = b (Gaussian Elimination + Partial Pivoting)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                for (var r = 0; r < _sysSize; r++) ...[
                  Row(
                    children: [
                      for (var c = 0; c < _sysSize; c++) ...[
                        Expanded(
                          child: SafeNumberField(
                            controller: _matACtrls[r][c],
                            label: 'a${r + 1}${c + 1}',
                            allowNegative: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      const Text('='),
                      const SizedBox(width: 6),
                      Expanded(
                        child: SafeNumberField(
                          controller: _vecBCtrls[r],
                          label: 'b${r + 1}',
                          allowNegative: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                if (_sysError != null) ...[
                  Text(_sysError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                  const SizedBox(height: 8),
                ],
                FilledButton.icon(
                  onPressed: _solveSystem,
                  icon: const Icon(Icons.grid_on),
                  label: const Text('แก้ระบบสมการ'),
                ),
              ],
            ),
          ),
        ),
        if (_sysResult != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('คำตอบ (det = ${_sysResult!.determinant.toStringAsFixed(3)})',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _sysResult!.values.length; i++)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'x${i + 1} = ${_sysResult!.values[i].toStringAsFixed(3)}',
                        ),
                        IconButton(
                          tooltip: 'ส่งค่าไป M',
                          icon: const Icon(Icons.memory, size: 18),
                          onPressed: () => widget.onSendToMemory(
                            _sysResult!.values[i].toStringAsFixed(3),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCalculusTab(BuildContext context) {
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
                Text('Numerical Root (Brent) & Definite Integral (Simpson)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(
                  controller: _calcExprCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ฟังก์ชัน f(x) เช่น x^3 - x - 2',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _calcACtrl,
                        label: 'ขอบเขตล่าง a',
                        allowNegative: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _calcBCtrl,
                        label: 'ขอบเขตบน b',
                        allowNegative: true,
                      ),
                    ),
                  ],
                ),
                if (_calcError != null) ...[
                  const SizedBox(height: 8),
                  Text(_calcError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: _runBrentRoot,
                        child: const Text('หาราก f(x)=0 (Brent)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: _runSimpsonIntegral,
                        child: const Text('อินทิเกรต ∫ (Simpson)'),
                      ),
                    ),
                  ],
                ),
                if (_calcResult != null) ...[
                  const Divider(height: 20),
                  Text(_calcResult!,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () =>
                      widget.onOpenInGraphing(_calcExprCtrl.text.trim()),
                  icon: const Icon(Icons.show_chart),
                  label: const Text('เปิดในโหมดวาดกราฟ'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsTab(BuildContext context) {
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
                Text('สถิติและ Linear Regression (y = mx + b)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                TextField(
                  controller: _statsXCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ข้อมูล X (คั่นด้วยจุลภาค, เว้นว่างได้)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _statsYCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ข้อมูล Y (คั่นด้วยจุลภาค)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (_statsError != null) ...[
                  const SizedBox(height: 10),
                  Text(_statsError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _calcStats,
                  icon: const Icon(Icons.analytics),
                  label: const Text('คำนวณสถิติ'),
                ),
              ],
            ),
          ),
        ),
        if (_statsResult != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('สรุปค่าสถิติ (n = ${_statsResult!.count})',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('Mean (ค่าเฉลี่ย): ${_statsResult!.mean.toStringAsFixed(3)}'),
                  Text(
                      'Median (มัธยฐาน): ${_statsResult!.median.toStringAsFixed(3)}'),
                  Text(
                      'Variance (ความแปรปรวน): ${_statsResult!.variance.toStringAsFixed(3)}'),
                  Text(
                      'Sample SD (s): ${_statsResult!.standardDeviation.toStringAsFixed(3)}'),
                  Text(
                      'Population SD (σ): ${_statsResult!.populationStandardDeviation.toStringAsFixed(3)}'),
                  if (_statsResult!.slope != null &&
                      _statsResult!.intercept != null) ...[
                    const Divider(),
                    Text(
                      'สมการถดถอย: y = ${_statsResult!.slope!.toStringAsFixed(3)}x + '
                      '${_statsResult!.intercept!.toStringAsFixed(3)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'R² = ${_statsResult!.rSquared?.toStringAsFixed(3) ?? '-'}',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
