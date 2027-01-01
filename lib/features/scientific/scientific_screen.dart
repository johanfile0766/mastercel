import 'package:flutter/material.dart';
import '../../database/app_db.dart';
import '../../engines/scientific_engine.dart';
import '../../services/ocr_number_scanner.dart';
import 'casio_keypad.dart';
import 'modern_scientific_keypad.dart';

enum _SciLayoutStyle { casio, modern }

class ScientificScreen extends StatefulWidget {
  final String memoryValue;
  final ValueChanged<String> onSendToMemory;

  const ScientificScreen({
    super.key,
    required this.memoryValue,
    required this.onSendToMemory,
  });

  @override
  State<ScientificScreen> createState() => _ScientificScreenState();
}

class _ScientificScreenState extends State<ScientificScreen> {
  _SciLayoutStyle _layout = _SciLayoutStyle.casio;
  AngleUnit _angleUnit = AngleUnit.deg;

  String _expression = '';
  int _cursorPos = 0;
  String _resultText = '0';
  double? _lastNumericResult;
  double _ans = 0.0;
  double _preAns = 0.0;

  double get _globalMemoryNum =>
      double.tryParse(widget.memoryValue.trim().replaceAll(',', '')) ?? 0.0;

  bool _isShift = false;
  bool _isAlpha = false;
  bool _isSto = false;
  bool _isHyp = false;
  bool _isInv = false;
  bool _showFraction = false;
  bool _showMixedFraction = false;
  final Map<String, double> _vars = {
    'A': 0,
    'B': 0,
    'C': 0,
    'D': 0,
    'E': 0,
    'F': 0,
    'X': 0,
    'Y': 0,
  };

  String? _derivativeText;
  String? _errorText;
  List<CalcHistoryEntry> _history = const [];
  int _historyCursor = -1;

  @override
  void initState() {
    super.initState();
    AppDb.instance.revision.addListener(_loadHistory);
    _loadHistory();
  }

  @override
  void dispose() {
    AppDb.instance.revision.removeListener(_loadHistory);
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final rows = await AppDb.instance.getHistory('scientific', limit: 40);
    if (!mounted) return;
    setState(() => _history = rows);
  }

  String _lastEvaluatedExpression = '';

  void _insertFractionTemplate() {
    setState(() {
      _errorText = null;
      _derivativeText = null;
      final safePos = _cursorPos.clamp(0, _expression.length);
      final before = _expression.substring(0, safePos);
      final after = _expression.substring(safePos);
      // If a number sits immediately before cursor (e.g. `4`), turn it into `(4)/()`
      final numMatch = RegExp(r'(\d+(?:\.\d+)?)$').firstMatch(before);
      if (numMatch != null) {
        final numStr = numMatch.group(1)!;
        final prefix = before.substring(0, numMatch.start);
        final wrapped = '($numStr)/()';
        _expression = '$prefix$wrapped$after';
        _cursorPos = prefix.length + wrapped.length - 1; // cursor inside denominator `()`
      } else {
        const tmpl = '()/()';
        _expression = '$before$tmpl$after';
        _cursorPos = before.length + 1; // cursor inside numerator `()`
      }
      _isShift = false;
      _isAlpha = false;
      _isSto = false;
    });
  }

  void _handleMixedFractionKey() {
    // If result is on screen for the current expression (e.g. `4/3` -> `1.333...`),
    // pressing SHIFT + a/b (`x y/z`) converts result directly to mixed fraction `1 1/3`!
    if (_lastNumericResult != null &&
        _expression.isNotEmpty &&
        _expression == _lastEvaluatedExpression) {
      _toggleMixedFractionDisplay();
      return;
    }

    // Otherwise insert a mixed-fraction template `(whole + (num)/(den))`
    setState(() {
      _errorText = null;
      _derivativeText = null;
      final safePos = _cursorPos.clamp(0, _expression.length);
      final before = _expression.substring(0, safePos);
      final after = _expression.substring(safePos);
      final numMatch = RegExp(r'(\d+)$').firstMatch(before);
      if (numMatch != null) {
        final whole = numMatch.group(1)!;
        final prefix = before.substring(0, numMatch.start);
        final wrapped = '($whole+()/())';
        _expression = '$prefix$wrapped$after';
        _cursorPos = prefix.length + whole.length + 3; // inside numerator `()`
      } else {
        const tmpl = '(()+()/())';
        _expression = '$before$tmpl$after';
        _cursorPos = before.length + 2; // inside whole `()`
      }
      _isShift = false;
      _isAlpha = false;
      _isSto = false;
    });
  }

