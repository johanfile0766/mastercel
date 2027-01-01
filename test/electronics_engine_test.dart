import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/engines/electronics_engine.dart';

void main() {
  group('ElectronicsEngine', () {
    test('solves Ohm law, voltage divider, and series/parallel resistors', () {
      final ohm = ElectronicsEngine.solveOhmsLaw(voltageV: 12, resistanceOhm: 100);
      expect(ohm.currentA, closeTo(0.12, 1e-9));
      expect(ohm.powerW, closeTo(1.44, 1e-9));

      final vout = ElectronicsEngine.voltageDivider(
        vinV: 12,
        r1Ohm: 1000,
        r2Ohm: 1000,
      );
      expect(vout, closeTo(6.0, 1e-9));

      final sp = ElectronicsEngine.resistorsSeriesParallel([100, 100]);
      expect(sp.seriesOhm, closeTo(200.0, 1e-9));
      expect(sp.parallelOhm, closeTo(50.0, 1e-9));
    });

    test('calculates RC time constant, battery runtime, gear ratio, and fuse', () {
      final rc = ElectronicsEngine.rcTimeConstant(
        resistanceOhm: 1000,
        capacitanceMicroFarad: 100,
      );
      expect(rc.tauSeconds, closeTo(0.1, 1e-9));

      final bat = ElectronicsEngine.batteryRuntime(
        voltageV: 12,
        capacityMah: 2000,
        loadCurrentA: 1.0,
        cRate: 10,
        usableEfficiencyPercent: 100,
      );
      expect(bat.energyWh, closeTo(24.0, 1e-9));
      expect(bat.runtimeHours, closeTo(2.0, 1e-9));
      expect(bat.maxDischargeCurrentA, closeTo(20.0, 1e-9));

      final gear = ElectronicsEngine.gearAndWheel(
        driverTeeth: 10,
        drivenTeeth: 40,
        inputRpm: 400,
        inputTorqueNm: 1.0,
        wheelDiameterMm: 100,
        efficiencyPercent: 100,
      );
      expect(gear.gearRatio, closeTo(4.0, 1e-9));
      expect(gear.outputRpm, closeTo(100.0, 1e-9));
      expect(gear.outputTorqueNm, closeTo(4.0, 1e-9));

      final wf = ElectronicsEngine.wireAndFuseSizing(10);
      expect(wf.recommendedFuseA, closeTo(12.5, 1e-9));
    });

    test('throws on zero resistance or insufficient Ohm inputs', () {
      expect(
        () => ElectronicsEngine.solveOhmsLaw(voltageV: 12),
        throwsArgumentError,
      );
      expect(
        () => ElectronicsEngine.solveOhmsLaw(voltageV: 12, resistanceOhm: 0),
        throwsArgumentError,
      );
    });
  });
}
