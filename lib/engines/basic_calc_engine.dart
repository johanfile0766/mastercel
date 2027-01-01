import 'package:math_expressions/math_expressions.dart';

/// Evaluates basic arithmetic expressions safely using math_expressions.
/// Supports +, -, *, /, %, parentheses, implicit multiplication (`4(9)-3`),
/// auto-closing parentheses, and Thai-friendly symbols (×, ÷, −).
double evaluateBasicExpression(String raw) {
  var cleaned = raw
      .trim()
      .replaceAll('×', '*')
      .replaceAll('÷', '/')
      .replaceAll('−', '-')
      .replaceAll(',', '');

  if (cleaned.isEmpty) {
    throw ArgumentError('กรุณากรอกนิพจน์ก่อนคำนวณ');
  }

  // Auto-close unclosed parentheses
  final openParens = '('.allMatches(cleaned).length;
  final closeParens = ')'.allMatches(cleaned).length;
  if (openParens > closeParens) {
    cleaned += ')' * (openParens - closeParens);
  }

  // Handle percentage e.g. 50% -> (50/100)
  cleaned = cleaned.replaceAllMapped(
    RegExp(r'(\d+(?:\.\d+)?)%(?![\d(])'),
    (m) => '((${m.group(1)})/100)',
  );

  // Support implicit multiplication: 4(9) -> 4*(9), (2)(3) -> (2)*(3), (9)4 -> (9)*4
  cleaned = cleaned
      .replaceAllMapped(RegExp(r'(\d|\))\s*\('), (m) => '${m.group(1)}*(')
      .replaceAllMapped(RegExp(r'\)\s*(\d)'), (m) => ')*${m.group(1)}');

  try {
    final parser = Parser();
    final expr = parser.parse(cleaned);
    final cm = ContextModel();
    final val = expr.evaluate(EvaluationType.REAL, cm);
    if (val is! num) {
      throw ArgumentError('รูปแบบนิพจน์ไม่ถูกต้อง');
    }
    final d = val.toDouble();
    if (d.isNaN || d.isInfinite) {
      throw ArgumentError('ไม่สามารถหารด้วย 0 หรือผลลัพธ์เกินขอบเขตได้');
    }
    return d;
  } on ArgumentError {
    rethrow;
  } catch (_) {
    throw ArgumentError('รูปแบบสมการไม่ถูกต้อง กรุณาตรวจสอบวงเล็บหรือเครื่องหมาย');
  }
}

String formatBasicResult(double value) {
  if (value.abs() < 1e-12) return '0';
  if ((value - value.roundToDouble()).abs() < 1e-10) {
    return value.round().toString();
  }
  var text = value.toStringAsFixed(8);
  text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  return text;
}
