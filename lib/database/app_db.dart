import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class BackupImportSummary {
  final int historyCount;
  final int unitCostCount;
  final int presetCount;

  const BackupImportSummary({
    required this.historyCount,
    required this.unitCostCount,
    required this.presetCount,
  });
}

class CalcHistoryEntry {
  final int? id;
  final String mode;
  final String expression;
  final String result;
  final String createdAt;

  const CalcHistoryEntry({
    this.id,
    required this.mode,
    required this.expression,
    required this.result,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'mode': mode,
        'expression': expression,
        'result': result,
        'created_at': createdAt,
      };

  factory CalcHistoryEntry.fromMap(Map<String, Object?> map) =>
      CalcHistoryEntry(
        id: map['id'] as int?,
        mode: map['mode'] as String? ?? '',
        expression: map['expression'] as String? ?? '',
        result: map['result'] as String? ?? '',
        createdAt: map['created_at'] as String? ?? '',
      );
}

class UnitCostRecord {
  final int? id;
  final String name;
  final String price;
  final String ship1;
  final String ship2;
  final String units;
  final String proteinPerUnit;
  final String yieldPercent;
  final String createdAt;

  const UnitCostRecord({
    this.id,
    required this.name,
    required this.price,
    required this.ship1,
    required this.ship2,
    required this.units,
    required this.proteinPerUnit,
    required this.yieldPercent,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'price': price,
        'ship1': ship1,
        'ship2': ship2,
        'units': units,
        'protein_per_unit': proteinPerUnit,
        'yield_percent': yieldPercent,
        'created_at': createdAt,
      };

  factory UnitCostRecord.fromMap(Map<String, Object?> map) => UnitCostRecord(
        id: map['id'] as int?,
        name: map['name'] as String? ?? '',
        price: map['price'] as String? ?? '0',
        ship1: map['ship1'] as String? ?? '0',
        ship2: map['ship2'] as String? ?? '0',
        units: map['units'] as String? ?? '1',
        proteinPerUnit: map['protein_per_unit'] as String? ?? '0',
        yieldPercent: map['yield_percent'] as String? ?? '100',
        createdAt: map['created_at'] as String? ?? '',
      );
}

class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  Database? _db;
  bool _useMemoryFallback = false;
  Future<void>? _initFuture;

  // In-memory fallback stores for Web / Desktop without sqflite FFI.
  int _nextHistoryId = 1;
  int _nextUnitCostId = 1;
  final List<CalcHistoryEntry> _memHistory = [];
  final List<UnitCostRecord> _memUnitCosts = [];
  final Map<String, String> _memPresets = {};
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  bool get isUsingMemoryFallback => _useMemoryFallback;

  Future<void> init() => _initFuture ??= _doInit();

  Future<void> _doInit() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      _useMemoryFallback = true;
      return;
    }

