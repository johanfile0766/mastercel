import 'package:flutter/material.dart';
import '../../database/app_db.dart';
import '../../engines/basic_calc_engine.dart';

class BasicCalcScreen extends StatefulWidget {
  final String memoryValue;
  final ValueChanged<String> onSendToMemory;

  const BasicCalcScreen({
    super.key,
    required this.memoryValue,
    required this.onSendToMemory,
  });

  @override
  State<BasicCalcScreen> createState() => _BasicCalcScreenState();
}

class _BasicCalcScreenState extends State<BasicCalcScreen> {
  final _exprCtrl = TextEditingController();
  String _result = '0';
  String? _errorText;
  List<CalcHistoryEntry> _history = [];

  @override
  void initState() {
    super.initState();
    AppDb.instance.revision.addListener(_loadHistory);
    _loadHistory();
  }

  @override
  void dispose() {
    AppDb.instance.revision.removeListener(_loadHistory);
    _exprCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final rows = await AppDb.instance.getHistory('basic', limit: 50);
    if (!mounted) return;
    setState(() => _history = rows);
  }

  void _append(String token) {
    setState(() {
      _errorText = null;
      final text = _exprCtrl.text;
      final sel = _exprCtrl.selection;
      final start = sel.isValid ? sel.start.clamp(0, text.length) : text.length;
      final end = sel.isValid ? sel.end.clamp(0, text.length) : text.length;
      final newText = text.replaceRange(start, end, token);
      _exprCtrl.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: start + token.length),
      );
    });
  }

  void _backspace() {
    final text = _exprCtrl.text;
    if (text.isEmpty) return;
    setState(() {
      _errorText = null;
      final sel = _exprCtrl.selection;
      final start = sel.isValid ? sel.start.clamp(0, text.length) : text.length;
      final end = sel.isValid ? sel.end.clamp(0, text.length) : text.length;
      if (start != end) {
        final newText = text.replaceRange(start, end, '');
        _exprCtrl.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: start),
        );
      } else if (start > 0) {
        final newText = text.replaceRange(start - 1, start, '');
        _exprCtrl.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: start - 1),
        );
      }
    });
  }

  void _clear() {
    setState(() {
      _errorText = null;
      _exprCtrl.clear();
      _result = '0';
    });
  }

  Future<void> _evaluate() async {
    setState(() => _errorText = null);
    try {
      final raw = _exprCtrl.text.trim();
      final val = evaluateBasicExpression(raw);
      final formatted = formatBasicResult(val);
      final entry = CalcHistoryEntry(
        mode: 'basic',
        expression: raw,
        result: formatted,
        createdAt: DateTime.now().toIso8601String(),
      );
      await AppDb.instance.insertHistory(entry);
      if (!mounted) return;
      setState(() {
        _result = formatted;
      });
      await _loadHistory();
    } on ArgumentError catch (e) {
      setState(() => _errorText = e.message.toString());
    }
  }

  Future<void> _clearHistory() async {
    await AppDb.instance.clearHistory('basic');
    await _loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final keys = [
      ['C', '(', ')', '÷'],
      ['7', '8', '9', '×'],
      ['4', '5', '6', '−'],
      ['1', '2', '3', '+'],
      ['0', '.', '⌫', '='],
    ];

    return Column(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'History Tape (${_history.length})',
                      style: theme.textTheme.labelLarge,
                    ),
                    if (_history.isNotEmpty)
                      TextButton.icon(
                        onPressed: _clearHistory,
                        icon: const Icon(Icons.delete_sweep, size: 16),
                        label: const Text('ล้างประวัติ'),
                      ),
                  ],
                ),
                Expanded(
                  child: _history.isEmpty
                      ? const Center(
                          child: Text('ยังไม่มีประวัติการคำนวณ'),
                        )
                      : ListView.builder(
                          reverse: false,
                          itemCount: _history.length,
                          itemBuilder: (context, index) {
                            final item = _history[index];
                            return ListTile(
                              dense: true,
                              title: Text(item.expression),
                              trailing: Text(
                                '= ${item.result}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onTap: () => _append(item.result),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _exprCtrl,
                decoration: InputDecoration(
                  labelText: 'นิพจน์',
                  errorText: _errorText,
                  border: const OutlineInputBorder(),
                  isDense: true,
                  suffixIcon: IconButton(
                    tooltip: 'วางค่าจาก M',
                    icon: const Icon(Icons.content_paste_go, size: 18),
                    onPressed: () => _append(widget.memoryValue),
                  ),
                ),
                onSubmitted: (_) => _evaluate(),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => widget.onSendToMemory(_result),
                    icon: const Icon(Icons.memory, size: 16),
                    label: const Text('ส่งไป M'),
                  ),
                  Text(
                    _result,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                for (final row in keys)
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final k in row)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: k == '='
                                  ? FilledButton(
                                      onPressed: _evaluate,
                                      child: Text(k,
                                          style:
                                              const TextStyle(fontSize: 20)),
                                    )
                                  : FilledButton.tonal(
                                      onPressed: () {
                                        if (k == 'C') {
                                          _clear();
                                        } else if (k == '⌫') {
                                          _backspace();
                                        } else {
                                          _append(k);
                                        }
                                      },
                                      child: Text(k,
                                          style:
                                              const TextStyle(fontSize: 20)),
                                    ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
