import 'dart:math' as math;

class OhmsLawResult {
  final double voltageV;
  final double currentA;
  final double resistanceOhm;
  final double powerW;

  const OhmsLawResult({
    required this.voltageV,
    required this.currentA,
    required this.resistanceOhm,
    required this.powerW,
  });
}

class RcResult {
  final double tauSeconds;
  final double cutoffFrequencyHz;

  const RcResult({
    required this.tauSeconds,
    required this.cutoffFrequencyHz,
  });
}

class BatteryRuntimeResult {
  final double energyWh;
  final double runtimeHours;
  final double maxDischargeCurrentA;

  const BatteryRuntimeResult({
    required this.energyWh,
    required this.runtimeHours,
    required this.maxDischargeCurrentA,
  });
}

class GearWheelResult {
  final double gearRatio;
  final double outputRpm;
  final double outputTorqueNm;
  final double wheelSpeedMs;

  const GearWheelResult({
    required this.gearRatio,
    required this.outputRpm,
    required this.outputTorqueNm,
    required this.wheelSpeedMs,
  });
}

class WireFuseResult {
  final double recommendedFuseA;
  final String recommendedWireGauge;

  const WireFuseResult({
    required this.recommendedFuseA,
    required this.recommendedWireGauge,
  });
}

class ElectronicsEngine {
  static void _requirePositive(double v, String name) {
    if (!v.isFinite || v <= 0) {
      throw ArgumentError('$name ต้องมากกว่า 0');
    }
  }

  /// Solves Ohm's Law given any two of (V, I, R).
  static OhmsLawResult solveOhmsLaw({
    double? voltageV,
    double? currentA,
    double? resistanceOhm,
  }) {
    final provided =
        [voltageV, currentA, resistanceOhm].where((e) => e != null).length;
    if (provided != 2) {
      throw ArgumentError('กรุณากรอกเพียง 2 ค่าจาก V, I, R (เว้นว่างค่าที่ต้องการหา)');
    }

    if (voltageV != null && resistanceOhm != null) {
      _requirePositive(resistanceOhm, 'ความต้านทาน (R)');
      if (!voltageV.isFinite || voltageV < 0) {
        throw ArgumentError('แรงดัน (V) ต้องไม่ติดลบ');
      }
      final i = voltageV / resistanceOhm;
      return OhmsLawResult(
        voltageV: voltageV,
        currentA: i,
        resistanceOhm: resistanceOhm,
        powerW: voltageV * i,
      );
    }
    if (voltageV != null && currentA != null) {
      _requirePositive(currentA, 'กระแส (I)');
      if (!voltageV.isFinite || voltageV < 0) {
        throw ArgumentError('แรงดัน (V) ต้องไม่ติดลบ');
      }
      final r = voltageV / currentA;
      return OhmsLawResult(
        voltageV: voltageV,
        currentA: currentA,
        resistanceOhm: r,
        powerW: voltageV * currentA,
      );
    }
    // currentA != null && resistanceOhm != null
    _requirePositive(resistanceOhm!, 'ความต้านทาน (R)');
    if (!currentA!.isFinite || currentA < 0) {
      throw ArgumentError('กระแส (I) ต้องไม่ติดลบ');
    }
    final v = currentA * resistanceOhm;
    return OhmsLawResult(
      voltageV: v,
      currentA: currentA,
      resistanceOhm: resistanceOhm,
      powerW: v * currentA,
    );
  }

  static double voltageDivider({
    required double vinV,
    required double r1Ohm,
    required double r2Ohm,
  }) {
    if (!vinV.isFinite) throw ArgumentError('แรงดัน Vin ไม่ถูกต้อง');
    if (!r1Ohm.isFinite || !r2Ohm.isFinite || r1Ohm < 0 || r2Ohm < 0) {
      throw ArgumentError('ค่าความต้านทาน R1 และ R2 ต้องไม่ติดลบ');
    }
    final sum = r1Ohm + r2Ohm;
    if (sum <= 0) throw ArgumentError('ผลรวม R1 + R2 ต้องมากกว่า 0');
    return vinV * (r2Ohm / sum);
  }

  static ({double seriesOhm, double parallelOhm}) resistorsSeriesParallel(
    List<double> resistorsOhm,
  ) {
    if (resistorsOhm.isEmpty) {
      throw ArgumentError('กรุณากรอกค่าความต้านทานอย่างน้อย 1 ตัว');
    }
    var sum = 0.0;
    var invSum = 0.0;
    for (final r in resistorsOhm) {
      _requirePositive(r, 'ความต้านทาน (Ω)');
      sum += r;
      invSum += 1.0 / r;
    }
    return (seriesOhm: sum, parallelOhm: 1.0 / invSum);
  }