    try {
      final dbDir = await getDatabasesPath();
      final dbPath = p.join(dbDir, 'omni_calc_offline.db');
      _db = await openDatabase(
        dbPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE calc_history (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              mode TEXT NOT NULL,
              expression TEXT NOT NULL,
              result TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE unit_cost_items (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              price TEXT NOT NULL,
              ship1 TEXT NOT NULL,
              ship2 TEXT NOT NULL,
              units TEXT NOT NULL,
              protein_per_unit TEXT NOT NULL,
              yield_percent TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE presets (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        },
      );
    } catch (_) {
      _useMemoryFallback = true;
    }
  }

  Future<int> insertHistory(CalcHistoryEntry entry) async {
    await init();
    if (_useMemoryFallback || _db == null) {
      final saved = CalcHistoryEntry(
        id: _nextHistoryId++,
        mode: entry.mode,
        expression: entry.expression,
        result: entry.result,
        createdAt: entry.createdAt,
      );
      _memHistory.insert(0, saved);
      return saved.id!;
    }
    return _db!.insert('calc_history', entry.toMap());
  }

  Future<List<CalcHistoryEntry>> getHistory(String mode,
      {int limit = 100}) async {
    await init();
    if (_useMemoryFallback || _db == null) {
      return _memHistory
          .where((e) => e.mode == mode)
          .take(limit)
          .toList(growable: false);
    }
    final rows = await _db!.query(
      'calc_history',
      where: 'mode = ?',
      whereArgs: [mode],
      orderBy: 'id DESC',
      limit: limit,
    );
    return rows.map(CalcHistoryEntry.fromMap).toList(growable: false);
  }

  Future<void> clearHistory(String mode) async {
    await init();
    if (_useMemoryFallback || _db == null) {
      _memHistory.removeWhere((e) => e.mode == mode);
      revision.value++;
      return;
    }
    await _db!.delete('calc_history', where: 'mode = ?', whereArgs: [mode]);
    revision.value++;
  }

  Future<void> clearAllHistory() async {
    await init();
    if (_useMemoryFallback || _db == null) {
      _memHistory.clear();
      revision.value++;
      return;
    }
    await _db!.delete('calc_history');
    revision.value++;
  }

  Future<int> insertUnitCost(UnitCostRecord record) async {
    await init();
    if (_useMemoryFallback || _db == null) {
      final saved = UnitCostRecord(
        id: _nextUnitCostId++,
        name: record.name,
        price: record.price,
        ship1: record.ship1,
        ship2: record.ship2,
        units: record.units,
        proteinPerUnit: record.proteinPerUnit,
        yieldPercent: record.yieldPercent,
        createdAt: record.createdAt,
      );
      _memUnitCosts.add(saved);
      return saved.id!;
    }
    return _db!.insert('unit_cost_items', record.toMap());
  }

  Future<List<UnitCostRecord>> getUnitCosts() async {
    await init();
    if (_useMemoryFallback || _db == null) {
      return List<UnitCostRecord>.unmodifiable(_memUnitCosts);
    }
    final rows = await _db!.query('unit_cost_items', orderBy: 'id DESC');
    return rows.map(UnitCostRecord.fromMap).toList(growable: false);
  }

  Future<void> deleteUnitCost(int id) async {
    await init();
    if (_useMemoryFallback || _db == null) {
      _memUnitCosts.removeWhere((e) => e.id == id);
      return;
    }
    await _db!.delete('unit_cost_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> savePreset(String key, String value) async {
    await init();
    if (_useMemoryFallback || _db == null) {
      _memPresets[key] = value;
      return;
    }
    await _db!.insert(
      'presets',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getPreset(String key) async {
    await init();
    if (_useMemoryFallback || _db == null) {
      return _memPresets[key];
    }
    final rows = await _db!.query(
      'presets',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  /// Exports all SQLite / in-memory data into a formatted JSON backup string.
  Future<String> exportToJson() async {
    await init();
    final List<Map<String, Object?>> historyRows;
    final List<Map<String, Object?>> unitCostRows;
    final Map<String, String> presetMap;

    if (_useMemoryFallback || _db == null) {
      historyRows = _memHistory.reversed.map((e) => e.toMap()).toList();
      unitCostRows = _memUnitCosts.map((e) => e.toMap()).toList();
      presetMap = Map<String, String>.from(_memPresets);
    } else {
      historyRows = await _db!.query('calc_history', orderBy: 'id ASC');
      unitCostRows = await _db!.query('unit_cost_items', orderBy: 'id ASC');
      final pRows = await _db!.query('presets');
      presetMap = {
        for (final r in pRows)
          if (r['key'] is String && r['value'] is String)
            r['key']! as String: r['value']! as String,
      };
    }

    final payload = {
      'app': 'omni_calc_offline',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'calc_history': historyRows,
      'unit_cost_items': unitCostRows,
      'presets': presetMap,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Imports data from a JSON backup string. Validates structure before writing.
  Future<BackupImportSummary> importFromJson(
    String jsonText, {
    bool replaceExisting = false,
  }) async {
    await init();
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      throw ArgumentError('รูปแบบไฟล์สำรอง JSON ไม่ถูกต้อง');
    }
    if (decoded is! Map<String, dynamic>) {
      throw ArgumentError('โครงสร้าง JSON ต้องเป็น Object');
    }
    if (decoded['app'] != 'omni_calc_offline' ||
        decoded['schemaVersion'] != 1) {
      throw ArgumentError(
        'ไฟล์ JSON นี้ไม่ใช่ไฟล์สำรองของ omni_calc_offline (schemaVersion 1)',
      );
    }

    final rawHistory = decoded['calc_history'];
    final rawUnitCosts = decoded['unit_cost_items'];
    final rawPresets = decoded['presets'];

    if (rawHistory != null && rawHistory is! List) {
      throw ArgumentError('ฟิลด์ calc_history ไม่ถูกต้อง');
    }
    if (rawUnitCosts != null && rawUnitCosts is! List) {
      throw ArgumentError('ฟิลด์ unit_cost_items ไม่ถูกต้อง');
    }
    if (rawPresets != null && rawPresets is! Map) {
      throw ArgumentError('ฟิลด์ presets ไม่ถูกต้อง');
    }

    final historyItems = <CalcHistoryEntry>[];
    if (rawHistory is List) {
      for (final item in rawHistory) {
        if (item is Map) {
          final map = Map<String, Object?>.from(item);
          historyItems.add(
            CalcHistoryEntry(
              mode: (map['mode'] ?? '').toString(),
              expression: (map['expression'] ?? '').toString(),
              result: (map['result'] ?? '').toString(),
              createdAt: (map['created_at'] ?? DateTime.now().toIso8601String())
                  .toString(),
            ),
          );
        }
      }
    }

    final unitCostItems = <UnitCostRecord>[];
    if (rawUnitCosts is List) {
      for (final item in rawUnitCosts) {
        if (item is Map) {
          final map = Map<String, Object?>.from(item);
          unitCostItems.add(
            UnitCostRecord(
              name: (map['name'] ?? '').toString(),
              price: (map['price'] ?? '0').toString(),
              ship1: (map['ship1'] ?? '0').toString(),
              ship2: (map['ship2'] ?? '0').toString(),
              units: (map['units'] ?? '1').toString(),
              proteinPerUnit: (map['protein_per_unit'] ?? '0').toString(),
              yieldPercent: (map['yield_percent'] ?? '100').toString(),
              createdAt: (map['created_at'] ?? DateTime.now().toIso8601String())
                  .toString(),
            ),
          );
        }
      }
    }

    final presetItems = <String, String>{};
    if (rawPresets is Map) {
      rawPresets.forEach((k, v) {
        presetItems[k.toString()] = v.toString();
      });
    }

    if (_useMemoryFallback || _db == null) {
      if (replaceExisting) {
        _memHistory.clear();
        _memUnitCosts.clear();
        _memPresets.clear();
      }
      for (final h in historyItems) {
        await insertHistory(h);
      }
      for (final u in unitCostItems) {
        await insertUnitCost(u);
      }
      _memPresets.addAll(presetItems);
    } else {
      await _db!.transaction((txn) async {
        if (replaceExisting) {
          await txn.delete('calc_history');
          await txn.delete('unit_cost_items');
          await txn.delete('presets');
        }
        for (final h in historyItems) {
          await txn.insert('calc_history', h.toMap());
        }
        for (final u in unitCostItems) {
          await txn.insert('unit_cost_items', u.toMap());
        }
        for (final entry in presetItems.entries) {
          await txn.insert(
            'presets',
            {'key': entry.key, 'value': entry.value},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
    }

    revision.value++;
    return BackupImportSummary(
      historyCount: historyItems.length,
      unitCostCount: unitCostItems.length,
      presetCount: presetItems.length,
    );
  }
}
