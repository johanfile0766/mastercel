import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../../engines/date_trip_engine.dart';
import '../../widgets/shared_widgets.dart';

class DateTripScreen extends StatefulWidget {
  final ValueChanged<String> onSendToMemory;

  const DateTripScreen({
    super.key,
    required this.onSendToMemory,
  });

  @override
  State<DateTripScreen> createState() => _DateTripScreenState();
}

class _DateTripScreenState extends State<DateTripScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Date tab
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));
  final _offsetDaysCtrl = TextEditingController(text: '90');
  DateTime? _computedTargetDate;

  // Trip Fuel tab
  final _tripLabelCtrl = TextEditingController(text: 'รถเก๋ง E20');
  final _distCtrl = TextEditingController(text: '320');
  final _kmPerLCtrl = TextEditingController(text: '16');
  final _pricePerLCtrl = TextEditingController(text: '35.50');
  final List<TripFuelResult> _trips = [];
  String? _tripError;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _offsetDaysCtrl.dispose();
    _tripLabelCtrl.dispose();
    _distCtrl.dispose();
    _kmPerLCtrl.dispose();
    _pricePerLCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        _computedTargetDate = null;
      } else {
        _endDate = picked;
      }
    });
  }

  void _addTrip() {
    setState(() => _tripError = null);
    try {
      Decimal parseDec(String s, String field) {
        final v = Decimal.tryParse(s.trim().replaceAll(',', ''));
        if (v == null) throw ArgumentError('กรุณากรอก $field ให้ถูกต้อง');
        return v;
      }

      final res = DateTripEngine.calculateTripFuel(
        label: _tripLabelCtrl.text,
        distanceKm: parseDec(_distCtrl.text, 'ระยะทาง'),
        kmPerLiter: parseDec(_kmPerLCtrl.text, 'กม./ลิตร'),
        fuelPricePerLiter: parseDec(_pricePerLCtrl.text, 'ราคาน้ำมัน'),
      );
      setState(() {
        _trips.add(res);
        _trips.sort((a, b) => a.totalFuelCost.compareTo(b.totalFuelCost));
      });
    } on ArgumentError catch (e) {
      setState(() => _tripError = e.message.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'นับวัน & วันครบกำหนด'),
            Tab(text: 'ค่าน้ำมันทริป'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildDateTab(context),
              _buildTripTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateTab(BuildContext context) {
    final theme = Theme.of(context);
    final diff = DateTripEngine.durationBetween(_startDate, _endDate);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('ระยะห่างระหว่าง 2 วันที่',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: true),
                        icon: const Icon(Icons.date_range),
                        label: Text('เริ่ม: ${_fmtDate(_startDate)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: false),
                        icon: const Icon(Icons.event),
                        label: Text('สิ้นสุด: ${_fmtDate(_endDate)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'ห่างกัน: ${diff.totalDays} วัน (${diff.weeks} สัปดาห์ ${diff.remainingDays} วัน)',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('บวก/ลบวัน (นับวันประกัน/เดดไลน์จากวันเริ่ม)',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                SafeNumberField(
                  controller: _offsetDaysCtrl,
                  label: 'จำนวนวัน (ใส่ลบได้ เช่น -30 หรือ 90)',
                  allowNegative: true,
                  allowDecimal: false,
                ),
                const SizedBox(height: 10),
                FilledButton.tonal(
                  onPressed: () {
                    final offset = int.tryParse(_offsetDaysCtrl.text.trim());
                    if (offset == null) return;
                    setState(() {
                      _computedTargetDate =
                          DateTripEngine.addDays(_startDate, offset);
                    });
                  },
                  child: const Text('คำนวณวันที่เป้าหมาย'),
                ),
                if (_computedTargetDate != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'วันที่ครบกำหนด: ${_fmtDate(_computedTargetDate!)}',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTripTab(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('คำนวณและเปรียบเทียบค่าน้ำมันต่อทริป',
                    style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(
                  controller: _tripLabelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ชื่อรถ/ทริป',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SafeNumberField(
                        controller: _distCtrl,
                        label: 'ระยะทาง (กม.)',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SafeNumberField(
                        controller: _kmPerLCtrl,
                        label: 'กม./ลิตร',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SafeNumberField(
                        controller: _pricePerLCtrl,
                        label: 'บาท/ลิตร',
                      ),
                    ),
                  ],
                ),
                if (_tripError != null) ...[
                  const SizedBox(height: 8),
                  Text(_tripError!,
                      style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _addTrip,
                  icon: const Icon(Icons.local_gas_station),
                  label: const Text('เพิ่มรายการเปรียบเทียบ'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _trips.length; i++)
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${i + 1}')),
              title: Text(_trips[i].label),
              subtitle: Text(
                'ใช้น้ำมัน: ${_trips[i].litersUsed.toStringAsFixed(3)} ลิตร | '
                'เฉลี่ย: ${_trips[i].costPerKm.toStringAsFixed(3)} บาท/กม.\n'
                'ค่าน้ำมันรวมทั้งทริป: ${_trips[i].totalFuelCost.toStringAsFixed(3)} บาท',
              ),
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: 'ส่งค่าน้ำมันไป M',
                    icon: const Icon(Icons.memory),
                    onPressed: () => widget.onSendToMemory(
                      _trips[i].totalFuelCost.toStringAsFixed(3),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => setState(() => _trips.removeAt(i)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
