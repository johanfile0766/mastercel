import 'dart:math' as math;
import 'package:math_expressions/math_expressions.dart';

enum AngleUnit { deg, rad, grad }

class ScientificEngine {
  /// Evaluates a scientific math expression supporting Casio & Modern keypad tokens,
  /// reciprocal trig (`sec`, `cosec`/`csc`, `cot` & inverses), and user variables (`A`..`F`, `X`, `Y`, `M`).
  static double evaluate(
    String raw, {
    AngleUnit unit = AngleUnit.deg,
    double ans = 0.0,
    double preAns = 0.0,
    Map<String, double> variables = const {},
  }) {
    try {
      var exprText = raw
          .trim()
          .replaceAll('×', '*')
          .replaceAll('÷', '/')
          .replaceAll('−', '-')
          .replaceAll('³√(', 'cbrt(')
          .replaceAll('√(', 'sqrt(')
          .replaceAll('sin⁻¹(', 'asin(')
          .replaceAll('cos⁻¹(', 'acos(')
          .replaceAll('tan⁻¹(', 'atan(')
          .replaceAll('cosec⁻¹(', 'acsc(')
          .replaceAll('csc⁻¹(', 'acsc(')
          .replaceAll('sec⁻¹(', 'asec(')
          .replaceAll('cot⁻¹(', 'acot(')
          .replaceAll('arcsin(', 'asin(')
          .replaceAll('arccos(', 'acos(')
          .replaceAll('arctan(', 'atan(')
          .replaceAll('cosec(', 'csc(')
          .replaceAll('PreAns', '($preAns)')
          .replaceAll('Ans', '($ans)')
          .replaceAll('π', '(${math.pi})')
          .replaceAllMapped(RegExp(r'\bpi\b'), (_) => '(${math.pi})');

      if (exprText.isEmpty) {
        throw ArgumentError('กรุณากรอกนิพจน์ทางวิทยาศาสตร์');
      }

      // Auto-close unclosed parentheses for mobile keypad ergonomics
      final openParens = '('.allMatches(exprText).length;
      final closeParens = ')'.allMatches(exprText).length;
      if (openParens > closeParens) {
        exprText += ')' * (openParens - closeParens);
      }

      // Inline permutation / combination: 5P2, 5C2 (before uppercase variable substitution)
      exprText = exprText.replaceAllMapped(
        RegExp(r'(\d+)\s*P\s*(\d+)'),
        (m) {
          final n = int.tryParse(m.group(1)!);
          final r = int.tryParse(m.group(2)!);
          if (n == null || r == null) {
            throw ArgumentError('ค่า nPr เกินขอบเขต');
          }
          return '(${nPr(n, r)})';
        },
      );
      exprText = exprText.replaceAllMapped(
        RegExp(r'(\d+)\s*C\s*(\d+)'),
        (m) {
          final n = int.tryParse(m.group(1)!);
          final r = int.tryParse(m.group(2)!);
          if (n == null || r == null) {
            throw ArgumentError('ค่า nCr เกินขอบเขต');
          }
          return '(${nCr(n, r)})';
        },
      );

      // Substitute Casio stored variables: A, B, C, D, E, F, X, Y, M (standalone uppercase or lowercase x/y)
      if (variables.isNotEmpty) {
        for (final entry in variables.entries) {
          final key = RegExp.escape(entry.key);
          final val = entry.value;
          // Insert implicit mult if preceded by a digit (e.g. 2A -> 2*(val))
          exprText = exprText.replaceAllMapped(
            RegExp('(?<![a-zA-Z_])$key(?![a-zA-Z0-9_])'),
            (m) {
              final beforeIsDigit =
                  m.start > 0 && RegExp(r'\d').hasMatch(exprText[m.start - 1]);
              return beforeIsDigit ? '*($val)' : '($val)';
            },
          );
        }
      }

      // Handle percentage e.g. 50% -> (50/100) only when % is not followed by an operand
      exprText = exprText.replaceAllMapped(
        RegExp(r'(\d+(?:\.\d+)?)%(?![\d(a-zA-Zπ])'),
        (m) => '((${m.group(1)})/100)',
      );

      // Convert explicit `mod` keyword to modulo operator `%` after percentage handling
      exprText = exprText.replaceAllMapped(
        RegExp(r'\bmod\b', caseSensitive: false),
        (_) => '%',
      );

      // Handle integer factorial e.g. 5! (reject decimal factorials like 2.5!)
      if (RegExp(r'\d+\.\d+!').hasMatch(exprText)) {
        throw ArgumentError('แฟกทอเรียลรองรับเฉพาะจำนวนเต็ม >= 0');
      }
      exprText = exprText.replaceAllMapped(
        RegExp(r'(?<![\d.])(\d+)!'),
        (m) {
          final n = int.tryParse(m.group(1)!);
          if (n == null || n < 0 || n > 170) {
            throw ArgumentError('แฟกทอเรียลรองรับเฉพาะจำนวนเต็ม 0 ถึง 170');
          }
          return '(${factorial(n)})';
        },
      );

      // Handle Euler's constant `e` (supports `2e`, `3e^(2)` while preserving `1e-5` / `1e+10`)
      exprText = exprText.replaceAllMapped(
        RegExp(r'(?<![a-zA-Z_])e(?![a-zA-Z0-9_])'),
        (m) {
          final idx = m.start;
          final after =
              idx + 1 < exprText.length ? exprText.substring(idx + 1) : '';
          final beforeIsDigit =
              idx > 0 && RegExp(r'\d').hasMatch(exprText[idx - 1]);
          final afterIsSignedExp = RegExp(r'^[+-]?\d').hasMatch(after);
          if (beforeIsDigit && afterIsSignedExp) {
            return 'e';
          }
          return '(${math.e})';
        },
      );

      // Insert implicit multiplication: 2(3), )(, (3)2, 2sin(30), )sin(30)
      exprText = exprText
          .replaceAllMapped(RegExp(r'(\d|\))\s*\('), (m) => '${m.group(1)}*(')
          .replaceAllMapped(RegExp(r'\)\s*(\d)'), (m) => ')*${m.group(1)}')
          .replaceAllMapped(
            RegExp(
              r'(\d|\))\s*(sin|cos|tan|sec|csc|cot|asin|acos|atan|asec|acsc|acot|sinh|cosh|tanh|ln|lg|log|sqrt|cbrt|abs)\(',
            ),
            (m) => '${m.group(1)}*${m.group(2)}(',
          );

      double evalInner(String arg) => evaluate(
            arg,
            unit: unit,
            ans: ans,
            preAns: preAns,
            variables: variables,
          );

      // Evaluate cbrt(arg) numerically so negative cube roots like ³√(-27) = -3 work cleanly
      exprText = _rewriteFunctionCall(exprText, 'cbrt', (arg) {
        final v = evalInner(arg);
        final root = v < 0
            ? -math.pow(-v, 1.0 / 3.0).toDouble()
            : math.pow(v, 1.0 / 3.0).toDouble();
        return '($root)';
      });

      // Evaluate hyperbolic functions numerically to prevent Inf/Inf overflow
      exprText = _rewriteFunctionCall(exprText, 'sinh', (arg) {
        final x = evalInner(arg);
        return '(${(math.exp(x) - math.exp(-x)) / 2.0})';
      });
      exprText = _rewriteFunctionCall(exprText, 'cosh', (arg) {
        final x = evalInner(arg);
        return '(${(math.exp(x) + math.exp(-x)) / 2.0})';
      });
      exprText = _rewriteFunctionCall(exprText, 'tanh', (arg) {
        final x = evalInner(arg);
        if (x > 20) return '(1.0)';
        if (x < -20) return '(-1.0)';
        final e2x = math.exp(2.0 * x);
        return '(${(e2x - 1.0) / (e2x + 1.0)})';
      });

      // Rewrite single-argument lg(x) and log(x) to base-10 log; keep 2-arg log(base, x)
      exprText = _rewriteFunctionCall(
        exprText,
        'lg',
        (arg) => '(ln($arg)/ln(10))',
      );
      exprText = _rewriteFunctionCall(
        exprText,
        'log',
        (arg) => _hasTopLevelComma(arg) ? 'log($arg)' : '(ln($arg)/ln(10))',
      );

      // Angle conversion factors
      final toRad = switch (unit) {
        AngleUnit.deg => math.pi / 180.0,
        AngleUnit.rad => 1.0,
        AngleUnit.grad => math.pi / 200.0,
      };
      final fromRad = 1.0 / toRad;

      // Reciprocal trig: sec, csc (cosec), cot
      exprText = _rewriteFunctionCall(exprText, 'sec', (arg) {
        final rad = evalInner(arg) * toRad;
        final c = math.cos(rad);
        if (c.abs() < 1e-12) throw ArgumentError('sec ไม่นิยามที่มุมนี้ (cos = 0)');
        return '(${1.0 / c})';
      });
      exprText = _rewriteFunctionCall(exprText, 'csc', (arg) {
        final rad = evalInner(arg) * toRad;
        final s = math.sin(rad);
        if (s.abs() < 1e-12) {
          throw ArgumentError('cosec ไม่นิยามที่มุมนี้ (sin = 0)');
        }
        return '(${1.0 / s})';
      });
      exprText = _rewriteFunctionCall(exprText, 'cot', (arg) {
        final rad = evalInner(arg) * toRad;
        final s = math.sin(rad);
        if (s.abs() < 1e-12) throw ArgumentError('cot ไม่นิยามที่มุมนี้ (sin = 0)');
        return '(${math.cos(rad) / s})';
      });

      // Inverse trig & inverse reciprocal trig
      exprText = _rewriteFunctionCall(exprText, 'asin', (arg) {
        final v = evalInner(arg);
        if (v < -1.0 || v > 1.0) {
          throw ArgumentError('ค่าใน sin⁻¹ ต้องอยู่ระหว่าง -1 ถึง 1');
        }
        return '(${math.asin(v) * fromRad})';
      });
      exprText = _rewriteFunctionCall(exprText, 'acos', (arg) {
        final v = evalInner(arg);
        if (v < -1.0 || v > 1.0) {
          throw ArgumentError('ค่าใน cos⁻¹ ต้องอยู่ระหว่าง -1 ถึง 1');
        }
        return '(${math.acos(v) * fromRad})';
      });
      exprText = _rewriteFunctionCall(exprText, 'atan', (arg) {
        final v = evalInner(arg);
        return '(${math.atan(v) * fromRad})';
      });
      exprText = _rewriteFunctionCall(exprText, 'asec', (arg) {
        final v = evalInner(arg);
        if (v.abs() < 1.0) {
          throw ArgumentError('ค่าใน sec⁻¹ ต้องมี |x| >= 1');
        }
        return '(${math.acos(1.0 / v) * fromRad})';
      });
      exprText = _rewriteFunctionCall(exprText, 'acsc', (arg) {
        final v = evalInner(arg);
        if (v.abs() < 1.0) {
          throw ArgumentError('ค่าใน cosec⁻¹ ต้องมี |x| >= 1');
        }
        return '(${math.asin(1.0 / v) * fromRad})';
      });
      exprText = _rewriteFunctionCall(exprText, 'acot', (arg) {
        final v = evalInner(arg);
        if (v.abs() < 1e-12) {
          return '(${(math.pi / 2.0) * fromRad})';
        }
        var rad = math.atan(1.0 / v);
        if (rad < 0) rad += math.pi;
        return '(${rad * fromRad})';
      });

      if (toRad != 1.0) {
        for (final fn in ['sin', 'cos', 'tan']) {
          exprText = _rewriteFunctionCall(
            exprText,
            fn,
            (arg) => '$fn(($arg)*$toRad)',
          );
        }
      }

      final parser = Parser();
      final expr = parser.parse(exprText);
      final cm = ContextModel();
      final result = expr.evaluate(EvaluationType.REAL, cm);
      if (result is! num) {
        throw ArgumentError('รูปแบบนิพจน์ไม่ถูกต้อง');
      }
      final d = result.toDouble();
      if (d.isNaN || d.isInfinite) {
        throw ArgumentError('ผลลัพธ์ไม่นิยามหรือหารด้วย 0');
      }
      return d;
    } on ArgumentError {
      rethrow;
    } catch (_) {
      throw ArgumentError('ไม่สามารถคำนวณนิพจน์นี้ได้ กรุณาตรวจสอบไวยากรณ์');
    }
  }

