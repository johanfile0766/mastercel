import 'dart:math' as math;
import 'package:equations/equations.dart' as eq;
import 'graphing_engine.dart';

class ComplexValue {
  final double real;
  final double imag;

  const ComplexValue(this.real, [this.imag = 0]);

  bool get isReal => imag.abs() < 1e-9;

  String format({int decimals = 3}) {
    final r = _cleanZero(real).toStringAsFixed(decimals);
    if (isReal) return r;
    final iAbs = _cleanZero(imag.abs()).toStringAsFixed(decimals);
    final sign = imag >= 0 ? '+' : '-';
    return '$r $sign ${iAbs}i';
  }

  static double _cleanZero(double v) => v.abs() < 1e-12 ? 0.0 : v;
}

class PolynomialSolution {
  final int degree;
  final List<ComplexValue> roots;
  final double? discriminant;
  final double? vertexX;
  final double? vertexY;
  final String graphExpression;

  const PolynomialSolution({
    required this.degree,
    required this.roots,
    this.discriminant,
    this.vertexX,
    this.vertexY,
    required this.graphExpression,
  });
}

class LinearSystemSolution {
  final List<double> values;
  final double determinant;

  const LinearSystemSolution({
    required this.values,
    required this.determinant,
  });
}

class StatsSummary {
  final int count;
  final double mean;
  final double median;
  final double variance; // sample variance if count > 1 else 0
  final double standardDeviation; // sample SD
  final double populationStandardDeviation;
  final double? slope;
  final double? intercept;
  final double? rSquared;

  const StatsSummary({
    required this.count,
    required this.mean,
    required this.median,
    required this.variance,
    required this.standardDeviation,
    required this.populationStandardDeviation,
    this.slope,
    this.intercept,
    this.rSquared,
  });
}

/// Solves linear (ax + b = 0).
PolynomialSolution solveLinear(double a, double b) {
  if (a.abs() < 1e-12) {
    throw ArgumentError('สัมประสิทธิ์ a ต้องไม่เป็น 0');
  }
  return PolynomialSolution(
    degree: 1,
    roots: [ComplexValue(-b / a)],
    graphExpression: '$a*x + ($b)',
  );
}

/// Solves quadratic (ax^2 + bx + c = 0) with discriminant, vertex, and complex roots.
PolynomialSolution solveQuadratic(double a, double b, double c) {
  if (a.abs() < 1e-12) {
    return solveLinear(b, c);
  }
  final disc = b * b - 4 * a * c;
  final vx = -b / (2 * a);
  final vy = a * vx * vx + b * vx + c;

  final List<ComplexValue> roots;
  if (disc > 0) {
    final sqrtD = math.sqrt(disc);
    roots = [
      ComplexValue((-b + sqrtD) / (2 * a)),
      ComplexValue((-b - sqrtD) / (2 * a)),
    ];
  } else if (disc.abs() < 1e-12) {
    roots = [ComplexValue(vx)];
  } else {
    final imag = math.sqrt(-disc) / (2 * a);
    roots = [
      ComplexValue(vx, imag.abs()),
      ComplexValue(vx, -imag.abs()),
    ];
  }

  return PolynomialSolution(
    degree: 2,
    roots: roots,
    discriminant: disc,
    vertexX: vx,
    vertexY: vy,
    graphExpression: '$a*x^2 + ($b)*x + ($c)',
  );
}

