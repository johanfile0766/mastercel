import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../../database/app_db.dart';
import '../../engines/unit_cost_engine.dart';
import '../../services/ocr_number_scanner.dart';
import '../../widgets/shared_widgets.dart';

class UnitCostScreen extends StatefulWidget {
  final String memoryValue;
  final ValueChanged<String> onSendToMemory;

  const UnitCostScreen({
    super.key,
    required this.memoryValue,
    required this.onSendToMemory,
  });

  @override
  State<UnitCostScreen> createState() => _UnitCostScreenState();
}

class _UnitCostScreenState extends State<UnitCostScreen> {
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _ship1Ctrl = TextEditingController(text: '0');
  final _ship2Ctrl = TextEditingController(text: '0');
  final _unitsCtrl = TextEditingController(text: '1');
  final _proteinCtrl = TextEditingController(text: '0');
  final _yieldCtrl = TextEditingController(text: '100');

  List<UnitCostResult> _items = [];
  UnitCostSortMode _sortMode = UnitCostSortMode.costPerUnit;
  String? _errorText;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    AppDb.instance.revision.addListener(_loadSaved);
    _loadSaved();
  }

  @override
  void dispose() {
    AppDb.instance.revision.removeListener(_loadSaved);
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _ship1Ctrl.dispose();
    _ship2Ctrl.dispose();
    _unitsCtrl.dispose();
    _proteinCtrl.dispose();
    _yieldCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final records = await AppDb.instance.getUnitCosts();
    final results = <UnitCostResult>[];
    for (final rec in records) {
      try {
        results.add(
          calculateUnitCost(
            UnitCostInput(
              id: rec.id,
              name: rec.name,
              price: Decimal.parse(rec.price),
              ship1: Decimal.parse(rec.ship1),
              ship2: Decimal.parse(rec.ship2),
              units: Decimal.parse(rec.units),
              proteinPerUnit: Decimal.parse(rec.proteinPerUnit),
              yieldPercent: Decimal.parse(rec.yieldPercent),
            ),
          ),
        );
      } catch (_) {
        // Ignore malformed legacy row
      }
    }
    if (!mounted) return;
    setState(() {
      _items = sortUnitCostsCheapestFirst(results, mode: _sortMode);
      _loading = false;
    });
  }

  Decimal? _tryParseDecimal(String raw, {String fallback = ''}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      if (fallback.isNotEmpty) return Decimal.parse(fallback);
      return null;
    }
    return Decimal.tryParse(trimmed.replaceAll(',', ''));
  }

  Future<void> _addAndSave() async {
    setState(() => _errorText = null);

    try {
      final price = _tryParseDecimal(_priceCtrl.text);
      final ship1 = _tryParseDecimal(_ship1Ctrl.text, fallback: '0');
      final ship2 = _tryParseDecimal(_ship2Ctrl.text, fallback: '0');
      final units = _tryParseDecimal(_unitsCtrl.text);
      final protein = _tryParseDecimal(_proteinCtrl.text, fallback: '0');
      final yieldPct = _tryParseDecimal(_yieldCtrl.text, fallback: '100');

      if (price == null ||
          ship1 == null ||
          ship2 == null ||
          units == null ||
          protein == null ||
          yieldPct == null) {
        setState(() => _errorText = 'กรุณากรอกตัวเลขให้ถูกต้อง');
        return;
      }

      final input = UnitCostInput(
        name: _nameCtrl.text.trim(),
        price: price,
        ship1: ship1,
        ship2: ship2,
        units: units,
        proteinPerUnit: protein,
        yieldPercent: yieldPct,
      );
      final computed = calculateUnitCost(input);

      final id = await AppDb.instance.insertUnitCost(
        UnitCostRecord(
          name: input.name,
          price: input.price.toString(),
          ship1: input.ship1.toString(),
          ship2: input.ship2.toString(),
          units: input.units.toString(),
          proteinPerUnit: input.proteinPerUnit.toString(),
          yieldPercent: input.yieldPercent.toString(),
          createdAt: DateTime.now().toIso8601String(),
        ),
      );

      final savedResult = UnitCostResult(
        input: UnitCostInput(
          id: id,
          name: input.name,
          price: input.price,
          ship1: input.ship1,
          ship2: input.ship2,
          units: input.units,
          proteinPerUnit: input.proteinPerUnit,
          yieldPercent: input.yieldPercent,
        ),
        totalCost: computed.totalCost,
        costPerUnit: computed.costPerUnit,
        costPer100gProtein: computed.costPer100gProtein,
      );

      if (!mounted) return;
      setState(() {
        _items = sortUnitCostsCheapestFirst([..._items, savedResult],
            mode: _sortMode);
        _nameCtrl.clear();
        _priceCtrl.clear();
        _ship1Ctrl.text = '0';
        _ship2Ctrl.text = '0';
        _unitsCtrl.text = '1';
        _proteinCtrl.text = '0';
        _yieldCtrl.text = '100';
      });
    } on ArgumentError catch (e) {
      setState(() => _errorText = e.message.toString());
    }
  }

  Future<void> _scanInto(TextEditingController target) async {
    final scanned = await OcrNumberScanner.showNumberScannerModal(context);
    if (scanned != null && mounted) {
      setState(() => target.text = scanned);
    }
  }

  Future<void> _deleteItem(UnitCostResult item) async {
    final id = item.input.id;
    if (id != null) {
      await AppDb.instance.deleteUnitCost(id);
    }
    if (!mounted) return;
    setState(() {
      _items = _items.where((e) => e.input.id != id).toList(growable: false);
    });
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
                Text(
                  'เพิ่มรายการเปรียบเทียบ (คำนวณแบบ Decimal แม่นยำ)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ชื่อสินค้า',
                    hintText: 'เช่น สินค้า A (แพ็กใหญ่) / รุ่น B',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _priceCtrl,
                        label: 'ราคาสินค้า (บาท)',
                        onPasteMemory: () =>
                            _priceCtrl.text = widget.memoryValue,
                        onScanNumber: () => _scanInto(_priceCtrl),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SafeNumberField(
                        controller: _unitsCtrl,
                        label: 'จำนวนหน่วยรวม',
                        hint: 'เช่น ชิ้น/กรัม/ซอง',
                        onScanNumber: () => _scanInto(_unitsCtrl),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _ship1Ctrl,
                        label: 'ค่าส่งรอบ 1 (บาท)',
                        onScanNumber: () => _scanInto(_ship1Ctrl),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SafeNumberField(
                        controller: _ship2Ctrl,
                        label: 'ค่าส่งรอบ 2 / นำเข้า (บาท)',
                        onScanNumber: () => _scanInto(_ship2Ctrl),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _proteinCtrl,
                        label: 'มูลค่า/ปริมาณต่อหน่วย (ไม่บังคับ)',
                        hint: 'เช่น มูลค่า, กรัม, ml',
                        onScanNumber: () => _scanInto(_proteinCtrl),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SafeNumberField(
                        controller: _yieldCtrl,
                        label: 'Real Yield (%)',
                        suffixText: '%',
                      ),
                    ),
                  ],
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _errorText!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _addAndSave,
                  icon: const Icon(Icons.add_chart),
                  label: const Text('คำนวณและบันทึกลงรายการ'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'รายการเปรียบเทียบ (${_items.length}) • เรียงถูกสุดขึ้นก่อน',
              style: theme.textTheme.titleMedium,
            ),
            if (AppDb.instance.isUsingMemoryFallback)
              const Chip(
                avatar: Icon(Icons.info_outline, size: 16),
                label: Text('โหมดหน่วยความจำชั่วคราว'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SegmentedButton<UnitCostSortMode>(
          segments: const [
            ButtonSegment(
              value: UnitCostSortMode.costPerUnit,
              label: Text('เรียงตาม บาท/หน่วย'),
            ),
            ButtonSegment(
              value: UnitCostSortMode.costPer100gProtein,
              label: Text('เรียงตาม ต้นทุน/100 มูลค่า'),
            ),
          ],
          selected: {_sortMode},
          onSelectionChanged: (s) => setState(() {
            _sortMode = s.first;
            _items = sortUnitCostsCheapestFirst(_items, mode: _sortMode);
          }),
        ),
        const SizedBox(height: 8),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_items.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text('ยังไม่มีรายการเปรียบเทียบ เพิ่มสินค้าด้านบนได้เลย'),
              ),
            ),
          )
        else
          ...List.generate(_items.length, (index) {
            final item = _items[index];
            final isCheapest = index == 0;
            return Card(
              color: isCheapest
                  ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
                  : null,
              child: ListTile(
                leading: CircleAvatar(
                  child: Text('${index + 1}'),
                ),
                title: Row(
                  children: [
                    Expanded(child: Text(item.input.name)),
                    if (isCheapest)
                      const Chip(
                        label: Text('คุ้มสุด'),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ต้นทุนรวม: ${item.totalCostText} บาท '
                          '(${item.input.units} หน่วย, Yield ${item.input.yieldPercent}%)'),
                      Text(
                        'ราคาต่อหน่วย: ${item.costPerUnitText} บาท/หน่วย',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (item.costPer100gProteinText != null)
                        Text(
                          'ต้นทุนต่อ 100 มูลค่า: ${item.costPer100gProteinText} บาท',
                          style: TextStyle(color: theme.colorScheme.tertiary),
                        ),
                    ],
                  ),
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'ส่งราคาต่อหน่วยไป M',
                      icon: const Icon(Icons.memory),
                      onPressed: () {
                        widget.onSendToMemory(item.costPerUnitText);
                      },
                    ),
                    IconButton(
                      tooltip: 'ลบรายการ',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteItem(item),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
