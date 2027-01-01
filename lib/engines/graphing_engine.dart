import 'dart:math' as math;
import 'package:math_expressions/math_expressions.dart';

/// Compiled 2D math expression compiled ONCE on edit (never inside `paint()`).
/// Supports BOTH explicit `f(x)` (and `y = f(x)`) AND implicit equations `F(x, y) = 0`
/// such as hyperbolas (`5y^2 - 3x^2 = 4`), circles (`x^2 + y^2 = 9`), and ellipses.
class CompiledFunction {
  final String rawExpression;
  final bool isImplicit;
  final Expression _expression;
  final Variable _xVar;
  final Variable _yVar;
  final ContextModel _context;

  CompiledFunction._({
    required this.rawExpression,
    required this.isImplicit,
    required Expression expression,
    required Variable xVar,
    required Variable yVar,
    required ContextModel context,
  })  : _expression = expression,
        _xVar = xVar,
        _yVar = yVar,
        _context = context;

  /// Normalizes symbols and inserts implicit multiplication (`5y^2` -> `5*y^2`, `3x^2` -> `3*x^2`).
  static String _normalizeExpr(String raw) {
    var cleaned = raw
        .trim()
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('π', '(${math.pi})')
        .replaceAllMapped(RegExp(r'\bpi\b'), (_) => '(${math.pi})');

    // Replace standalone `e` constant without touching function names like `exp`
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'(?<![a-zA-Z0-9_])e(?![a-zA-Z0-9_])'),
      (_) => '(${math.e})',
    );

    // Insert implicit multiplication: 5y -> 5*y, 2xy -> 2*x*y, 2sin(x) -> 2*sin(x), (x)(y) -> (x)*(y)
    cleaned = cleaned
        .replaceAllMapped(RegExp(r'(\d)\s*([a-zA-Z])'), (m) => '${m.group(1)}*${m.group(2)}')
        .replaceAllMapped(RegExp(r'\b([xyXY])\s*\('), (m) => '${m.group(1)}*(')
        .replaceAllMapped(RegExp(r'(\d|\))\s*\('), (m) => '${m.group(1)}*(')
        .replaceAllMapped(RegExp(r'\)\s*([a-zA-Z\d])'), (m) => ')*${m.group(1)}')
        .replaceAllMapped(RegExp(r'\bxy\b', caseSensitive: false), (_) => 'x*y')
        .replaceAllMapped(RegExp(r'\byx\b', caseSensitive: false), (_) => 'y*x')
        .replaceAll('X', 'x')
        .replaceAll('Y', 'y');

    return cleaned;
  }

  /// Compiles a raw expression or equation string.
  /// - `sin(x)` or `y = x^2 - 4` -> explicit `f(x)` (`isImplicit == false`)
  /// - `5y^2 - 3x^2 = 4` or `x^2 + y^2 - 9` -> implicit `F(x, y) = 0` (`isImplicit == true`)
  factory CompiledFunction.compile(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('กรุณากรอกฟังก์ชัน f(x) หรือสมการ เช่น 5y^2 - 3x^2 = 4');
    }

    bool implicit = false;
    String exprToParse;

    if (trimmed.contains('=')) {
      final parts = trimmed.split('=');
      if (parts.length != 2 || parts[0].trim().isEmpty || parts[1].trim().isEmpty) {
        throw ArgumentError('รูปแบบสมการ "=" ไม่ถูกต้อง (ควรมีด้านซ้ายและขวาอย่างละ 1 ข้าง)');
      }
      final lhs = parts[0].trim();
      final rhs = parts[1].trim();
      final normRhs = _normalizeExpr(rhs);
      final lhsLower = lhs.toLowerCase();
      final rhsHasY = RegExp(r'\by\b').hasMatch(normRhs);

      if ((lhsLower == 'y' || lhsLower == 'f(x)') && !rhsHasY) {
        implicit = false;
        exprToParse = normRhs;
      } else {
        implicit = true;
        exprToParse = '(${_normalizeExpr(lhs)}) - ($normRhs)';
      }
    } else {
      exprToParse = _normalizeExpr(trimmed);
      implicit = RegExp(r'\by\b').hasMatch(exprToParse);
    }

    try {
      final parser = Parser();
      final expr = parser.parse(exprToParse);
      final xVar = Variable('x');
      final yVar = Variable('y');
      final cm = ContextModel()
        ..bindVariable(xVar, Number(1.0))
        ..bindVariable(yVar, Number(1.0));
      // Smoke test evaluation to catch unknown identifiers early
      expr.evaluate(EvaluationType.REAL, cm);
      return CompiledFunction._(
        rawExpression: trimmed,
        isImplicit: implicit,
        expression: expr,
        xVar: xVar,
        yVar: yVar,
        context: cm,
      );
    } catch (_) {
      throw ArgumentError('ไม่สามารถคอมไพล์สมการ "$raw" ได้ กรุณาตรวจสอบไวยากรณ์');
    }
  }

  /// Evaluates explicit `f(x)` (or `F(x, 0)` if implicit).
  double? evaluate(double x) => evaluateXY(x, 0.0);

  /// Evaluates `F(x, y)`. Returns `null` if NaN, infinite, or evaluation throws.
  double? evaluateXY(double x, double y) {
    try {
      _context.bindVariable(_xVar, Number(x));
      _context.bindVariable(_yVar, Number(y));
      final val = _expression.evaluate(EvaluationType.REAL, _context);
      if (val is! num) return null;
      final d = val.toDouble();
      if (d.isNaN || d.isInfinite) return null;
      return d;
    } catch (_) {
      return null;
    }
  }

  /// Finds approximate X-intercepts in [xMin, xMax] via sign-change + bisection.
  /// Works for both explicit `f(x) = 0` and implicit `F(x, 0) = 0`.
  List<double> findXIntercepts(
    double xMin,
    double xMax, {
    int samples = 300,
    double maxJump = 100.0,
  }) {
    if (xMax <= xMin || samples < 2) return const [];
    final intercepts = <double>[];
    final step = (xMax - xMin) / samples;
    double? prevX;
    double? prevY;

    for (var i = 0; i <= samples; i++) {
      final x = xMin + i * step;
      final y = evaluate(x);
      if (y != null && prevY != null && prevX != null) {
        if ((y - prevY).abs() < maxJump) {
          if (y.abs() < 1e-9) {
            _addUniqueRoot(intercepts, x);
          } else if ((prevY < 0 && y > 0) || (prevY > 0 && y < 0)) {
            final root = _bisect(prevX, x, prevY, y);
            if (root != null) _addUniqueRoot(intercepts, root);
          }
        }
      }
      prevX = x;
      prevY = y;
    }
    return intercepts;
  }

  double? _bisect(double a, double b, double fa, double fb) {
    var lo = a;
    var hi = b;
    var flo = fa;
    for (var iter = 0; iter < 24; iter++) {
      final mid = (lo + hi) * 0.5;
      final fmid = evaluate(mid);
      if (fmid == null) return null;
      if (fmid.abs() < 1e-9) return mid;
      if ((flo < 0 && fmid < 0) || (flo > 0 && fmid > 0)) {
        lo = mid;
        flo = fmid;
      } else {
        hi = mid;
      }
    }
    final res = (lo + hi) * 0.5;
    final fres = evaluate(res);
    if (fres == null || fres.abs() > 1e-2) return null;
    return res;
  }

  static void _addUniqueRoot(List<double> list, double x) {
    for (final existing in list) {
      if ((existing - x).abs() < 1e-3) return;
    }
    list.add(x);
  }
}