  void _insertToken(String token) {
    setState(() {
      _errorText = null;
      _derivativeText = null;
      final safePos = _cursorPos.clamp(0, _expression.length);
      _expression = _expression.substring(0, safePos) +
          token +
          _expression.substring(safePos);
      _cursorPos = safePos + token.length;
      // Auto-release one-shot modifiers just like Casio
      _isShift = false;
      _isAlpha = false;
      _isSto = false;
    });
  }

  void _backspace() {
    if (_expression.isEmpty || _cursorPos <= 0) return;
    setState(() {
      _errorText = null;
      final safePos = _cursorPos.clamp(1, _expression.length);
      _expression = _expression.substring(0, safePos - 1) +
          _expression.substring(safePos);
      _cursorPos = safePos - 1;
    });
  }

  void _allClear() {
    setState(() {
      _expression = '';
      _lastEvaluatedExpression = '';
      _cursorPos = 0;
      _resultText = '0';
      _lastNumericResult = null;
      _derivativeText = null;
      _errorText = null;
      _isShift = false;
      _isAlpha = false;
      _isSto = false;
      _isHyp = false;
      _showFraction = false;
      _showMixedFraction = false;
      _historyCursor = -1;
    });
  }

  void _moveCursor(int delta) {
    setState(() {
      _cursorPos = (_cursorPos + delta).clamp(0, _expression.length);
    });
  }

  void _browseHistory(int delta) {
    if (_history.isEmpty) return;
    setState(() {
      _historyCursor = (_historyCursor + delta).clamp(0, _history.length - 1);
      final item = _history[_historyCursor];
      _expression = item.expression;
      _cursorPos = _expression.length;
      _resultText = item.result;
      _lastNumericResult = double.tryParse(item.result);
      _showFraction = false;
      _errorText = null;
      _derivativeText = null;
    });
  }

  void _toggleSign() {
    setState(() {
      if (_expression.startsWith('-') || _expression.startsWith('−')) {
        _expression = _expression.substring(1);
        _cursorPos = (_cursorPos - 1).clamp(0, _expression.length);
      } else {
        _expression = '−$_expression';
        _cursorPos += 1;
      }
    });
  }

  void _cycleAngleUnit() {
    setState(() {
      _angleUnit = switch (_angleUnit) {
        AngleUnit.deg => AngleUnit.rad,
        AngleUnit.rad => AngleUnit.grad,
        AngleUnit.grad => AngleUnit.deg,
      };
    });
  }

  Future<void> _evaluate() async {
    if (_expression.trim().isEmpty) return;
    setState(() {
      _errorText = null;
      _derivativeText = null;
    });
    try {
      final val = ScientificEngine.evaluate(
        _expression,
        unit: _angleUnit,
        ans: _ans,
        preAns: _preAns,
        variables: {
          ..._vars,
          'M': _globalMemoryNum,
        },
      );
      final formatted = ScientificEngine.formatResult(val);
      _preAns = _ans;
      _ans = val;
      _lastNumericResult = val;
      _lastEvaluatedExpression = _expression;
      _showFraction = false;
      _showMixedFraction = false;
      setState(() {
        _resultText = formatted;
        _historyCursor = -1;
      });

      try {
        await AppDb.instance.insertHistory(
          CalcHistoryEntry(
            mode: 'scientific',
            expression: _expression,
            result: formatted,
            createdAt: DateTime.now().toIso8601String(),
          ),
        );
        await _loadHistory();
      } catch (_) {
        // Keep calculated result visible even if local DB write fails
      }
    } on ArgumentError catch (e) {
      setState(() => _errorText = e.message.toString());
    }
  }

  void _differentiate() {
    setState(() {
      _errorText = null;
      _derivativeText = null;
    });
    try {
      final deriv = ScientificEngine.differentiate(_expression);
      setState(() {
        _derivativeText = 'd/dx = $deriv';
        _isShift = false;
      });
    } on ArgumentError catch (e) {
      setState(() => _errorText = e.message.toString());
    }
  }

