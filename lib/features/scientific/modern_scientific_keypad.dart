import 'package:flutter/material.dart';
import '../../engines/scientific_engine.dart';

/// Sleek dark AMOLED pill-button scientific keypad (matching Screenshot 2).
class ModernScientificKeypad extends StatelessWidget {
  final AngleUnit angleUnit;
  final bool isInv;
  final VoidCallback onToggleInv;
  final VoidCallback onCycleAngle;
  final VoidCallback onMemoryClear;
  final VoidCallback onMemoryPlus;
  final VoidCallback onMemoryMinus;
  final VoidCallback onMemoryRecall;
  final VoidCallback onAllClear;
  final VoidCallback onBackspace;
  final VoidCallback onToggleSign;
  final VoidCallback onEvaluate;
  final ValueChanged<String> onInsert;

  const ModernScientificKeypad({
    super.key,
    required this.angleUnit,
    required this.isInv,
    required this.onToggleInv,
    required this.onCycleAngle,
    required this.onMemoryClear,
    required this.onMemoryPlus,
    required this.onMemoryMinus,
    required this.onMemoryRecall,
    required this.onAllClear,
    required this.onBackspace,
    required this.onToggleSign,
    required this.onEvaluate,
    required this.onInsert,
  });

  static const _fnBg = Color(0xFF1F2024);
  static const _numBg = Color(0xFF2B2C30);
  static const _opBg = Color(0xFF3A3B40);
  static const _equalsOrange = Color(0xFFF26419);

  @override
  Widget build(BuildContext context) {
    final angleLabel = switch (angleUnit) {
      AngleUnit.deg => 'Deg',
      AngleUnit.rad => 'Rad',
      AngleUnit.grad => 'Grad',
    };

    return Container(
      color: Colors.black,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Column(
        children: [
          // Top 4 scientific rows (6 cols)
          Expanded(
            flex: 10,
            child: Row(
              children: [
                _pill('(', _fnBg, () => onInsert('(')),
                _pill(')', _fnBg, () => onInsert(')')),
                _pill('MC', _fnBg, onMemoryClear),
                _pill('M+', _fnBg, onMemoryPlus),
                _pill('M−', _fnBg, onMemoryMinus),
                _pill('MR', _fnBg, onMemoryRecall),
              ],
            ),
          ),
          Expanded(
            flex: 10,
            child: Row(
              children: [
                _pill('x!', _fnBg, () => onInsert('!')),
                _pill('x²', _fnBg, () => onInsert('^2')),
                _pill('x³', _fnBg, () => onInsert('^3')),
                _pill('xʸ', _fnBg, () => onInsert('^(')),
                _pill(isInv ? '10ˣ' : 'eˣ', _fnBg,
                    () => onInsert(isInv ? '10^(' : 'e^(')),
                _pill('π', _fnBg, () => onInsert('π')),
              ],
            ),
          ),
          Expanded(
            flex: 10,
            child: Row(
              children: [
                _pill('1/x', _fnBg, () => onInsert('^(-1)')),
                _pill('√', _fnBg, () => onInsert('√(')),
                _pill('³√x', _fnBg, () => onInsert('³√(')),
                _pill('ʸ√x', _fnBg, () => onInsert('^(1/')),
                _pill(
                  'Inv',
                  isInv ? const Color(0xFF455A64) : _fnBg,
                  onToggleInv,
                ),
                _pill(angleLabel, _fnBg, onCycleAngle),
              ],
            ),
          ),
          Expanded(
            flex: 10,
            child: Row(
              children: [
                _pill('e', _fnBg, () => onInsert('e')),
                _pill('ln', _fnBg, () => onInsert('ln(')),
                _pill('lg', _fnBg, () => onInsert('lg(')),
                _pill(isInv ? 'sin⁻¹' : 'sin', _fnBg,
                    () => onInsert(isInv ? 'sin⁻¹(' : 'sin(')),
                _pill(isInv ? 'cos⁻¹' : 'cos', _fnBg,
                    () => onInsert(isInv ? 'cos⁻¹(' : 'cos(')),
                _pill(isInv ? 'tan⁻¹' : 'tan', _fnBg,
                    () => onInsert(isInv ? 'tan⁻¹(' : 'tan(')),
              ],
            ),
          ),
          const SizedBox(height: 6),
          // Bottom 5 standard rows (4 cols)
          Expanded(
            flex: 12,
            child: Row(
              children: [
                _pill('C', _opBg, onAllClear, fontSize: 20),
                _pill('×', _opBg, () => onInsert('×'), fontSize: 22),
                _pill('÷', _opBg, () => onInsert('÷'), fontSize: 22),
                _pill('⌫', _opBg, onBackspace, fontSize: 20),
              ],
            ),
          ),
          Expanded(
            flex: 12,
            child: Row(
              children: [
                _pill('7', _numBg, () => onInsert('7'), fontSize: 22),
                _pill('8', _numBg, () => onInsert('8'), fontSize: 22),
                _pill('9', _numBg, () => onInsert('9'), fontSize: 22),
                _pill('−', _opBg, () => onInsert('−'), fontSize: 22),
              ],
            ),
          ),
          Expanded(
            flex: 12,
            child: Row(
              children: [
                _pill('4', _numBg, () => onInsert('4'), fontSize: 22),
                _pill('5', _numBg, () => onInsert('5'), fontSize: 22),
                _pill('6', _numBg, () => onInsert('6'), fontSize: 22),
                _pill('+', _opBg, () => onInsert('+'), fontSize: 22),
              ],
            ),
          ),
          Expanded(
            flex: 12,
            child: Row(
              children: [
                _pill('1', _numBg, () => onInsert('1'), fontSize: 22),
                _pill('2', _numBg, () => onInsert('2'), fontSize: 22),
                _pill('3', _numBg, () => onInsert('3'), fontSize: 22),
                _pill('%', _opBg, () => onInsert('%'), fontSize: 20),
              ],
            ),
          ),
          Expanded(
            flex: 12,
            child: Row(
              children: [
                _pill('±', _numBg, onToggleSign, fontSize: 20),
                _pill('0', _numBg, () => onInsert('0'), fontSize: 22),
                _pill('.', _numBg, () => onInsert('.'), fontSize: 22),
                _pill('=', _equalsOrange, onEvaluate, fontSize: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(
    String label,
    Color bg,
    VoidCallback onTap, {
    double fontSize = 14,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: onTap,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
