import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/programmer_unit_engine.dart';

void main() {
  group('ProgrammerUnitEngine', () {
    test('converts bases, bitwise ops, and Two\'s Complement', () {
      final v = ProgrammerUnitEngine.parseBase('FF', 16);
      expect(v, 255);
      expect(ProgrammerUnitEngine.toTwosComplementSigned(0xFF, 8), -1);
      expect(ProgrammerUnitEngine.bitwiseOp(0x0F, 0xF0, 'OR', bitWidth: 8), 0xFF);
      expect(ProgrammerUnitEngine.bitwiseOp(0x0F, 0x03, 'AND', bitWidth: 8), 0x03);
      expect(ProgrammerUnitEngine.bitwiseOp(1, 3, '<<', bitWidth: 8), 8);
    });

    test('maps ADC linear scale and guards zero input range', () {
      final v = ProgrammerUnitEngine.linearMap(
        value: 2047.5,
        inMin: 0,
        inMax: 4095,
        outMin: 0,
        outMax: 3.3,
      );
      expect(v, closeTo(1.65, 1e-6));

      expect(
        () => ProgrammerUnitEngine.linearMap(
          value: 5,
          inMin: 10,
          inMax: 10,
          outMin: 0,
          outMax: 100,
        ),
        throwsArgumentError,
      );
    });

    test('converts SI and engineering units accurately', () {
      expect(
        ProgrammerUnitEngine.convertUnit(
          category: UnitCategory.temperature,
          value: 100,
          fromUnit: '°C',
          toUnit: '°F',
        ),
        closeTo(212.0, 1e-6),
      );
      expect(
        ProgrammerUnitEngine.convertUnit(
          category: UnitCategory.angle,
          value: 180,
          fromUnit: 'deg',
          toUnit: 'rad',
        ),
        closeTo(3.14159265, 1e-5),
      );
    });
  });
}
