import 'dart:math' as math;

enum UnitCategory {
  length('ความยาว'),
  mass('มวล'),
  torque('แรงบิด'),
  pressure('ความดัน'),
  temperature('อุณหภูมิ'),
  angle('มุม');

  final String label;
  const UnitCategory(this.label);
}

class ProgrammerUnitEngine {
  /// Parses an integer in base 2, 8, 10, or 16.
  static int parseBase(String raw, int radix) {
    final cleaned = raw.trim().replaceAll('_', '').replaceAll(' ', '');
    if (cleaned.isEmpty) {
      throw ArgumentError('กรุณากรอกค่าตัวเลข');
    }
    final normalized = radix == 16 && cleaned.toLowerCase().startsWith('0x')
        ? cleaned.substring(2)
        : radix == 2 && cleaned.toLowerCase().startsWith('0b')
            ? cleaned.substring(2)
            : cleaned;
    final val = int.tryParse(normalized, radix: radix);
    if (val == null) {
      throw ArgumentError('รูปแบบตัวเลขฐาน $radix ไม่ถูกต้อง');
    }
    return val;
  }

  /// Formats unsigned bit-width representation (8, 16, or 32-bit).
  static Map<String, String> formatBases(int value, {int bitWidth = 32}) {
    final mask = _maskFor(bitWidth);
    final unsigned = value & mask;
    return {
      'BIN': unsigned.toRadixString(2).padLeft(bitWidth, '0'),
      'OCT': unsigned.toRadixString(8),
      'DEC': unsigned.toString(),
      'HEX': unsigned.toRadixString(16).toUpperCase(),
      'TWOS': toTwosComplementSigned(unsigned, bitWidth).toString(),
    };
  }

  static int _maskFor(int bitWidth) {
    return switch (bitWidth) {
      8 => 0xFF,
      16 => 0xFFFF,
      32 => 0xFFFFFFFF,
      _ => throw ArgumentError('รองรับเฉพาะ 8, 16, หรือ 32 บิต'),
    };
  }

  /// Converts an integer into signed Two's Complement within [bitWidth] bits.
  static int toTwosComplementSigned(int value, int bitWidth) {
    final mask = _maskFor(bitWidth);
    final u = value & mask;
    final signBit = 1 << (bitWidth - 1);
    final modulus = bitWidth == 32 ? 0x100000000 : (1 << bitWidth);
    return (u & signBit) != 0 ? u - modulus : u;
  }

  static int bitwiseOp(int a, int b, String op, {int bitWidth = 32}) {
    final mask = _maskFor(bitWidth);
    final ua = a & mask;
    final ub = b & mask;
    if ((op == '<<' || op == '>>') && b < 0) {
      throw ArgumentError('จำนวนบิตที่เลื่อน (Shift) ต้องไม่ติดลบ');
    }
    final raw = switch (op) {
      'AND' => ua & ub,
      'OR' => ua | ub,
      'XOR' => ua ^ ub,
      'NOT' => (~ua) & mask,
      '<<' => (ua << b.clamp(0, bitWidth)) & mask,
      '>>' => ua >> b.clamp(0, bitWidth),
      _ => throw ArgumentError('ตัวดำเนินการ Bitwise ไม่ถูกต้อง: $op'),
    };
    return raw & mask;
  }

  /// Linear Scaling / ADC Map: maps [value] from [inMin..inMax] to [outMin..outMax].
  static double linearMap({
    required double value,
    required double inMin,
    required double inMax,
    required double outMin,
    required double outMax,
  }) {
    if (!value.isFinite ||
        !inMin.isFinite ||
        !inMax.isFinite ||
        !outMin.isFinite ||
        !outMax.isFinite) {
      throw ArgumentError('ค่าที่ใช้ Map ต้องเป็นตัวเลขที่ถูกต้อง');
    }
    final denom = inMax - inMin;
    if (denom.abs() < 1e-12) {
      throw ArgumentError('inMax และ inMin ต้องไม่เท่ากัน (หารด้วย 0)');
    }
    return outMin + ((value - inMin) * (outMax - outMin)) / denom;
  }

  static const Map<UnitCategory, List<String>> unitsByCategory = {
    UnitCategory.length: ['mm', 'cm', 'm', 'km', 'inch', 'ft'],
    UnitCategory.mass: ['g', 'kg', 'lb', 'oz'],
    UnitCategory.torque: ['N·m', 'kgf·cm', 'lbf·ft'],
    UnitCategory.pressure: ['Pa', 'kPa', 'bar', 'psi'],
    UnitCategory.temperature: ['°C', '°F', 'K'],
    UnitCategory.angle: ['deg', 'rad'],
  };

  /// Converts engineering/SI units within the same [UnitCategory].
  static double convertUnit({
    required UnitCategory category,
    required double value,
    required String fromUnit,
    required String toUnit,
  }) {
    if (!value.isFinite) throw ArgumentError('ค่าที่ต้องการแปลงไม่ถูกต้อง');
    if (fromUnit == toUnit) return value;

    if (category == UnitCategory.temperature) {
      final celsius = switch (fromUnit) {
        '°C' => value,
        '°F' => (value - 32.0) * 5.0 / 9.0,
        'K' => value - 273.15,
        _ => throw ArgumentError('หน่วยอุณหภูมิไม่ถูกต้อง'),
      };
      return switch (toUnit) {
        '°C' => celsius,
        '°F' => celsius * 9.0 / 5.0 + 32.0,
        'K' => celsius + 273.15,
        _ => throw ArgumentError('หน่วยอุณหภูมิไม่ถูกต้อง'),
      };
    }

    final toBaseFactors = switch (category) {
      UnitCategory.length => const {
          'mm': 0.001,
          'cm': 0.01,
          'm': 1.0,
          'km': 1000.0,
          'inch': 0.0254,
          'ft': 0.3048,
        },
      UnitCategory.mass => const {
          'g': 0.001,
          'kg': 1.0,
          'lb': 0.45359237,
          'oz': 0.028349523125,
        },
      UnitCategory.torque => const {
          'N·m': 1.0,
          'kgf·cm': 0.0980665,
          'lbf·ft': 1.3558179483,
        },
      UnitCategory.pressure => const {
          'Pa': 1.0,
          'kPa': 1000.0,
          'bar': 100000.0,
          'psi': 6894.757293168,
        },
      UnitCategory.angle => {
          'deg': math.pi / 180.0,
          'rad': 1.0,
        },
      UnitCategory.temperature => const <String, double>{},
    };

    final fromFactor = toBaseFactors[fromUnit];
    final toFactor = toBaseFactors[toUnit];
    if (fromFactor == null || toFactor == null) {
      throw ArgumentError('ไม่พบหน่วยที่เลือก');
    }
    return (value * fromFactor) / toFactor;
  }
}