  static RcResult rcTimeConstant({
    required double resistanceOhm,
    required double capacitanceMicroFarad,
  }) {
    _requirePositive(resistanceOhm, 'ความต้านทาน (Ω)');
    _requirePositive(capacitanceMicroFarad, 'ความจุ (µF)');
    final cFarad = capacitanceMicroFarad * 1e-6;
    final tau = resistanceOhm * cFarad;
    final fc = 1.0 / (2.0 * math.pi * tau);
    return RcResult(tauSeconds: tau, cutoffFrequencyHz: fc);
  }

  static BatteryRuntimeResult batteryRuntime({
    required double voltageV,
    required double capacityMah,
    required double loadCurrentA,
    required double cRate,
    double usableEfficiencyPercent = 85.0,
  }) {
    _requirePositive(voltageV, 'แรงดันแบตเตอรี่ (V)');
    _requirePositive(capacityMah, 'ความจุ (mAh)');
    _requirePositive(loadCurrentA, 'กระแสโหลด (A)');
    _requirePositive(cRate, 'C-rate');
    if (!usableEfficiencyPercent.isFinite ||
        usableEfficiencyPercent <= 0 ||
        usableEfficiencyPercent > 100) {
      throw ArgumentError('ประสิทธิภาพใช้งาน (%) ต้องอยู่ระหว่าง 1–100');
    }
    final ah = capacityMah / 1000.0;
    final wh = voltageV * ah;
    final runtimeH = (ah * (usableEfficiencyPercent / 100.0)) / loadCurrentA;
    final maxA = ah * cRate;
    return BatteryRuntimeResult(
      energyWh: wh,
      runtimeHours: runtimeH,
      maxDischargeCurrentA: maxA,
    );
  }

  static GearWheelResult gearAndWheel({
    required double driverTeeth,
    required double drivenTeeth,
    required double inputRpm,
    required double inputTorqueNm,
    required double wheelDiameterMm,
    double efficiencyPercent = 85.0,
  }) {
    _requirePositive(driverTeeth, 'จำนวนฟันเฟืองขับ');
    _requirePositive(drivenTeeth, 'จำนวนฟันเฟืองตาม');
    _requirePositive(inputRpm, 'รอบมอเตอร์ (RPM)');
    _requirePositive(inputTorqueNm, 'แรงบิดมอเตอร์ (N·m)');
    _requirePositive(wheelDiameterMm, 'เส้นผ่านศูนย์กลางล้อ (mm)');
    if (!efficiencyPercent.isFinite ||
        efficiencyPercent <= 0 ||
        efficiencyPercent > 100) {
      throw ArgumentError('ประสิทธิภาพเกียร์ (%) ต้องอยู่ระหว่าง 1–100');
    }
    final ratio = drivenTeeth / driverTeeth;
    final outRpm = inputRpm / ratio;
    final outTorque = inputTorqueNm * ratio * (efficiencyPercent / 100.0);
    final wheelDiaM = wheelDiameterMm / 1000.0;
    final speedMs = (math.pi * wheelDiaM * outRpm) / 60.0;
    return GearWheelResult(
      gearRatio: ratio,
      outputRpm: outRpm,
      outputTorqueNm: outTorque,
      wheelSpeedMs: speedMs,
    );
  }

  /// Recommends fuse rating (125% continuous current) and rough copper wire gauge.
  static WireFuseResult wireAndFuseSizing(double continuousCurrentA) {
    _requirePositive(continuousCurrentA, 'กระแสใช้งานต่อเนื่อง (A)');
    final fuse = continuousCurrentA * 1.25;
    final String gauge;
    if (continuousCurrentA <= 3) {
      gauge = '22 AWG (0.33 mm²)';
    } else if (continuousCurrentA <= 6) {
      gauge = '20 AWG (0.52 mm²)';
    } else if (continuousCurrentA <= 10) {
      gauge = '18 AWG (0.82 mm²)';
    } else if (continuousCurrentA <= 15) {
      gauge = '16 AWG (1.31 mm²)';
    } else if (continuousCurrentA <= 25) {
      gauge = '14 AWG (2.08 mm²)';
    } else if (continuousCurrentA <= 35) {
      gauge = '12 AWG (3.31 mm²)';
    } else if (continuousCurrentA <= 55) {
      gauge = '10 AWG (5.26 mm²)';
    } else if (continuousCurrentA <= 80) {
      gauge = '8 AWG (8.37 mm²)';
    } else {
      gauge = '6 AWG (13.3 mm²) หรือใหญ่กว่า — ตรวจตาราง IEC/NEC';
    }
    return WireFuseResult(
      recommendedFuseA: fuse,
      recommendedWireGauge: gauge,
    );
  }
}
