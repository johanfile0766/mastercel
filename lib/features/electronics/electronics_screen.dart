import 'package:flutter/material.dart';
import '../../engines/electronics_engine.dart';
import '../../widgets/shared_widgets.dart';

class ElectronicsScreen extends StatefulWidget {
  final ValueChanged<String> onSendToMemory;

  const ElectronicsScreen({
    super.key,
    required this.onSendToMemory,
  });

  @override
  State<ElectronicsScreen> createState() => _ElectronicsScreenState();
}

class _ElectronicsScreenState extends State<ElectronicsScreen> {
  // Ohm's law
  final _vCtrl = TextEditingController(text: '12');
  final _iCtrl = TextEditingController();
  final _rCtrl = TextEditingController(text: '1000');
  OhmsLawResult? _ohmRes;
  String? _ohmErr;

  // Voltage divider
  final _vinCtrl = TextEditingController(text: '12');
  final _r1Ctrl = TextEditingController(text: '10000');
  final _r2Ctrl = TextEditingController(text: '3300');
  double? _voutRes;
  String? _divErr;

  // Series/Parallel + RC
  final _resListCtrl = TextEditingController(text: '1000, 2200, 4700');
  ({double seriesOhm, double parallelOhm})? _spRes;
  String? _spErr;

  final _rcRCtrl = TextEditingController(text: '10000');
  final _rcCCtrl = TextEditingController(text: '10');
  RcResult? _rcRes;
  String? _rcErr;

  // Battery runtime
  final _batVCtrl = TextEditingController(text: '11.1');
  final _batMahCtrl = TextEditingController(text: '2200');
  final _batLoadCtrl = TextEditingController(text: '2.5');
  final _batCCtrl = TextEditingController(text: '20');
  BatteryRuntimeResult? _batRes;
  String? _batErr;

  // Gear & Wheel + Wire/Fuse
  final _zInCtrl = TextEditingController(text: '12');
  final _zOutCtrl = TextEditingController(text: '48');
  final _rpmCtrl = TextEditingController(text: '3000');
  final _torqueCtrl = TextEditingController(text: '0.2');
  final _wheelCtrl = TextEditingController(text: '65');
  GearWheelResult? _gearRes;
  String? _gearErr;

  final _wireAmpCtrl = TextEditingController(text: '12');
  WireFuseResult? _wireRes;
  String? _wireErr;

  @override
  void dispose() {
    _vCtrl.dispose();
    _iCtrl.dispose();
    _rCtrl.dispose();
    _vinCtrl.dispose();
    _r1Ctrl.dispose();
    _r2Ctrl.dispose();
    _resListCtrl.dispose();
    _rcRCtrl.dispose();
    _rcCCtrl.dispose();
    _batVCtrl.dispose();
    _batMahCtrl.dispose();
    _batLoadCtrl.dispose();
    _batCCtrl.dispose();
    _zInCtrl.dispose();
    _zOutCtrl.dispose();
    _rpmCtrl.dispose();
    _torqueCtrl.dispose();
    _wheelCtrl.dispose();
    _wireAmpCtrl.dispose();
    super.dispose();
  }

  double? _optDouble(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    final v = double.tryParse(t.replaceAll(',', ''));
    if (v == null) throw ArgumentError('ตัวเลขไม่ถูกต้อง: "$t"');
    return v;
  }

  double _reqDouble(String s, String field) {
    final v = double.tryParse(s.trim().replaceAll(',', ''));
    if (v == null) throw ArgumentError('กรุณากรอก $field ให้ถูกต้อง');
    return v;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Mandatory Thai safety banner
        Card(
          color: theme.colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded,
                    color: theme.colorScheme.onErrorContainer, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'คำเตือนความปลอดภัย: ค่าทั้งหมดเป็นค่าทฤษฎีเบื้องต้นเท่านั้น '
                    'ก่อนต่อวงจรจริงต้องเผื่อ Safety Factor, ตรวจสอบกระแสกระชาก (Surge Current), '
                    'พิกัดแรงดัน (Voltage Rating), ระบบป้องกันลัดวงจร/ฟิวส์ และสังเกตอาการแบตเตอรี่บวมหรือร้อนผิดปกติทุกครั้ง',
                    style: TextStyle(
                      color: theme.colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildOhmsCard(theme),
        const SizedBox(height: 10),
        _buildVoltageDividerCard(theme),
        const SizedBox(height: 10),
        _buildResistorsAndRcCard(theme),
        const SizedBox(height: 10),
        _buildBatteryCard(theme),
        const SizedBox(height: 10),
        _buildGearAndWireCard(theme),
      ],
    );
  }