/// Solves cubic (ax^3 + bx^2 + cx + d = 0) using Cardano / trigonometric method.
PolynomialSolution solveCubic(double a, double b, double c, double d) {
  if (a.abs() < 1e-12) {
    return solveQuadratic(b, c, d);
  }

  // Normalize to x^3 + B x^2 + C x + D = 0
  final bb = b / a;
  final cc = c / a;
  final dd = d / a;

  // Depressed cubic: t^3 + p t + q = 0 where x = t - bb / 3
  final p = cc - (bb * bb) / 3.0;
  final q = (2.0 * bb * bb * bb) / 27.0 - (bb * cc) / 3.0 + dd;
  final shift = bb / 3.0;
  final delta = (q * q) / 4.0 + (p * p * p) / 27.0;

  final List<ComplexValue> roots;
  if (delta > 1e-12) {
    final sqrtDelta = math.sqrt(delta);
    final u = _cbrt(-q / 2.0 + sqrtDelta);
    final v = _cbrt(-q / 2.0 - sqrtDelta);
    final r1 = u + v - shift;
    final realPart = -(u + v) / 2.0 - shift;
    final imagPart = (math.sqrt(3) / 2.0) * (u - v);
    roots = [
      ComplexValue(r1),
      ComplexValue(realPart, imagPart.abs()),
      ComplexValue(realPart, -imagPart.abs()),
    ];
  } else if (delta.abs() <= 1e-12) {
    if (q.abs() <= 1e-12) {
      roots = [ComplexValue(-shift)];
    } else {
      final u = _cbrt(-q / 2.0);
      roots = [
        ComplexValue(2.0 * u - shift),
        ComplexValue(-u - shift),
        ComplexValue(-u - shift),
      ];
    }
  } else {
    // Three distinct real roots
    final rho = math.sqrt(-(p * p * p) / 27.0);
    final cosArg = (-q / (2.0 * rho)).clamp(-1.0, 1.0);
    final phi = math.acos(cosArg);
    final m = 2.0 * math.sqrt(-p / 3.0);
    roots = [
      ComplexValue(m * math.cos(phi / 3.0) - shift),
      ComplexValue(m * math.cos((phi + 2.0 * math.pi) / 3.0) - shift),
      ComplexValue(m * math.cos((phi + 4.0 * math.pi) / 3.0) - shift),
    ];
  }

  return PolynomialSolution(
    degree: 3,
    roots: roots,
    graphExpression: '$a*x^3 + ($b)*x^2 + ($c)*x + ($d)',
  );
}

double _cbrt(double x) =>
    x < 0 ? -math.pow(-x, 1 / 3).toDouble() : math.pow(x, 1 / 3).toDouble();

/// Solves quartic (ax^4 + bx^3 + cx^2 + dx + e = 0) using `equations` Quartic solver.
PolynomialSolution solveQuartic(
  double a,
  double b,
  double c,
  double d,
  double e,
) {
  if (a.abs() < 1e-12) {
    return solveCubic(b, c, d, e);
  }
  final solver = eq.Quartic(
    a: eq.Complex.fromReal(a),
    b: eq.Complex.fromReal(b),
    c: eq.Complex.fromReal(c),
    d: eq.Complex.fromReal(d),
    e: eq.Complex.fromReal(e),
  );
  final roots = solver
      .solutions()
      .map((r) => ComplexValue(r.real, r.imaginary))
      .toList(growable: false);
  return PolynomialSolution(
    degree: 4,
    roots: roots,
    graphExpression: '$a*x^4 + ($b)*x^3 + ($c)*x^2 + ($d)*x + ($e)',
  );
}