  /// Recursive balanced-parenthesis function call rewriter (handles nested same-name calls).
  static String _rewriteFunctionCall(
    String input,
    String fnName,
    String Function(String innerArg) transform,
  ) {
    final pattern = RegExp('(?<![a-zA-Z0-9_])$fnName\\(');
    var text = input;
    var searchStart = 0;

    while (searchStart < text.length) {
      final matches = pattern.allMatches(text, searchStart);
      if (matches.isEmpty) break;
      final match = matches.first;
      final fnStart = match.start;
      final openIdx = match.end - 1;
      var depth = 0;
      var closeIdx = -1;
      for (var i = openIdx; i < text.length; i++) {
        if (text[i] == '(') depth++;
        if (text[i] == ')') {
          depth--;
          if (depth == 0) {
            closeIdx = i;
            break;
          }
        }
      }
      if (closeIdx == -1) break;
      final rawInner = text.substring(openIdx + 1, closeIdx);
      final rewrittenInner = _rewriteFunctionCall(rawInner, fnName, transform);
      final replaced = transform(rewrittenInner);
      text =
          text.substring(0, fnStart) + replaced + text.substring(closeIdx + 1);
      searchStart = fnStart + replaced.length;
    }
    return text;
  }

  static bool _hasTopLevelComma(String s) {
    var depth = 0;
    for (var i = 0; i < s.length; i++) {
      if (s[i] == '(') depth++;
      if (s[i] == ')') depth--;
      if (s[i] == ',' && depth == 0) return true;
    }
    return false;
  }

