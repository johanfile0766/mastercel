import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../database/app_db.dart';

class BackupRestoreDialog extends StatefulWidget {
  const BackupRestoreDialog({super.key});

  @override
  State<BackupRestoreDialog> createState() => _BackupRestoreDialogState();
}

class _BackupRestoreDialogState extends State<BackupRestoreDialog> {
  final _jsonCtrl = TextEditingController();
  bool _replaceExisting = false;
  bool _busy = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportJson() async {
    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final jsonText = await AppDb.instance.exportToJson();
      if (!mounted) return;
      _jsonCtrl.text = jsonText;
      await Clipboard.setData(ClipboardData(text: jsonText));
      if (!mounted) return;
      setState(() {
        _statusMessage = 'ส่งออกข้อมูลเป็น JSON และคัดลอกลงคลิปบอร์ดแล้ว';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'ส่งออกข้อมูลไม่สำเร็จ: $e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importJson() async {
    final raw = _jsonCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _isError = true;
        _statusMessage = 'กรุณาวางข้อมูล JSON สำรองก่อนนำเข้า';
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final summary = await AppDb.instance.importFromJson(
        raw,
        replaceExisting: _replaceExisting,
      );
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'นำเข้าสำเร็จ: ประวัติ ${summary.historyCount} รายการ, '
            'Unit Cost ${summary.unitCostCount} รายการ, '
            'ตั้งค่า ${summary.presetCount} รายการ';
      });
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = e.message.toString();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = 'นำเข้าไม่สำเร็จ: $e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('สำรอง / กู้คืนข้อมูล (JSON)'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _exportJson,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Export JSON'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _busy ? null : _importJson,
                      icon: const Icon(Icons.download),
                      label: const Text('Import JSON'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _replaceExisting,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _replaceExisting = v ?? false),
                title: const Text('แทนที่ข้อมูลเดิมทั้งหมดเมื่อ Import'),
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _jsonCtrl,
                maxLines: 8,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                decoration: const InputDecoration(
                  labelText: 'ข้อมูลสำรอง JSON (คัดลอกเก็บไว้หรือวางเพื่อนำเข้า)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _isError
                        ? theme.colorScheme.error
                        : theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ปิด'),
        ),
      ],
    );
  }
}