/// Numerical root finder on [a, b] using Brent's method (with bisection fallback).
double findNumericalRootBrent({
  required String expression,
  required double lowerBound,
  required double upperBound,
  double tolerance = 1e-9,
  int maxIterations = 100,
}) {
  if (!lowerBound.isFinite || !upperBound.isFinite || lowerBound >= upperBound) {
    throw ArgumentError('ช่วง [a, b] ไม่ถูกต้อง (a ต้องน้อยกว่า b)');
  }
  final fn = CompiledFunction.compile(expression);
  var a = lowerBound;
  var b = upperBound;
  final faInit = fn.evaluate(a);
  final fbInit = fn.evaluate(b);
  if (faInit == null || fbInit == null) {
    throw ArgumentError('ไม่สามารถประเมินค่าฟังก์ชันที่ขอบเขต a หรือ b ได้');
  }
  double fa = faInit;
  double fb = fbInit;
  if (fa.abs() < tolerance) return a;
  if (fb.abs() < tolerance) return b;
  if (fa * fb > 0) {
    throw ArgumentError(
      'f(a) และ f(b) มีเครื่องหมายเดียวกัน กรุณาเลือกช่วง [a, b] ที่คร่อมรากสมการ',
    );
  }

  var c = a;
  var fc = fa;
  var d = b - a;
  var e = d;

  for (var iter = 0; iter < maxIterations; iter++) {
    if (fb * fc > 0) {
      c = a;
      fc = fa;
      d = b - a;
      e = d;
    }
    if (fc.abs() < fb.abs()) {
      a = b;
      b = c;
      c = a;
      fa = fb;
      fb = fc;
      fc = fa;
    }
    final tol1 = 2.0 * 2.220446049250313e-16 * b.abs() + 0.5 * tolerance;
    final xm = 0.5 * (c - b);
    if (xm.abs() <= tol1 || fb.abs() < tolerance) {
      return b;
    }

    if (e.abs() >= tol1 && fa.abs() > fb.abs()) {
      final s = fb / fa;
      double p;
      double q;
      if ((a - c).abs() < 1e-15) {
        p = 2.0 * xm * s;
        q = 1.0 - s;
      } else {
        q = fa / fc;
        final r = fb / fc;
        p = s * (2.0 * xm * q * (q - r) - (b - a) * (r - 1.0));
        q = (q - 1.0) * (r - 1.0) * (s - 1.0);
      }
      if (p > 0) {
        q = -q;
      }
      p = p.abs();
      final min1 = 3.0 * xm * q - (tol1 * q).abs();
      final min2 = (e * q).abs();
      if (2.0 * p < (min1 < min2 ? min1 : min2)) {
        e = d;
        d = p / q;
      } else {
        d = xm;
        e = d;
      }
    } else {
      d = xm;
      e = d;
    }

    a = b;
    fa = fb;
    if (d.abs() > tol1) {
      b += d;
    } else {
      b += xm >= 0 ? tol1 : -tol1;
    }
    final nextFb = fn.evaluate(b);
    if (nextFb == null) {
      throw ArgumentError('พบจุดไม่นิยามระหว่างการค้นหารากสมการ');
    }
    fb = nextFb;
  }
  return b;
}

/// Composite Simpson's 1/3 Rule definite integral of `f(x)` on [a, b].
double integrateSimpson({
  required String expression,
  required double lowerBound,
  required double upperBound,
  int intervals = 200,
}) {
  if (!lowerBound.isFinite || !upperBound.isFinite) {
    throw ArgumentError('ขอบเขต [a, b] ต้องเป็นตัวเลขที่ถูกต้อง');
  }
  if (intervals <= 0 || intervals.isOdd) {
    throw ArgumentError('จำนวนช่วงย่อยของ Simpson ต้องเป็นเลขคู่บวก');
  }
  if ((upperBound - lowerBound).abs() < 1e-15) return 0.0;

  final fn = CompiledFunction.compile(expression);
  final h = (upperBound - lowerBound) / intervals;
  final f0 = fn.evaluate(lowerBound);
  final fnEnd = fn.evaluate(upperBound);
  if (f0 == null || fnEnd == null) {
    throw ArgumentError('ไม่สามารถประเมินค่าฟังก์ชันที่ขอบเขต [a, b] ได้');
  }

  var sum = f0 + fnEnd;
  for (var i = 1; i < intervals; i++) {
    final x = lowerBound + i * h;
    final fx = fn.evaluate(x);
    if (fx == null) {
      throw ArgumentError('พบจุดไม่นิยามในช่วงการอินทิเกรตที่ x = ${x.toStringAsFixed(3)}');
    }
    sum += (i.isOdd ? 4.0 : 2.0) * fx;
  }
  return sum * h / 3.0;
}

