import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Offline number-only OCR scanner powered by on-device ML Kit (`google_mlkit_text_recognition`).
/// Filters recognized text strictly to numeric tokens matching `[0-9.,+-]`.
class OcrNumberScanner {
  static final RegExp _numericTokenRegex =
      RegExp(r'[+-]?(?:\d{1,3}(?:,\d{3})+|\d+)(?:\.\d+)?|[+-]?\.\d+');

  static bool get isMobileSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Pure Dart extractor: pulls unique numeric tokens matching `[0-9.,+-]`
  /// and normalizes commas for direct insertion into numeric fields.
  static List<String> extractNumbersFromText(String rawText) {
    final matches = _numericTokenRegex.allMatches(rawText);
    final seen = <String>{};
    final results = <String>[];
    for (final m in matches) {
      final token = m.group(0);
      if (token == null || token.isEmpty) continue;
      final normalized = token.replaceAll(',', '');
      if (seen.add(normalized)) {
        results.add(normalized);
      }
    }
    return results;
  }

  /// Captures or picks an image and runs offline on-device ML Kit OCR.
  static Future<List<String>> scanNumbersFromSource(ImageSource source) async {
    if (!isMobileSupported) {
      throw UnsupportedError(
        'การสแกนผ่านกล้อง ML Kit รองรับเฉพาะ Android และ iOS',
      );
    }
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 90);
    if (picked == null) return const [];

    final inputImage = InputImage.fromFilePath(picked.path);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      return extractNumbersFromText(recognized.text);
    } finally {
      await recognizer.close();
    }
  }

  /// Opens a Thai tap-to-fill preview modal. Returns the selected number string or `null`.
  static Future<String?> showNumberScannerModal(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _OcrScannerSheet(),
    );
  }
}

class _OcrScannerSheet extends StatefulWidget {
  const _OcrScannerSheet();

  @override
  State<_OcrScannerSheet> createState() => _OcrScannerSheetState();
}

class _OcrScannerSheetState extends State<_OcrScannerSheet> {
  final _manualTextCtrl = TextEditingController();
  List<String> _detected = const [];
  bool _scanning = false;
  String? _statusError;

  @override
  void dispose() {
    _manualTextCtrl.dispose();
    super.dispose();
  }

  Future<void> _scan(ImageSource source) async {
    setState(() {
      _scanning = true;
      _statusError = null;
    });
    try {
      final numbers = await OcrNumberScanner.scanNumbersFromSource(source);
      if (!mounted) return;
      setState(() {
        _detected = numbers;
        if (numbers.isEmpty) {
          _statusError = 'ไม่พบตัวเลขในภาพ หรือผู้ใช้ยกเลิกการเลือกภาพ';
        }
      });
    } on UnsupportedError catch (e) {
      if (!mounted) return;
      setState(() => _statusError = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusError = 'ไม่สามารถสแกนภาพได้: $e');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  void _extractFromPastedText() {
    final nums = OcrNumberScanner.extractNumbersFromText(_manualTextCtrl.text);
    setState(() {
      _detected = nums;
      _statusError = nums.isEmpty ? 'ไม่พบตัวเลขในข้อความที่วาง' : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Text(
            'สแกนตัวเลขออฟไลน์ (ML Kit OCR)',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'ดึงเฉพาะตัวเลข [0-9.,+-] แล้วแตะเพื่อกรอกลงช่องทันที (ทำงานออฟไลน์ 100%)',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed:
                      _scanning ? null : () => _scan(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('ถ่ายรูปสแกน'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed:
                      _scanning ? null : () => _scan(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('เลือกจากคลังภาพ'),
                ),
              ),
            ],
          ),
          if (!OcrNumberScanner.isMobileSupported) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _manualTextCtrl,
              decoration: InputDecoration(
                labelText: 'โหมด Desktop/Web: วางข้อความที่มีตัวเลขเพื่อคัดกรอง',
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: IconButton(
                  tooltip: 'ดึงตัวเลข',
                  icon: const Icon(Icons.filter_alt),
                  onPressed: _extractFromPastedText,
                ),
              ),
              onSubmitted: (_) => _extractFromPastedText(),
            ),
          ],
          if (_scanning) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_statusError != null) ...[
            const SizedBox(height: 10),
            Text(_statusError!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (_detected.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('แตะตัวเลขที่ต้องการกรอก:', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _detected
                  .map(
                    (numStr) => ActionChip(
                      avatar: const Icon(Icons.touch_app, size: 16),
                      label: Text(numStr),
                      onPressed: () => Navigator.of(context).pop(numStr),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
      ),
    );
  }
}
