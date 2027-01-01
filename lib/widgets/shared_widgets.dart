import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shared numeric input with optional Phase 5 OCR hook (`onScanNumber`)
/// and optional global memory paste button.
class SafeNumberField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? suffixText;
  final String? errorText;
  final VoidCallback? onScanNumber;
  final VoidCallback? onPasteMemory;
  final ValueChanged<String>? onChanged;
  final bool allowNegative;
  final bool allowDecimal;

  const SafeNumberField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.suffixText,
    this.errorText,
    this.onScanNumber,
    this.onPasteMemory,
    this.onChanged,
    this.allowNegative = false,
    this.allowDecimal = true,
  });

  @override
  Widget build(BuildContext context) {
    final hasTrailingActions = onPasteMemory != null || onScanNumber != null;
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(
        decimal: allowDecimal,
        signed: allowNegative,
      ),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffixText,
        errorText: errorText,
        border: const OutlineInputBorder(),
        isDense: true,
        suffixIcon: hasTrailingActions
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onPasteMemory != null)
                    IconButton(
                      tooltip: 'วางค่าจากหน่วยความจำ M',
                      icon: const Icon(Icons.content_paste_go, size: 18),
                      onPressed: onPasteMemory,
                    ),
                  if (onScanNumber != null)
                    IconButton(
                      tooltip: 'สแกนตัวเลข (Phase 5 OCR)',
                      icon: const Icon(Icons.document_scanner_outlined,
                          size: 18),
                      onPressed: onScanNumber,
                    ),
                ],
              )
            : null,
      ),
    );
  }
}

/// Top AppBar chip displaying global Memory `M`. Tap to copy to clipboard.
class MemoryChip extends StatelessWidget {
  final String value;
  final VoidCallback? onClear;

  const MemoryChip({
    super.key,
    required this.value,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InputChip(
        avatar: const Icon(Icons.memory, size: 16),
        label: Text('M: $value'),
        tooltip: 'แตะเพื่อคัดลอกค่า M',
        onPressed: () {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('คัดลอกค่า M ($value) แล้ว'),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        onDeleted: onClear,
        deleteButtonTooltipMessage: 'ล้างค่า M',
      ),
    );
  }
}
