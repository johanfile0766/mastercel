import 'package:flutter/material.dart';

/// Authentic Casio fx-991EX-inspired dark charcoal scientific keypad:
/// - Zero duplicate keys (single `10ˣ`, single `x!`, single `Ans`, single `eˣ`)
/// - Visual face-swap when `SHIFT` (yellow) or `ALPHA` (purple) is toggled ON
/// - Full reciprocal trig (`sec`, `cosec`, `cot` + inverses)
/// - Real Casio `ALPHA` variables (`A`, `B`, `C`, `D`, `E`, `F`, `X`, `Y`, `M`, `e`) + `STO`
class CasioScientificKeypad extends StatelessWidget {
  final bool isShift;
  final bool isAlpha;
  final bool isSto;
  final bool isHyp;
  final VoidCallback onToggleShift;
  final VoidCallback onToggleAlpha;
  final VoidCallback onToggleHyp;
  final VoidCallback onToggleFraction;
  final VoidCallback onToggleMixedFraction;
  final VoidCallback onInsertFraction;
  final VoidCallback onInsertMixedFraction;
  final VoidCallback onMoveLeft;
  final VoidCallback onMoveRight;
  final VoidCallback onHistoryUp;
  final VoidCallback onHistoryDown;
  final VoidCallback onBackspace;
  final VoidCallback onAllClear;
  final VoidCallback onEvaluate;
  final VoidCallback onDifferentiate;
  final VoidCallback onMemoryPlus;
  final VoidCallback onMemoryMinus;
  final VoidCallback onMemoryRecall;
  final VoidCallback onStartStore;
  final ValueChanged<String> onStoreVariable;
  final ValueChanged<String> onInsert;

  const CasioScientificKeypad({
    super.key,
    required this.isShift,
    required this.isAlpha,
    required this.isSto,
    required this.isHyp,
    required this.onToggleShift,
    required this.onToggleAlpha,
    required this.onToggleHyp,
    required this.onToggleFraction,
    required this.onToggleMixedFraction,
    required this.onInsertFraction,
    required this.onInsertMixedFraction,
    required this.onMoveLeft,
    required this.onMoveRight,
    required this.onHistoryUp,
    required this.onHistoryDown,
    required this.onBackspace,
    required this.onAllClear,
    required this.onEvaluate,
    required this.onDifferentiate,
    required this.onMemoryPlus,
    required this.onMemoryMinus,
    required this.onMemoryRecall,
    required this.onStartStore,
    required this.onStoreVariable,
    required this.onInsert,
  });

  static const _shiftYellow = Color(0xFFFBC02D);
  static const _alphaPurple = Color(0xFFB39DDB);
  static const _keyDark = Color(0xFF2B2D31);
  static const _keyFn = Color(0xFF3A3D44);
  static const _keyOrange = Color(0xFFE68A49);

