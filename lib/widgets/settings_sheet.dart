import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../database/app_db.dart';
import 'backup_restore_dialog.dart';

class AppAccentOption {
  final String key;
  final String label;
  final Color color;

  const AppAccentOption({
    required this.key,
    required this.label,
    required this.color,
  });
}

const List<AppAccentOption> appAccentOptions = [
  AppAccentOption(key: 'teal', label: 'เทอควอยซ์', color: Colors.teal),
  AppAccentOption(key: 'blue', label: 'ฟ้า', color: Colors.blue),
  AppAccentOption(key: 'indigo', label: 'น้ำเงินคราม', color: Colors.indigo),
  AppAccentOption(key: 'purple', label: 'ม่วง', color: Colors.deepPurple),
  AppAccentOption(key: 'orange', label: 'ส้มอำพัน', color: Colors.deepOrange),
  AppAccentOption(key: 'green', label: 'เขียวมรกต', color: Colors.green),
];

Color accentColorFromKey(String? key) {
  for (final opt in appAccentOptions) {
    if (opt.key == key) return opt.color;
  }
  return Colors.teal;
}

class ModeOption {
  final String id;
  final String label;
  const ModeOption({required this.id, required this.label});
}

class SettingsSheet extends StatefulWidget {
  final ThemeMode themeMode;
  final String accentKey;
  final double fontScale;
  final String startupModeId;
  final List<ModeOption> modeOptions;
  final String memoryValue;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<String> onAccentChanged;
  final ValueChanged<double> onFontScaleChanged;
  final ValueChanged<String> onStartupModeChanged;
  final ValueChanged<String> onMemoryChanged;

  const SettingsSheet({
    super.key,
    required this.themeMode,
    required this.accentKey,
    required this.fontScale,
    required this.startupModeId,
    required this.modeOptions,
    required this.memoryValue,
    required this.onThemeModeChanged,
    required this.onAccentChanged,
    required this.onFontScaleChanged,
    required this.onStartupModeChanged,
    required this.onMemoryChanged,
  });

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late ThemeMode _themeMode;
  late String _accentKey;
  late double _fontScale;
  late String _startupModeId;
  late final TextEditingController _memCtrl;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.themeMode;
    _accentKey = widget.accentKey;
    _fontScale = widget.fontScale;
    _startupModeId = widget.startupModeId;
    _memCtrl = TextEditingController(text: widget.memoryValue);
  }

  @override
  void dispose() {
    _memCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmClearAllHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ยืนยันล้างประวัติทั้งหมด'),
        content: const Text(
          'ประวัติการคำนวณในเครื่องคิดเลขพื้นฐานและวิทยาศาสตร์จะถูกลบทั้งหมด '
          '(รายการ Unit Cost และการตั้งค่าจะไม่ถูกลบ) ต้องการดำเนินการต่อหรือไม่?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('ล้างประวัติ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AppDb.instance.clearAllHistory();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ล้างประวัติการคำนวณทั้งหมดแล้ว')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('การตั้งค่า', style: theme.textTheme.titleLarge),
                IconButton(
                  tooltip: 'ปิด',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(),

            // 1. Theme Mode
            Text('โหมดธีม (Theme)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined, size: 16),
                  label: Text('มืด'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined, size: 16),
                  label: Text('สว่าง'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined, size: 16),
                  label: Text('ตามเครื่อง'),
                ),
              ],
              selected: {_themeMode},
              onSelectionChanged: (s) {
                setState(() => _themeMode = s.first);
                widget.onThemeModeChanged(s.first);
              },
            ),
            const SizedBox(height: 16),

            // 2. Accent Color
            Text('สีหลักของแอป (Accent Color)',
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opt in appAccentOptions)
                  ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: opt.color,
                      radius: 8,
                    ),
                    label: Text(opt.label),
                    selected: _accentKey == opt.key,
                    onSelected: (_) {
                      setState(() => _accentKey = opt.key);
                      widget.onAccentChanged(opt.key);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // 3. Font Scale
            Text('ขนาดตัวอักษร', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<double>(
              segments: const [
                ButtonSegment(value: 1.0, label: Text('ปกติ')),
                ButtonSegment(value: 1.12, label: Text('ใหญ่')),
                ButtonSegment(value: 1.24, label: Text('ใหญ่มาก')),
              ],
              selected: {_fontScale},
              onSelectionChanged: (s) {
                setState(() => _fontScale = s.first);
                widget.onFontScaleChanged(s.first);
              },
            ),
            const SizedBox(height: 16),

            // 4. Startup Mode
            Text('หน้าเริ่มต้นเมื่อเปิดแอป',
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: ValueKey('startup_$_startupModeId'),
              initialValue: widget.modeOptions
                      .any((m) => m.id == _startupModeId)
                  ? _startupModeId
                  : widget.modeOptions.first.id,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: widget.modeOptions
                  .map(
                    (m) => DropdownMenuItem(
                      value: m.id,
                      child: Text(m.label),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() => _startupModeId = v);
                widget.onStartupModeChanged(v);
              },
            ),
            const SizedBox(height: 16),

            // 5. Global Memory M
            Text('หน่วยความจำกลาง (Global Memory M)',
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _memCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'ค่าในหน่วยความจำ M',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                FilledButton.tonal(
                  onPressed: () {
                    final v = _memCtrl.text.trim();
                    if (v.isEmpty) return;
                    widget.onMemoryChanged(v);
                  },
                  child: const Text('บันทึก'),
                ),
                IconButton(
                  tooltip: 'คัดลอกค่า M',
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _memCtrl.text.trim()));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('คัดลอกค่า M แล้ว'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'ล้างค่า M เป็น 0',
                  icon: const Icon(Icons.restart_alt, size: 20),
                  onPressed: () {
                    _memCtrl.text = '0';
                    widget.onMemoryChanged('0');
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),

            // 6. Data & Backup
            Text('ข้อมูลและการสำรอง (Offline 100%)',
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (_) => const BackupRestoreDialog(),
                    );
                  },
                  icon: const Icon(Icons.backup_outlined),
                  label: const Text('สำรอง / กู้คืน (JSON)'),
                ),
                OutlinedButton.icon(
                  onPressed: _confirmClearAllHistory,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text('ล้างประวัติทั้งหมด'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'สถานะฐานข้อมูล: ${AppDb.instance.isUsingMemoryFallback ? 'หน่วยความจำชั่วคราว (Web/Desktop)' : 'SQLite ออฟไลน์ในเครื่อง'} • OmniCalc Offline 14 โหมด',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