  void _toggleFractionDisplay() {
    final val = _lastNumericResult;
    if (val == null) return;
    final frac = ScientificEngine.toFractionString(val);
    if (frac == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ค่านี้ไม่สามารถแปลงเป็นเศษส่วนอย่างต่ำได้'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    setState(() {
      _showFraction = !_showFraction;
      _showMixedFraction = false;
      _resultText = _showFraction ? frac : ScientificEngine.formatResult(val);
    });
  }

  void _toggleMixedFractionDisplay() {
    final val = _lastNumericResult;
    if (val == null) return;
    final mixed = ScientificEngine.toMixedFractionString(val);
    if (mixed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ค่านี้ไม่สามารถแปลงเป็นจำนวนคละได้'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    setState(() {
      _showMixedFraction = !_showMixedFraction;
      _showFraction = _showMixedFraction;
      _isShift = false;
      _resultText =
          _showMixedFraction ? mixed : ScientificEngine.formatResult(val);
    });
  }

  void _startStoreMode() {
    setState(() {
      _isShift = false;
      _isAlpha = false;
      _isSto = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('โหมด STO: แตะตัวแปร A–F, X, Y หรือ M เพื่อบันทึกค่า'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _storeVariable(String name) {
    final val = _lastNumericResult ?? double.tryParse(_resultText) ?? 0.0;
    setState(() {
      _isSto = false;
      _isShift = false;
      _isAlpha = false;
      if (name != 'M') {
        _vars[name] = val;
      }
    });
    if (name == 'M') {
      widget.onSendToMemory(ScientificEngine.formatResult(val));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('บันทึก $name = ${ScientificEngine.formatResult(val)} แล้ว'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  String _currentNumericResultText() {
    if (_lastNumericResult != null) {
      return ScientificEngine.formatResult(_lastNumericResult!);
    }
    return _resultText;
  }

  void _memoryPlus() {
    final val = _lastNumericResult ?? double.tryParse(_resultText) ?? 0.0;
    final updated = _globalMemoryNum + val;
    setState(() => _isShift = false);
    widget.onSendToMemory(ScientificEngine.formatResult(updated));
  }

  void _memoryMinus() {
    final val = _lastNumericResult ?? double.tryParse(_resultText) ?? 0.0;
    final updated = _globalMemoryNum - val;
    setState(() => _isShift = false);
    widget.onSendToMemory(ScientificEngine.formatResult(updated));
  }

  void _memoryStore() {
    setState(() => _isShift = false);
    widget.onSendToMemory(_currentNumericResultText());
  }

  void _memoryClear() {
    widget.onSendToMemory('0');
  }

  void _memoryRecall() {
    _insertToken(widget.memoryValue);
  }

  Future<void> _scanNumber() async {
    final scanned = await OcrNumberScanner.showNumberScannerModal(context);
    if (scanned != null && mounted) {
      _insertToken(scanned);
    }
  }

  void _showHistorySheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('ประวัติการคำนวณ (${_history.length})'),
              trailing: _history.isEmpty
                  ? null
                  : TextButton(
                      onPressed: () async {
                        await AppDb.instance.clearHistory('scientific');
                        await _loadHistory();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('ล้างทั้งหมด'),
                    ),
            ),
            if (_history.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('ยังไม่มีประวัติการคำนวณ'),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _history.length,
                  itemBuilder: (_, idx) {
                    final item = _history[idx];
                    return ListTile(
                      dense: true,
                      title: Text(item.expression),
                      trailing: Text(
                        '= ${item.result}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _insertToken(item.result);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _expressionWithCursor() {
    final safe = _cursorPos.clamp(0, _expression.length);
    return '${_expression.substring(0, safe)}│${_expression.substring(safe)}';
  }

  @override
  Widget build(BuildContext context) {
    final isCasio = _layout == _SciLayoutStyle.casio;
    final angleText = _angleUnit.name.toUpperCase();

    return SafeArea(
      top: false,
      child: Column(
        children: [
          // Display Screen
          Expanded(
            flex: isCasio ? 24 : 28,
            child: isCasio
                ? _buildCasioDisplay(angleText)
                : _buildModernDisplay(),
          ),

          // Quick Toolbar Strip
          Container(
            color: isCasio ? const Color(0xFF141518) : Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                _toolbarIconButton(
                  icon: Icons.history,
                  tooltip: 'ประวัติ',
                  onTap: _showHistorySheet,
                ),
                _toolbarIconButton(
                  icon: Icons.document_scanner_outlined,
                  tooltip: 'สแกนตัวเลข OCR',
                  onTap: _scanNumber,
                ),
                _toolbarIconButton(
                  icon: Icons.memory,
                  tooltip: 'ส่งผลลัพธ์ไป Global M',
                  onTap: _memoryStore,
                ),
                const Spacer(),
                Material(
                  color: const Color(0xFF2B2D31),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Colors.white24),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _cycleAngleUnit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      child: Text(
                        angleText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Material(
                    color: const Color(0xFF3949AB),
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => setState(() {
                        _layout = isCasio
                            ? _SciLayoutStyle.modern
                            : _SciLayoutStyle.casio;
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.dialpad,
                                size: 14, color: Colors.white),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                isCasio ? 'Casio 991' : 'Modern Dark',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Keypad
          Expanded(
            flex: isCasio ? 76 : 72,
            child: isCasio
                ? CasioScientificKeypad(
                    isShift: _isShift,
                    isAlpha: _isAlpha,
                    isSto: _isSto,
                    isHyp: _isHyp,
                    onToggleShift: () => setState(() {
                      _isShift = !_isShift;
                      if (_isShift) {
                        _isAlpha = false;
                        _isSto = false;
                      }
                    }),
                    onToggleAlpha: () => setState(() {
                      _isAlpha = !_isAlpha;
                      if (_isAlpha) {
                        _isShift = false;
                        _isSto = false;
                      }
                    }),
                    onToggleHyp: () => setState(() => _isHyp = !_isHyp),
                    onToggleFraction: _toggleFractionDisplay,
                    onToggleMixedFraction: _toggleMixedFractionDisplay,
                    onInsertFraction: _insertFractionTemplate,
                    onInsertMixedFraction: _handleMixedFractionKey,
                    onMoveLeft: () => _moveCursor(-1),
                    onMoveRight: () => _moveCursor(1),
                    onHistoryUp: () => _browseHistory(1),
                    onHistoryDown: () => _browseHistory(-1),
                    onBackspace: _backspace,
                    onAllClear: _allClear,
                    onEvaluate: _evaluate,
                    onDifferentiate: _differentiate,
                    onMemoryPlus: _memoryPlus,
                    onMemoryMinus: _memoryMinus,
                    onMemoryRecall: _memoryRecall,
                    onStartStore: _startStoreMode,
                    onStoreVariable: _storeVariable,
                    onInsert: _insertToken,
                  )
                : ModernScientificKeypad(
                    angleUnit: _angleUnit,
                    isInv: _isInv,
                    onToggleInv: () => setState(() => _isInv = !_isInv),
                    onCycleAngle: _cycleAngleUnit,
                    onMemoryClear: _memoryClear,
                    onMemoryPlus: _memoryPlus,
                    onMemoryMinus: _memoryMinus,
                    onMemoryRecall: _memoryRecall,
                    onAllClear: _allClear,
                    onBackspace: _backspace,
                    onToggleSign: _toggleSign,
                    onEvaluate: _evaluate,
                    onInsert: _insertToken,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCasioDisplay(String angleText) {
    return Container(
      color: const Color(0xFF141518),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: Column(
        children: [
          // Status indicators strip above LCD
          Row(
            children: [
              _lcdFlag('S', _isShift, const Color(0xFFFBC02D)),
              _lcdFlag('A', _isAlpha, const Color(0xFFB39DDB)),
              _lcdFlag('STO', _isSto, Colors.orangeAccent),
              _lcdFlag('HYP', _isHyp, Colors.cyanAccent),
              _lcdFlag('M', _globalMemoryNum != 0, Colors.tealAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$angleText  MATH  ${_showFraction ? 'FRAC' : 'DEC'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Authentic Casio greenish-gray LCD screen
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFDCE7E3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black54, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _expression.isEmpty ? '│' : _expressionWithCursor(),
                          style: const TextStyle(
                            color: Color(0xFF11181C),
                            fontSize: 20,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_errorText != null)
                    Text(
                      _errorText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Color(0xFFB71C1C),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else if (_derivativeText != null)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _derivativeText!,
                        style: const TextStyle(
                          color: Color(0xFF0D47A1),
                          fontSize: 16,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  else
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        _resultText,
                        style: const TextStyle(
                          color: Color(0xFF0B1114),
                          fontSize: 28,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernDisplay() {
    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            flex: 2,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  _expression.isEmpty ? '0' : _expressionWithCursor(),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Flexible(
            flex: 3,
            child: _errorText != null
                ? Align(
                    alignment: Alignment.bottomRight,
                    child: Text(
                      _errorText!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                      ),
                    ),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomRight,
                    child: Text(
                      _resultText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 44,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _lcdFlag(String text, bool active, Color activeColor) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Text(
        text,
        style: TextStyle(
          color: active ? activeColor : Colors.white24,
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _toolbarIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 19, color: Colors.white70),
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
    );
  }
}
