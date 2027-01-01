import 'package:flutter/material.dart';
import '../../engines/programmer_unit_engine.dart';
import '../../widgets/shared_widgets.dart';

class ProgrammerUnitScreen extends StatefulWidget {
  final ValueChanged<String> onSendToMemory;

  const ProgrammerUnitScreen({
    super.key,
    required this.onSendToMemory,
  });

  @override
  State<ProgrammerUnitScreen> createState() => _ProgrammerUnitScreenState();
}

class _ProgrammerUnitScreenState extends State<ProgrammerUnitScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Tab 1: Programmer
  int _bitWidth = 16;
  final _decCtrl = TextEditingController(text: '255');
  final _hexCtrl = TextEditingController(text: 'FF');
  final _octCtrl = TextEditingController(text: '377');
  final _binCtrl = TextEditingController(text: '0000000011111111');
  String _twosSigned = '255';
  String? _baseError;

  final _opACtrl = TextEditingController(text: '255');
  final _opBCtrl = TextEditingController(text: '15');
  String? _bitResult;
  String? _bitError;

  // Tab 2: Unit Converter
  UnitCategory _category = UnitCategory.length;
  String _fromUnit = 'm';
  String _toUnit = 'cm';
  final _unitValCtrl = TextEditingController(text: '1');
  String? _unitResult;
  String? _unitError;

  // Tab 3: ADC / Linear Map
  final _mapValCtrl = TextEditingController(text: '2048');
  final _inMinCtrl = TextEditingController(text: '0');
  final _inMaxCtrl = TextEditingController(text: '4095');
  final _outMinCtrl = TextEditingController(text: '0');
  final _outMaxCtrl = TextEditingController(text: '3.3');
  String? _mapResult;
  String? _mapError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _decCtrl.dispose();
    _hexCtrl.dispose();
    _octCtrl.dispose();
    _binCtrl.dispose();
    _opACtrl.dispose();
    _opBCtrl.dispose();
    _unitValCtrl.dispose();
    _mapValCtrl.dispose();
    _inMinCtrl.dispose();
    _inMaxCtrl.dispose();
    _outMinCtrl.dispose();
    _outMaxCtrl.dispose();
    super.dispose();
  }

  void _syncFromBase(String raw, int radix, {bool forceUpdateAll = false}) {
    setState(() => _baseError = null);
    try {
      final val = ProgrammerUnitEngine.parseBase(raw, radix);
      final fmt = ProgrammerUnitEngine.formatBases(val, bitWidth: _bitWidth);
      setState(() {
        if (forceUpdateAll || radix != 10) _decCtrl.text = fmt['DEC']!;
        if (forceUpdateAll || radix != 16) _hexCtrl.text = fmt['HEX']!;
        if (forceUpdateAll || radix != 8) _octCtrl.text = fmt['OCT']!;
        if (forceUpdateAll || radix != 2) _binCtrl.text = fmt['BIN']!;
        _twosSigned = fmt['TWOS']!;
      });
    } on ArgumentError catch (e) {
      setState(() => _baseError = e.message.toString());
    }
  }

  void _runBitwise(String op) {
    setState(() {
      _bitError = null;
      _bitResult = null;
    });
    try {
      final a = ProgrammerUnitEngine.parseBase(_opACtrl.text, 10);
      final b = op == 'NOT' ? 0 : ProgrammerUnitEngine.parseBase(_opBCtrl.text, 10);
      final res = ProgrammerUnitEngine.bitwiseOp(a, b, op, bitWidth: _bitWidth);
      final fmt = ProgrammerUnitEngine.formatBases(res, bitWidth: _bitWidth);
      setState(() {
        _bitResult =
            'DEC: $res | HEX: 0x${fmt['HEX']} | BIN: ${fmt['BIN']}';
      });
    } on ArgumentError catch (e) {
      setState(() => _bitError = e.message.toString());
    }
  }

  void _convertUnit() {
    setState(() {
      _unitError = null;
      _unitResult = null;
    });
    try {
      final v = double.tryParse(_unitValCtrl.text.trim().replaceAll(',', ''));
      if (v == null) throw ArgumentError('กรุณากรอกค่าที่ต้องการแปลง');
      final res = ProgrammerUnitEngine.convertUnit(
        category: _category,
        value: v,
        fromUnit: _fromUnit,
        toUnit: _toUnit,
      );
      setState(() => _unitResult = res.toStringAsFixed(4));
    } on ArgumentError catch (e) {
      setState(() => _unitError = e.message.toString());
    }
  }

  void _calcAdcMap() {
    setState(() {
      _mapError = null;
      _mapResult = null;
    });
    try {
      double parseD(String s, String label) {
        final v = double.tryParse(s.trim().replaceAll(',', ''));
        if (v == null) throw ArgumentError('กรุณากรอก $label');
        return v;
      }

      final res = ProgrammerUnitEngine.linearMap(
        value: parseD(_mapValCtrl.text, 'Input'),
        inMin: parseD(_inMinCtrl.text, 'inMin'),
        inMax: parseD(_inMaxCtrl.text, 'inMax'),
        outMin: parseD(_outMinCtrl.text, 'outMin'),
        outMax: parseD(_outMaxCtrl.text, 'outMax'),
      );
      setState(() => _mapResult = res.toStringAsFixed(4));
    } on ArgumentError catch (e) {
      setState(() => _mapError = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'ฐานเลข & Bitwise'),
            Tab(text: 'แปลงหน่วย SI'),
            Tab(text: 'ADC Linear Map'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildProgrammerTab(context),
              _buildUnitTab(context),
              _buildAdcTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgrammerTab(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 8, label: Text('8-bit')),
            ButtonSegment(value: 16, label: Text('16-bit')),
            ButtonSegment(value: 32, label: Text('32-bit')),
          ],
          selected: {_bitWidth},
          onSelectionChanged: (s) {
            setState(() => _bitWidth = s.first);
            _syncFromBase(_decCtrl.text, 10, forceUpdateAll: true);
          },
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _decCtrl,
                  decoration: const InputDecoration(
                    labelText: 'DEC (ฐาน 10)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => _syncFromBase(v, 10),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _hexCtrl,
                  decoration: const InputDecoration(
                    labelText: 'HEX (ฐาน 16)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => _syncFromBase(v, 16),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _octCtrl,
                  decoration: const InputDecoration(
                    labelText: 'OCT (ฐาน 8)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => _syncFromBase(v, 8),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _binCtrl,
                  decoration: const InputDecoration(
                    labelText: 'BIN (ฐาน 2)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => _syncFromBase(v, 2),
                ),
                const SizedBox(height: 8),
                Text(
                  "Two's Complement ($_bitWidth-bit signed): $_twosSigned",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (_baseError != null)
                  Text(_baseError!,
                      style: TextStyle(color: theme.colorScheme.error)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('ตัวดำเนินการ Bitwise (ฐาน 10)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _opACtrl,
                        label: 'A',
                        allowNegative: true,
                        allowDecimal: false,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _opBCtrl,
                        label: 'B / Shift',
                        allowNegative: true,
                        allowDecimal: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: ['AND', 'OR', 'XOR', 'NOT', '<<', '>>']
                      .map(
                        (op) => FilledButton.tonal(
                          onPressed: () => _runBitwise(op),
                          child: Text(op),
                        ),
                      )
                      .toList(),
                ),
                if (_bitError != null)
                  Text(_bitError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                if (_bitResult != null) ...[
                  const SizedBox(height: 10),
                  SelectableText(_bitResult!,
                      style: const TextStyle(fontFamily: 'monospace')),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnitTab(BuildContext context) {
    final theme = Theme.of(context);
    final units = ProgrammerUnitEngine.unitsByCategory[_category]!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: UnitCategory.values
              .map(
                (cat) => ChoiceChip(
                  label: Text(cat.label),
                  selected: _category == cat,
                  onSelected: (_) {
                    final list = ProgrammerUnitEngine.unitsByCategory[cat]!;
                    setState(() {
                      _category = cat;
                      _fromUnit = list.first;
                      _toUnit = list.length > 1 ? list[1] : list.first;
                      _unitResult = null;
                    });
                  },
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SafeNumberField(
                  controller: _unitValCtrl,
                  label: 'ค่าที่ต้องการแปลง',
                  allowNegative: true,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('from_${_category.name}_$_fromUnit'),
                        initialValue: _fromUnit,
                        decoration: const InputDecoration(
                          labelText: 'จากหน่วย',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: units
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setState(() {
                          if (v != null) _fromUnit = v;
                          _unitResult = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('to_${_category.name}_$_toUnit'),
                        initialValue: _toUnit,
                        decoration: const InputDecoration(
                          labelText: 'เป็นหน่วย',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: units
                            .map((u) =>
                                DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setState(() {
                          if (v != null) _toUnit = v;
                          _unitResult = null;
                        }),
                      ),
                    ),
                  ],
                ),
                if (_unitError != null)
                  Text(_unitError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _convertUnit,
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('แปลงหน่วย'),
                ),
                if (_unitResult != null) ...[
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('ผลลัพธ์: $_unitResult $_toUnit',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      IconButton(
                        tooltip: 'ส่งไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(_unitResult!),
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

  Widget _buildAdcTab(BuildContext context) {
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
                Text('Linear Scaling / ADC Map (เช่น ESP32 0..4095 → 0..3.3V)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _mapValCtrl,
                  label: 'ค่า Input (เช่น ค่า ADC ดิบ)',
                  allowNegative: true,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _inMinCtrl,
                        label: 'inMin',
                        allowNegative: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _inMaxCtrl,
                        label: 'inMax',
                        allowNegative: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _outMinCtrl,
                        label: 'outMin',
                        allowNegative: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SafeNumberField(
                        controller: _outMaxCtrl,
                        label: 'outMax',
                        allowNegative: true,
                      ),
                    ),
                  ],
                ),
                if (_mapError != null)
                  Text(_mapError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _calcAdcMap,
                  icon: const Icon(Icons.linear_scale),
                  label: const Text('คำนวณค่า Linear Map'),
                ),
                if (_mapResult != null) ...[
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('ค่า Output: $_mapResult',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      IconButton(
                        tooltip: 'ส่งไป M',
                        icon: const Icon(Icons.memory),
                        onPressed: () => widget.onSendToMemory(_mapResult!),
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
