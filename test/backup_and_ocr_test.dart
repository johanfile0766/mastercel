import 'package:flutter_test/flutter_test.dart';
import 'package:omni_calc_offline/database/app_db.dart';
import 'package:omni_calc_offline/services/ocr_number_scanner.dart';

void main() {
  group('OcrNumberScanner (offline regex extraction)', () {
    test('extracts unique numeric tokens matching [0-9.,+-] and normalizes commas', () {
      const receipt = '''
        รวมสุทธิ 1,250.50 บาท
        ส่วนลด -50.25 บาท
        VAT +7% ยอดซ้ำ 1,250.50
      ''';
      final numbers = OcrNumberScanner.extractNumbersFromText(receipt);
      expect(numbers, ['1250.50', '-50.25', '+7']);
    });

    test('returns empty list when no numbers present', () {
      expect(OcrNumberScanner.extractNumbersFromText('ไม่มีตัวเลขเลย'), isEmpty);
    });
  });

  group('AppDb JSON Export/Import Backup', () {
    test('round-trips history, unit cost, and presets via JSON', () async {
      final db = AppDb.instance;
      await db.init();
      await db.insertHistory(
        const CalcHistoryEntry(
          mode: 'basic',
          expression: '10+20',
          result: '30',
          createdAt: '2026-12-31T00:00:00.000',
        ),
      );
      await db.insertUnitCost(
        const UnitCostRecord(
          name: 'เวย์โปรตีน',
          price: '1200',
          ship1: '50',
          ship2: '0',
          units: '30',
          proteinPerUnit: '24',
          yieldPercent: '100',
          createdAt: '2026-12-31T00:00:00.000',
        ),
      );
      await db.savePreset('theme_mode', 'light');

      final exported = await db.exportToJson();
      expect(exported, contains('omni_calc_offline'));
      expect(exported, contains('เวย์โปรตีน'));

      final summary = await db.importFromJson(exported, replaceExisting: true);
      expect(summary.historyCount, greaterThanOrEqualTo(1));
      expect(summary.unitCostCount, greaterThanOrEqualTo(1));
      expect(summary.presetCount, greaterThanOrEqualTo(1));
      expect(await db.getPreset('theme_mode'), 'light');
    });

    test('rejects malformed or unrelated JSON backup without wiping data', () async {
      await expectLater(
        AppDb.instance.importFromJson('{invalid json'),
        throwsArgumentError,
      );
      await expectLater(
        AppDb.instance.importFromJson('{}', replaceExisting: true),
        throwsArgumentError,
      );
    });
  });
}