/// Solves Ax = b using Gaussian elimination with partial pivoting.
/// Guards against singular matrix (`det == 0`).
LinearSystemSolution solveLinearSystem(
  List<List<double>> matrixA,
  List<double> vectorB,
) {
  final n = matrixA.length;
  if (n == 0 || vectorB.length != n) {
    throw ArgumentError('ขนาดเมทริกซ์ A และเวกเตอร์ b ไม่ตรงกัน');
  }
  for (final row in matrixA) {
    if (row.length != n) {
      throw ArgumentError('เมทริกซ์ A ต้องเป็นเมทริกซ์จัตุรัส');
    }
  }

  final aug = List<List<double>>.generate(
    n,
    (i) => [...matrixA[i], vectorB[i]],
  );

  var detSign = 1.0;
  var det = 1.0;

  for (var col = 0; col < n; col++) {
    var pivotRow = col;
    var maxVal = aug[col][col].abs();
    for (var row = col + 1; row < n; row++) {
      final candidate = aug[row][col].abs();
      if (candidate > maxVal) {
        maxVal = candidate;
        pivotRow = row;
      }
    }

    if (maxVal < 1e-12) {
      throw ArgumentError('เมทริกซ์เอกฐาน (det = 0) ไม่มีคำตอบเดียว');
    }

    if (pivotRow != col) {
      final tmp = aug[col];
      aug[col] = aug[pivotRow];
      aug[pivotRow] = tmp;
      detSign = -detSign;
    }

    final pivot = aug[col][col];
    det *= pivot;

    for (var row = col + 1; row < n; row++) {
      final factor = aug[row][col] / pivot;
      for (var k = col; k <= n; k++) {
        aug[row][k] -= factor * aug[col][k];
      }
    }
  }

  det *= detSign;
  if (det.abs() < 1e-12) {
    throw ArgumentError('เมทริกซ์เอกฐาน (det = 0) ไม่มีคำตอบเดียว');
  }

  final x = List<double>.filled(n, 0.0);
  for (var row = n - 1; row >= 0; row--) {
    var sum = aug[row][n];
    for (var col = row + 1; col < n; col++) {
      sum -= aug[row][col] * x[col];
    }
    x[row] = sum / aug[row][row];
  }

  return LinearSystemSolution(values: x, determinant: det);
}

/// Computes summary statistics and optional simple linear regression `y = mx + b`.
StatsSummary calculateStats(List<double> ys, {List<double>? xs}) {
  if (ys.isEmpty) {
    throw ArgumentError('กรุณากรอกข้อมูลอย่างน้อย 1 ค่า');
  }
  final n = ys.length;
  final sum = ys.reduce((a, b) => a + b);
  final mean = sum / n;

  final sorted = List<double>.from(ys)..sort();
  final median = n.isOdd
      ? sorted[n ~/ 2]
      : (sorted[n ~/ 2 - 1] + sorted[n ~/ 2]) / 2.0;

  double variance = 0.0;
  double popVariance = 0.0;
  if (n > 1) {
    var sqSum = 0.0;
    for (final v in ys) {
      final diff = v - mean;
      sqSum += diff * diff;
    }
    variance = sqSum / (n - 1);
    popVariance = sqSum / n;
  }
  final sd = math.sqrt(variance);
  final popSd = math.sqrt(popVariance);

  double? slope;
  double? intercept;
  double? rSquared;

  if (xs != null && xs.isNotEmpty) {
    if (xs.length != ys.length) {
      throw ArgumentError('จำนวนข้อมูล X และ Y ต้องเท่ากัน');
    }
    if (n >= 2) {
      final meanX = xs.reduce((a, b) => a + b) / n;
      var sxx = 0.0;
      var sxy = 0.0;
      var syy = 0.0;
      for (var i = 0; i < n; i++) {
        final dx = xs[i] - meanX;
        final dy = ys[i] - mean;
        sxx += dx * dx;
        sxy += dx * dy;
        syy += dy * dy;
      }
      if (sxx.abs() > 1e-12) {
        slope = sxy / sxx;
        intercept = mean - slope * meanX;
        rSquared = syy.abs() > 1e-12 ? (sxy * sxy) / (sxx * syy) : 1.0;
      }
    }
  }

  return StatsSummary(
    count: n,
    mean: mean,
    median: median,
    variance: variance,
    standardDeviation: sd,
    populationStandardDeviation: popSd,
    slope: slope,
    intercept: intercept,
    rSquared: rSquared,
  );
}