  /// Symbolic derivative with respect to `x` using math_expressions.
  static String differentiate(String raw) {
    var cleaned = raw
        .trim()
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('√(', 'sqrt(')
        .replaceAll('π', '(${math.pi})');
    if (cleaned.isEmpty) {
      throw ArgumentError('กรุณากรอกฟังก์ชันของ x เพื่อหาอนุพันธ์');
    }
    final openParens = '('.allMatches(cleaned).length;
    final closeParens = ')'.allMatches(cleaned).length;
    if (openParens > closeParens) {
      cleaned += ')' * (openParens - closeParens);
    }
    cleaned = cleaned
        .replaceAllMapped(RegExp(r'(\d)\s*x\b'), (m) => '${m.group(1)}*x')
        .replaceAllMapped(RegExp(r'(\d|\))\s*\('), (m) => '${m.group(1)}*(');
    cleaned = _rewriteFunctionCall(cleaned, 'lg', (arg) => '(ln($arg)/ln(10))');
    try {
      final parser = Parser();
      final expr = parser.parse(cleaned);
      final derived = expr.derive('x').simplify();
      return derived.toString();
    } catch (_) {
      throw ArgumentError('ไม่สามารถหาอนุพันธ์ของนิพจน์นี้ได้');
    }
  }

  static double factorial(int n) {
    if (n < 0) {
      throw ArgumentError('แฟกทอเรียลต้องเป็นจำนวนเต็ม >= 0');
    }
    if (n > 170) {
      throw ArgumentError('ค่าเกินขีดจำกัด (สูงสุด 170!)');
    }
    double res = 1.0;
    for (var i = 2; i <= n; i++) {
      res *= i;
    }
    return res;
  }