  /// Helper for variable-bearing keys (`A..F`, `X`, `Y`, `M`).
  VoidCallback _varKeyTap({
    required String varName,
    required VoidCallback normalTap,
    VoidCallback? shiftTap,
  }) {
    return () {
      if (isSto) {
        onStoreVariable(varName);
      } else if (isAlpha) {
        onInsert(varName);
      } else if (isShift && shiftTap != null) {
        shiftTap();
      } else {
        normalTap();
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF141518),
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      child: Column(
        children: [
          // Top control block: SHIFT / ALPHA + D-Pad + Reciprocal Trig & Calculus
          Expanded(
            flex: 24,
            child: Row(
              children: [
                // Left 2 columns (2 rows)
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: _ActionPill(
                                label: 'SHIFT',
                                active: isShift,
                                bg: isShift
                                    ? _shiftYellow
                                    : const Color(0xFF9E7B1E),
                                fg: isShift ? Colors.black : Colors.white,
                                onTap: onToggleShift,
                              ),
                            ),
                            Expanded(
                              child: _ActionPill(
                                label: 'ALPHA',
                                active: isAlpha,
                                bg: isAlpha
                                    ? _alphaPurple
                                    : const Color(0xFF634E91),
                                fg: isAlpha ? Colors.black : Colors.white,
                                onTap: onToggleAlpha,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: _CasioKey(
                                label: 'd/dx',
                                shiftLabel: '|x|',
                                isShift: isShift,
                                isAlpha: isAlpha,
                                bg: _keyFn,
                                onTap: () {
                                  if (isShift) {
                                    onInsert('abs(');
                                  } else {
                                    onDifferentiate();
                                  }
                                },
                              ),
                            ),
                            Expanded(
                              child: _CasioKey(
                                label: 'logₓy',
                                shiftLabel: 'mod',
                                isShift: isShift,
                                isAlpha: isAlpha,
                                bg: _keyFn,
                                onTap: () =>
                                    onInsert(isShift ? ' mod ' : 'log('),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Center D-Pad
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: _CasioDPad(
                      onLeft: onMoveLeft,
                      onRight: onMoveRight,
                      onUp: onHistoryUp,
                      onDown: onHistoryDown,
                    ),
                  ),
                ),
                // Right 2 columns (2 rows): x⁻¹(x!), sec(sec⁻¹), cosec(cosec⁻¹), cot(cot⁻¹)
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: _CasioKey(
                                label: 'x⁻¹',
                                shiftLabel: 'x!',
                                isShift: isShift,
                                isAlpha: isAlpha,
                                bg: _keyFn,
                                onTap: () =>
                                    onInsert(isShift ? '!' : '^(-1)'),
                              ),
                            ),
                            Expanded(
                              child: _CasioKey(
                                label: 'sec',
                                shiftLabel: 'sec⁻¹',
                                isShift: isShift,
                                isAlpha: isAlpha,
                                bg: _keyFn,
                                onTap: () =>
                                    onInsert(isShift ? 'sec⁻¹(' : 'sec('),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: _CasioKey(
                                label: 'cosec',
                                shiftLabel: 'csc⁻¹',
                                isShift: isShift,
                                isAlpha: isAlpha,
                                bg: _keyFn,
                                onTap: () =>
                                    onInsert(isShift ? 'cosec⁻¹(' : 'cosec('),
                              ),
                            ),
                            Expanded(
                              child: _CasioKey(
                                label: 'cot',
                                shiftLabel: 'cot⁻¹',
                                isShift: isShift,
                                isAlpha: isAlpha,
                                bg: _keyFn,
                                onTap: () =>
                                    onInsert(isShift ? 'cot⁻¹(' : 'cot('),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Row 2: Fraction (a/b with SHIFT x y/z), Roots, Powers, Log(10ˣ), Ln(eˣ)
          Expanded(
            flex: 12,
            child: Row(
              children: [
                Expanded(
                  child: _CasioKey(
                    label: 'a/b',
                    shiftLabel: 'x y/z',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: isShift ? onInsertMixedFraction : onInsertFraction,
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: '√x',
                    shiftLabel: '³√x',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: () => onInsert(isShift ? '³√(' : '√('),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'x²',
                    shiftLabel: 'x³',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: () => onInsert(isShift ? '^3' : '^2'),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'xʸ',
                    shiftLabel: 'ʸ√x',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: () => onInsert(isShift ? '^(1/' : '^('),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'Log',
                    shiftLabel: '10ˣ',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: () => onInsert(isShift ? '10^(' : 'lg('),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'Ln',
                    shiftLabel: 'eˣ',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: () => onInsert(isShift ? 'e^(' : 'ln('),
                  ),
                ),
              ],
            ),
          ),

          // Row 3: Trig + ALPHA variables A, B, C, D, E, F (matching Casio fx-991EX)
          Expanded(
            flex: 12,
            child: Row(
              children: [
                Expanded(
                  child: _CasioKey(
                    label: '(-)',
                    alphaLabel: 'A',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'A',
                      normalTap: () => onInsert('-'),
                    ),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'x',
                    shiftLabel: 'y',
                    alphaLabel: 'B',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'B',
                      normalTap: () => onInsert('x'),
                      shiftTap: () => onInsert('y'),
                    ),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'hyp',
                    alphaLabel: 'C',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: isHyp ? const Color(0xFF4E5D78) : _keyFn,
                    onTap: _varKeyTap(
                      varName: 'C',
                      normalTap: onToggleHyp,
                    ),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: isHyp ? 'sinh' : 'Sin',
                    shiftLabel: 'sin⁻¹',
                    alphaLabel: 'D',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'D',
                      normalTap: () => onInsert(isHyp ? 'sinh(' : 'sin('),
                      shiftTap: () => onInsert('sin⁻¹('),
                    ),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: isHyp ? 'cosh' : 'Cos',
                    shiftLabel: 'cos⁻¹',
                    alphaLabel: 'E',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'E',
                      normalTap: () => onInsert(isHyp ? 'cosh(' : 'cos('),
                      shiftTap: () => onInsert('cos⁻¹('),
                    ),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: isHyp ? 'tanh' : 'Tan',
                    shiftLabel: 'tan⁻¹',
                    alphaLabel: 'F',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'F',
                      normalTap: () => onInsert(isHyp ? 'tanh(' : 'tan('),
                      shiftTap: () => onInsert('tan⁻¹('),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Row 4: RCL(STO), %, (, )(X), S⇔D(x y/z, Y), M+(M−, M)
          Expanded(
            flex: 12,
            child: Row(
              children: [
                Expanded(
                  child: _CasioKey(
                    label: 'RCL',
                    shiftLabel: 'STO',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: isSto ? const Color(0xFF9E7B1E) : _keyFn,
                    onTap: isShift ? onStartStore : onMemoryRecall,
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: '%',
                    shiftLabel: ',',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: () => onInsert(isShift ? ',' : '%'),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: '(',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyFn,
                    onTap: () => onInsert('('),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: ')',
                    alphaLabel: 'X',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'X',
                      normalTap: () => onInsert(')'),
                    ),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'S⇔D',
                    shiftLabel: 'a/b⇔c',
                    alphaLabel: 'Y',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'Y',
                      normalTap: onToggleFraction,
                      shiftTap: onToggleMixedFraction,
                    ),
                  ),
                ),
                Expanded(
                  child: _CasioKey(
                    label: 'M+',
                    shiftLabel: 'M−',
                    alphaLabel: 'M',
                    isShift: isShift,
                    isAlpha: isAlpha || isSto,
                    bg: _keyFn,
                    onTap: _varKeyTap(
                      varName: 'M',
                      normalTap: onMemoryPlus,
                      shiftTap: onMemoryMinus,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 3),

          // Number Pad Rows (5 cols)
          Expanded(
            flex: 14,
            child: Row(
              children: [
                Expanded(
                  child: _NumKey(
                    label: '7',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('7'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '8',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('8'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '9',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('9'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '⌫',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyOrange,
                    fg: Colors.black,
                    onTap: onBackspace,
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: 'AC',
                    shiftLabel: 'CLR',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyOrange,
                    fg: Colors.black,
                    onTap: onAllClear,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 14,
            child: Row(
              children: [
                Expanded(
                  child: _NumKey(
                    label: '4',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('4'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '5',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('5'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '6',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('6'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '×',
                    shiftLabel: 'nPr',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert(isShift ? 'P' : '×'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '÷',
                    shiftLabel: 'nCr',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert(isShift ? 'C' : '÷'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 14,
            child: Row(
              children: [
                Expanded(
                  child: _NumKey(
                    label: '1',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('1'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '2',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('2'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '3',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('3'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '+',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('+'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '−',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('−'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 14,
            child: Row(
              children: [
                Expanded(
                  child: _NumKey(
                    label: '0',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('0'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '.',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    onTap: () => onInsert('.'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '×10ˣ',
                    shiftLabel: 'π',
                    alphaLabel: 'e',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    fontSize: 14,
                    onTap: () {
                      if (isShift) {
                        onInsert('π');
                      } else if (isAlpha) {
                        onInsert('e');
                      } else {
                        onInsert('×10^');
                      }
                    },
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: 'Ans',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: _keyDark,
                    fontSize: 15,
                    onTap: () => onInsert('Ans'),
                  ),
                ),
                Expanded(
                  child: _NumKey(
                    label: '=',
                    isShift: isShift,
                    isAlpha: isAlpha,
                    bg: const Color(0xFF3E4451),
                    fg: Colors.white,
                    onTap: onEvaluate,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _ActionPill({
    required this.label,
    required this.active,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(2.5),
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: active
              ? const BorderSide(color: Colors.white, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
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

/// Function key that dynamically swaps its face when SHIFT (yellow) or ALPHA (purple) is ON!
class _CasioKey extends StatelessWidget {
  final String label;
  final String? shiftLabel;
  final String? alphaLabel;
  final bool isShift;
  final bool isAlpha;
  final Color bg;
  final VoidCallback onTap;

  const _CasioKey({
    required this.label,
    this.shiftLabel,
    this.alphaLabel,
    required this.isShift,
    required this.isAlpha,
    required this.bg,
    required this.onTap,
  });

  static const _yellow = Color(0xFFFBC02D);
  static const _purple = Color(0xFFC5B0F2);

  @override
  Widget build(BuildContext context) {
    final swapToShift = isShift && shiftLabel != null;
    final swapToAlpha = !swapToShift && isAlpha && alphaLabel != null;

    final faceText = swapToShift
        ? shiftLabel!
        : swapToAlpha
            ? alphaLabel!
            : label;
    final faceColor = swapToShift
        ? _yellow
        : swapToAlpha
            ? _purple
            : Colors.white;
    final borderColor = swapToShift
        ? _yellow.withValues(alpha: 0.75)
        : swapToAlpha
            ? _purple.withValues(alpha: 0.75)
            : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1.5),
      child: Column(
        children: [
          SizedBox(
            height: 15,
            child: (shiftLabel != null || alphaLabel != null)
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: swapToShift || swapToAlpha
                        ? Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (shiftLabel != null)
                                Text(
                                  shiftLabel!,
                                  style: const TextStyle(
                                    color: _yellow,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (shiftLabel != null && alphaLabel != null)
                                const SizedBox(width: 4),
                              if (alphaLabel != null)
                                Text(
                                  alphaLabel!,
                                  style: const TextStyle(
                                    color: _purple,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: Material(
              color: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: borderColor, width: 1.2),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Text(
                        faceText,
                        style: TextStyle(
                          color: faceColor,
                          fontSize: swapToShift || swapToAlpha ? 13.5 : 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Number pad key that also dynamically swaps its face on SHIFT (yellow) or ALPHA (purple).
class _NumKey extends StatelessWidget {
  final String label;
  final String? shiftLabel;
  final String? alphaLabel;
  final bool isShift;
  final bool isAlpha;
  final Color bg;
  final Color fg;
  final double fontSize;
  final VoidCallback onTap;

  const _NumKey({
    required this.label,
    this.shiftLabel,
    this.alphaLabel,
    required this.isShift,
    required this.isAlpha,
    required this.bg,
    this.fg = Colors.white,
    this.fontSize = 19,
    required this.onTap,
  });

  static const _yellow = Color(0xFFFBC02D);
  static const _purple = Color(0xFFC5B0F2);

  @override
  Widget build(BuildContext context) {
    final swapToShift = isShift && shiftLabel != null;
    final swapToAlpha = !swapToShift && isAlpha && alphaLabel != null;

    final faceText = swapToShift
        ? shiftLabel!
        : swapToAlpha
            ? alphaLabel!
            : label;
    final faceColor = swapToShift
        ? (fg == Colors.black ? Colors.black : _yellow)
        : swapToAlpha
            ? _purple
            : fg;
    final borderColor = swapToShift
        ? _yellow.withValues(alpha: 0.75)
        : swapToAlpha
            ? _purple.withValues(alpha: 0.75)
            : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 2),
      child: Column(
        children: [
          SizedBox(
            height: 15,
            child: (shiftLabel != null || alphaLabel != null)
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: swapToShift || swapToAlpha
                        ? Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (shiftLabel != null)
                                Text(
                                  shiftLabel!,
                                  style: const TextStyle(
                                    color: _yellow,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (shiftLabel != null && alphaLabel != null)
                                const SizedBox(width: 5),
                              if (alphaLabel != null)
                                Text(
                                  alphaLabel!,
                                  style: const TextStyle(
                                    color: _purple,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: Material(
              color: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: borderColor, width: 1.2),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        faceText,
                        style: TextStyle(
                          color: faceColor,
                          fontSize: swapToShift || swapToAlpha ? 15 : fontSize,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CasioDPad extends StatelessWidget {
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final VoidCallback onUp;
  final VoidCallback onDown;

  const _CasioDPad({
    required this.onLeft,
    required this.onRight,
    required this.onUp,
    required this.onDown,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF42454D),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Colors.white24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: InkWell(
              onTap: onUp,
              child: const Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child:
                      Icon(Icons.arrow_drop_up, color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onLeft,
                    child: const Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Icon(Icons.arrow_left,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1A1B1E),
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onRight,
                    child: const Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Icon(Icons.arrow_right,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onDown,
              child: const Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Icon(Icons.arrow_drop_down,
                      color: Colors.white, size: 20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