  Widget _buildOhmsCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('กฎของโอห์ม (กรอก 2 ค่า จาก V, I, R)',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: SafeNumberField(controller: _vCtrl, label: 'V (โวลต์)')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _iCtrl, label: 'I (แอมป์)')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _rCtrl, label: 'R (โอห์ม)')),
              ],
            ),
            if (_ohmErr != null) ...[
              const SizedBox(height: 6),
              Text(_ohmErr!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () {
                setState(() {
                  _ohmErr = null;
                  _ohmRes = null;
                });
                try {
                  final res = ElectronicsEngine.solveOhmsLaw(
                    voltageV: _optDouble(_vCtrl.text),
                    currentA: _optDouble(_iCtrl.text),
                    resistanceOhm: _optDouble(_rCtrl.text),
                  );
                  setState(() => _ohmRes = res);
                } on ArgumentError catch (e) {
                  setState(() => _ohmErr = e.message.toString());
                }
              },
              child: const Text('คำนวณกฎของโอห์ม'),
            ),
            if (_ohmRes != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'V = ${_ohmRes!.voltageV.toStringAsFixed(3)} V | '
                      'I = ${_ohmRes!.currentA.toStringAsFixed(4)} A | '
                      'R = ${_ohmRes!.resistanceOhm.toStringAsFixed(3)} Ω | '
                      'P = ${_ohmRes!.powerW.toStringAsFixed(3)} W',
                    ),
                  ),
                  IconButton(
                    tooltip: 'ส่ง P (W) ไป M',
                    icon: const Icon(Icons.memory, size: 18),
                    onPressed: () =>
                        widget.onSendToMemory(_ohmRes!.powerW.toStringAsFixed(3)),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVoltageDividerCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('ตัวแบ่งแรงดัน (Voltage Divider)',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: SafeNumberField(controller: _vinCtrl, label: 'Vin (V)')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _r1Ctrl, label: 'R1 (Ω)')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _r2Ctrl, label: 'R2 (Ω)')),
              ],
            ),
            if (_divErr != null)
              Text(_divErr!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () {
                setState(() {
                  _divErr = null;
                  _voutRes = null;
                });
                try {
                  final vout = ElectronicsEngine.voltageDivider(
                    vinV: _reqDouble(_vinCtrl.text, 'Vin'),
                    r1Ohm: _reqDouble(_r1Ctrl.text, 'R1'),
                    r2Ohm: _reqDouble(_r2Ctrl.text, 'R2'),
                  );
                  setState(() => _voutRes = vout);
                } on ArgumentError catch (e) {
                  setState(() => _divErr = e.message.toString());
                }
              },
              child: const Text('คำนวณ Vout'),
            ),
            if (_voutRes != null) ...[
              const SizedBox(height: 6),
              Text('Vout = ${_voutRes!.toStringAsFixed(3)} V',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResistorsAndRcCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('ตัวต้านทานอนุกรม/ขนาน & RC Time Constant',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _resListCtrl,
              decoration: const InputDecoration(
                labelText: 'รายการ R (Ω) คั่นด้วยจุลภาค',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (_spErr != null)
              Text(_spErr!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 6),
            FilledButton.tonal(
              onPressed: () {
                setState(() {
                  _spErr = null;
                  _spRes = null;
                });
                try {
                  final list = _resListCtrl.text
                      .split(RegExp(r'[\s,;]+'))
                      .where((e) => e.isNotEmpty)
                      .map((e) => _reqDouble(e, 'R'))
                      .toList();
                  setState(() =>
                      _spRes = ElectronicsEngine.resistorsSeriesParallel(list));
                } on ArgumentError catch (e) {
                  setState(() => _spErr = e.message.toString());
                }
              },
              child: const Text('คำนวณอนุกรม / ขนาน'),
            ),
            if (_spRes != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'อนุกรม: ${_spRes!.seriesOhm.toStringAsFixed(3)} Ω | '
                  'ขนาน: ${_spRes!.parallelOhm.toStringAsFixed(3)} Ω',
                ),
              ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(child: SafeNumberField(controller: _rcRCtrl, label: 'R (Ω)')),
                const SizedBox(width: 8),
                Expanded(child: SafeNumberField(controller: _rcCCtrl, label: 'C (µF)')),
              ],
            ),
            if (_rcErr != null)
              Text(_rcErr!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 6),
            FilledButton.tonal(
              onPressed: () {
                setState(() {
                  _rcErr = null;
                  _rcRes = null;
                });
                try {
                  setState(() => _rcRes = ElectronicsEngine.rcTimeConstant(
                        resistanceOhm: _reqDouble(_rcRCtrl.text, 'R'),
                        capacitanceMicroFarad: _reqDouble(_rcCCtrl.text, 'C'),
                      ));
                } on ArgumentError catch (e) {
                  setState(() => _rcErr = e.message.toString());
                }
              },
              child: const Text('คำนวณ RC (τ & fc)'),
            ),
            if (_rcRes != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'τ = ${(_rcRes!.tauSeconds * 1000).toStringAsFixed(3)} ms | '
                  'fc = ${_rcRes!.cutoffFrequencyHz.toStringAsFixed(3)} Hz',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBatteryCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('แบตเตอรี่ (Wh, ระยะเวลาใช้งาน, C-rate)',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: SafeNumberField(controller: _batVCtrl, label: 'แรงดัน (V)')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _batMahCtrl, label: 'ความจุ (mAh)')),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: SafeNumberField(controller: _batLoadCtrl, label: 'โหลด (A)')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _batCCtrl, label: 'C-rate')),
              ],
            ),
            if (_batErr != null)
              Text(_batErr!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () {
                setState(() {
                  _batErr = null;
                  _batRes = null;
                });
                try {
                  setState(() => _batRes = ElectronicsEngine.batteryRuntime(
                        voltageV: _reqDouble(_batVCtrl.text, 'V'),
                        capacityMah: _reqDouble(_batMahCtrl.text, 'mAh'),
                        loadCurrentA: _reqDouble(_batLoadCtrl.text, 'Load A'),
                        cRate: _reqDouble(_batCCtrl.text, 'C-rate'),
                      ));
                } on ArgumentError catch (e) {
                  setState(() => _batErr = e.message.toString());
                }
              },
              child: const Text('คำนวณแบตเตอรี่'),
            ),
            if (_batRes != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'พลังงาน: ${_batRes!.energyWh.toStringAsFixed(3)} Wh | '
                  'ใช้งาน (85%): ${_batRes!.runtimeHours.toStringAsFixed(3)} ชม. | '
                  'จ่ายสูงสุด: ${_batRes!.maxDischargeCurrentA.toStringAsFixed(3)} A',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGearAndWireCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('อัตราทดเกียร์/ความเร็วล้อ & ขนาดสายไฟ/ฟิวส์',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: SafeNumberField(controller: _zInCtrl, label: 'ฟันขับ Z1')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _zOutCtrl, label: 'ฟันตาม Z2')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _rpmCtrl, label: 'RPM เข้า')),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: SafeNumberField(controller: _torqueCtrl, label: 'Torque (N·m)')),
                const SizedBox(width: 6),
                Expanded(child: SafeNumberField(controller: _wheelCtrl, label: 'ล้อ Ø (mm)')),
              ],
            ),
            if (_gearErr != null)
              Text(_gearErr!, style: TextStyle(color: theme.colorScheme.error)),
            const SizedBox(height: 6),
            FilledButton.tonal(
              onPressed: () {
                setState(() {
                  _gearErr = null;
                  _gearRes = null;
                });
                try {
                  setState(() => _gearRes = ElectronicsEngine.gearAndWheel(
                        driverTeeth: _reqDouble(_zInCtrl.text, 'Z1'),
                        drivenTeeth: _reqDouble(_zOutCtrl.text, 'Z2'),
                        inputRpm: _reqDouble(_rpmCtrl.text, 'RPM'),
                        inputTorqueNm: _reqDouble(_torqueCtrl.text, 'Torque'),
                        wheelDiameterMm: _reqDouble(_wheelCtrl.text, 'ล้อ Ø'),
                      ));
                } on ArgumentError catch (e) {
                  setState(() => _gearErr = e.message.toString());
                }
              },
              child: const Text('คำนวณเกียร์และล้อ'),
            ),
            if (_gearRes != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Ratio: ${_gearRes!.gearRatio.toStringAsFixed(3)}:1 | '
                  'RPM ออก: ${_gearRes!.outputRpm.toStringAsFixed(2)} | '
                  'Torque ออก: ${_gearRes!.outputTorqueNm.toStringAsFixed(3)} N·m | '
                  'ความเร็วล้อ: ${_gearRes!.wheelSpeedMs.toStringAsFixed(3)} m/s',
                ),
              ),
            const Divider(height: 20),
            Row(
              children: [
                Expanded(
                  child: SafeNumberField(
                    controller: _wireAmpCtrl,
                    label: 'กระแสต่อเนื่อง (A)',
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () {
                    setState(() {
                      _wireErr = null;
                      _wireRes = null;
                    });
                    try {
                      setState(() => _wireRes =
                          ElectronicsEngine.wireAndFuseSizing(
                              _reqDouble(_wireAmpCtrl.text, 'กระแส')));
                    } on ArgumentError catch (e) {
                      setState(() => _wireErr = e.message.toString());
                    }
                  },
                  child: const Text('หาสาย/ฟิวส์'),
                ),
              ],
            ),
            if (_wireErr != null)
              Text(_wireErr!, style: TextStyle(color: theme.colorScheme.error)),
            if (_wireRes != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'ฟิวส์แนะนำ (125%): ≥ ${_wireRes!.recommendedFuseA.toStringAsFixed(2)} A | '
                  'สายทองแดงแนะนำ: ${_wireRes!.recommendedWireGauge}',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
