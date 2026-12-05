import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

typedef FilaLocal = Map<String, dynamic>;

class LocalDatabaseService {
  static Database? _db;
  static final List<FilaLocal> _webGroups = [];
  static final List<FilaLocal> _webExpenses = [];

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'splitpay_local.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE groups (
            id TEXT PRIMARY KEY,
            name TEXT,
            currency TEXT,
            created_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE expenses (
            id TEXT PRIMARY KEY,
            group_id TEXT,
            description TEXT,
            amount REAL,
            currency TEXT,
            paid_by TEXT,
            created_at TEXT,
            synced INTEGER
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> cacheGroups(List<FilaLocal> groups) async {
    if (kIsWeb) {
      for (final g in groups) {
        _webGroups.removeWhere((item) => item['id'] == g['id']);
        _webGroups.insert(0, g);
      }
      return;
    }
    final db = await database;
    if (db == null) return;
    for (final g in groups) {
      await db.insert('groups', g, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<List<FilaLocal>> getCachedGroups() async {
    if (kIsWeb) return List<FilaLocal>.from(_webGroups);
    final db = await database;
    if (db == null) return [];
    return await db.query('groups', orderBy: 'created_at DESC');
  }

  Future<void> cacheExpenses(List<FilaLocal> expenses) async {
    if (kIsWeb) {
      for (final e in expenses) {
        _webExpenses.removeWhere((item) => item['id'] == e['id']);
        _webExpenses.insert(0, e);
      }
      return;
    }
    final db = await database;
    if (db == null) return;
    for (final e in expenses) {
      await db.insert('expenses', e, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<List<FilaLocal>> getCachedExpensesByGroup(String groupId) async {
    if (kIsWeb) {
      return _webExpenses.where((e) => e['group_id'] == groupId).toList();
    }
    final db = await database;
    if (db == null) return [];
    return await db.query('expenses', where: 'group_id = ?', whereArgs: [groupId]);
  }

  Future<List<FilaLocal>> getPendingSyncExpenses() async {
    if (kIsWeb) {
      return _webExpenses.where((e) => e['synced'] == 0).toList();
    }
    final db = await database;
    if (db == null) return [];
    return await db.query('expenses', where: 'synced = 0');
  }

  Future<void> markExpenseSynced(String id) async {
    if (kIsWeb) {
      for (final e in _webExpenses) {
        if (e['id'] == id) e['synced'] = 1;
      }
      return;
    }
    final db = await database;
    if (db == null) return;
    await db.update('expenses', {'synced': 1}, where: 'id = ?', whereArgs: [id]);
  }
}