  static double nPr(int n, int r) {
    if (n < 0 || r < 0 || r > n) {
      throw ArgumentError('ต้องเป็น 0 <= r <= n');
    }
    return factorial(n) / factorial(n - r);
  }

  static double nCr(int n, int r) {
    if (n < 0 || r < 0 || r > n) {
      throw ArgumentError('ต้องเป็น 0 <= r <= n');
    }
    return factorial(n) / (factorial(r) * factorial(n - r));
  }

  /// Formats scientific result cleanly without eating tiny scientific values like `1e-15`.
  static String formatResult(double value) {
    if (value == 0.0) return '0';
    if (value.abs() >= 1e10 || value.abs() < 1e-6) {
      return value
          .toStringAsExponential(6)
          .replaceFirst(RegExp(r'\.?0+e'), 'e');
    }
    if ((value - value.roundToDouble()).abs() < 1e-10) {
      return value.round().toString();
    }
    var s = value.toStringAsFixed(9);
    s = s.replaceFirst(RegExp(r'\.?0+$'), '');
    return s;
  }

  /// Approximates a decimal as a reduced improper fraction `p/q` for Casio `S⇔D`.
  static String? toFractionString(double value, {int maxDenominator = 10000}) {
    final pair = _bestFraction(value, maxDenominator: maxDenominator);
    if (pair == null) return null;
    final sign = value < 0 ? '-' : '';
    return '$sign${pair.$1}/${pair.$2}';
  }

  /// Approximates a decimal as a mixed fraction `w p/q` (e.g. `2 1/2`) for Casio `x y/z`.
  static String? toMixedFractionString(
    double value, {
    int maxDenominator = 10000,
  }) {
    final pair = _bestFraction(value, maxDenominator: maxDenominator);
    if (pair == null) return null;
    final sign = value < 0 ? '-' : '';
    final whole = pair.$1 ~/ pair.$2;
    final rem = pair.$1 % pair.$2;
    if (whole == 0) return '$sign$rem/${pair.$2}';
    return '$sign$whole $rem/${pair.$2}';
  }

  static (int, int)? _bestFraction(
    double value, {
    int maxDenominator = 10000,
  }) {
    if (!value.isFinite) return null;
    if ((value - value.roundToDouble()).abs() < 1e-10) return null;

    final x = value.abs();
    if (x > 1e9 || x < 1e-7) return null;

    var h1 = 1;
    var h2 = 0;
    var k1 = 0;
    var k2 = 1;
    var b = x;

    for (var i = 0; i < 20; i++) {
      final a = b.floor();
      final h = a * h1 + h2;
      final k = a * k1 + k2;
      if (k > maxDenominator) break;
      h2 = h1;
      h1 = h;
      k2 = k1;
      k1 = k;
      if (k1 > 1 && (x - h1 / k1).abs() < 1e-9) {
        return (h1, k1);
      }
      final rem = b - a;
      if (rem < 1e-12) break;
      b = 1.0 / rem;
    }

    if (k1 > 1 && (x - h1 / k1).abs() < 1e-7) {
      return (h1, k1);
    }
    return null;
  }
}
