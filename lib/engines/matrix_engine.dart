import 'package:equations/equations.dart';

class MatrixEngine {
  static RealMatrix fromList(List<List<double>> data) {
    if (data.isEmpty || data.first.isEmpty) {
      throw ArgumentError('เมทริกซ์ต้องไม่ว่าง');
    }
    final rows = data.length;
    final cols = data.first.length;
    final flat = <double>[];
    for (final row in data) {
      if (row.length != cols) {
        throw ArgumentError('จำนวนคอลัมน์ในแต่ละแถวต้องเท่ากัน');
      }
      flat.addAll(row);
    }
    return RealMatrix.fromFlattenedData(
      rows: rows,
      columns: cols,
      data: flat,
    );
  }

  static RealMatrix add(RealMatrix a, RealMatrix b) {
    if (a.rowCount != b.rowCount || a.columnCount != b.columnCount) {
      throw ArgumentError('ขนาดเมทริกซ์ A และ B ต้องเท่ากันสำหรับการบวก');
    }
    return a + b;
  }

  static RealMatrix subtract(RealMatrix a, RealMatrix b) {
    if (a.rowCount != b.rowCount || a.columnCount != b.columnCount) {
      throw ArgumentError('ขนาดเมทริกซ์ A และ B ต้องเท่ากันสำหรับการลบ');
    }
    return a - b;
  }

  static RealMatrix multiply(RealMatrix a, RealMatrix b) {
    if (a.columnCount != b.rowCount) {
      throw ArgumentError('จำนวนคอลัมน์ของ A ต้องเท่ากับจำนวนแถวของ B');
    }
    return a * b;
  }

  static double determinant(RealMatrix a) {
    if (!a.isSquareMatrix) {
      throw ArgumentError('ต้องเป็นเมทริกซ์จัตุรัสเพื่อหา determinant');
    }
    return a.determinant();
  }

  static double trace(RealMatrix a) {
    if (!a.isSquareMatrix) {
      throw ArgumentError('ต้องเป็นเมทริกซ์จัตุรัสเพื่อหา trace');
    }
    return a.trace();
  }

  static RealMatrix transpose(RealMatrix a) => a.transpose();

  /// Computes matrix inverse with explicit singular matrix guard (`det == 0`).
  static RealMatrix inverse(RealMatrix a) {
    if (!a.isSquareMatrix) {
      throw ArgumentError('ต้องเป็นเมทริกซ์จัตุรัสเพื่อหาเมทริกซ์ผกผัน');
    }
    final det = a.determinant();
    if (det.abs() < 1e-12) {
      throw ArgumentError('เมทริกซ์เอกฐาน (det = 0) ไม่สามารถหา Inverse ได้');
    }
    return a.inverse();
  }

  static List<RealMatrix> luDecomposition(RealMatrix a) {
    if (!a.isSquareMatrix) {
      throw ArgumentError('ต้องเป็นเมทริกซ์จัตุรัสสำหรับ LU Decomposition');
    }
    final det = a.determinant();
    if (det.abs() < 1e-12) {
      throw ArgumentError('เมทริกซ์เอกฐาน (det = 0) ไม่สามารถแยก LU ได้');
    }
    return a.luDecomposition();
  }

  static List<Complex> eigenvalues(RealMatrix a) {
    if (!a.isSquareMatrix) {
      throw ArgumentError('ต้องเป็นเมทริกซ์จัตุรัสเพื่อหา Eigenvalues');
    }
    return a.eigenvalues();
  }

  /// Solves linear system `Ax = b` using `A⁻¹ * b` with singular matrix guard (`det == 0`).
  static List<double> solveLinearSystem(RealMatrix a, List<double> b) {
    if (!a.isSquareMatrix) {
      throw ArgumentError('เมทริกซ์ A ต้องเป็นเมทริกซ์จัตุรัสสำหรับ Ax = b');
    }
    if (b.length != a.rowCount) {
      throw ArgumentError('ขนาดเวกเตอร์ b ต้องเท่ากับจำนวนแถวของ A');
    }
    final invA = inverse(a);
    final bCol = RealMatrix.fromFlattenedData(
      rows: b.length,
      columns: 1,
      data: b,
    );
    final xMat = invA * bCol;
    return List<double>.generate(b.length, (i) => xMat(i, 0));
  }

  static String formatMatrix(RealMatrix m, {int decimals = 3}) {
    final buf = StringBuffer();
    for (var r = 0; r < m.rowCount; r++) {
      buf.write('[ ');
      for (var c = 0; c < m.columnCount; c++) {
        final v = m(r, c);
        final clean = v.abs() < 1e-12 ? 0.0 : v;
        buf.write(clean.toStringAsFixed(decimals));
        if (c < m.columnCount - 1) buf.write(',  ');
      }
      buf.writeln(' ]');
    }
    return buf.toString().trimRight();
  }
}
