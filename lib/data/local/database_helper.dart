import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/expense_model.dart';
import '../../models/group_model.dart';
import '../../models/payment_model.dart';
import '../../models/user_model.dart';
import '../../utils/currency_utils.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'splitpay.db');

    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK(sync_status IN ('pending', 'synced'))
      )
    ''');

    await db.execute('''
      CREATE TABLE groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        creator_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK(sync_status IN ('pending', 'synced')),
        FOREIGN KEY (creator_id)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE group_members (
        group_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        PRIMARY KEY (group_id, user_id),
        FOREIGN KEY (group_id)
          REFERENCES groups(id)
          ON DELETE CASCADE,
        FOREIGN KEY (user_id)
          REFERENCES users(id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        group_id TEXT NOT NULL,
        description TEXT NOT NULL,
        amount INTEGER NOT NULL CHECK(amount > 0),
        currency TEXT NOT NULL,
        date TEXT NOT NULL,
        payer_id TEXT NOT NULL,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK(sync_status IN ('pending', 'synced')),
        FOREIGN KEY (group_id)
          REFERENCES groups(id)
          ON DELETE RESTRICT,
        FOREIGN KEY (payer_id)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE expense_participants (
        expense_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        share_amount INTEGER NOT NULL CHECK(share_amount >= 0),
        PRIMARY KEY (expense_id, user_id),
        FOREIGN KEY (expense_id)
          REFERENCES expenses(id)
          ON DELETE CASCADE,
        FOREIGN KEY (user_id)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE payments (
        id TEXT PRIMARY KEY,
        group_id TEXT NOT NULL,
        debtor_id TEXT NOT NULL,
        creditor_id TEXT NOT NULL,
        amount INTEGER NOT NULL CHECK(amount > 0),
        currency TEXT NOT NULL,
        paid_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'pending'
          CHECK(sync_status IN ('pending', 'synced')),
        CHECK(debtor_id != creditor_id),
        FOREIGN KEY (group_id)
          REFERENCES groups(id)
          ON DELETE RESTRICT,
        FOREIGN KEY (debtor_id)
          REFERENCES users(id)
          ON DELETE RESTRICT,
        FOREIGN KEY (creditor_id)
          REFERENCES users(id)
          ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_groups_creator
      ON groups(creator_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_group_members_user
      ON group_members(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_expenses_group
      ON expenses(group_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_expenses_date
      ON expenses(date)
    ''');

    await db.execute('''
      CREATE INDEX idx_payments_group
      ON payments(group_id)
    ''');
  }

  // USUARIOS

  Future<void> insertUser(UserModel user) async {
    final db = await database;

    if (user.id.trim().isEmpty) {
      throw ArgumentError('El usuario debe tener un identificador.');
    }

    if (user.name.trim().isEmpty) {
      throw ArgumentError('El usuario debe tener un nombre.');
    }

    if (user.email.trim().isEmpty) {
      throw ArgumentError('El usuario debe tener un correo.');
    }

    await db.insert('users', {
      ...user.toMap(),
      'id': user.id.trim(),
      'name': user.name.trim(),
      'email': user.email.trim(),
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<List<UserModel>> getUsers() async {
    final db = await database;

    final result = await db.query('users', orderBy: 'name ASC');

    return result.map(UserModel.fromMap).toList();
  }

  Future<UserModel?> getUserById(String id) async {
    if (id.trim().isEmpty) {
      throw ArgumentError('El identificador del usuario no puede estar vacío.');
    }

    final db = await database;

    final result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id.trim()],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return UserModel.fromMap(result.first);
  }

  // GRUPOS

  Future<void> insertGroup(GroupModel group) async {
    final db = await database;

    if (group.id.trim().isEmpty) {
      throw ArgumentError('El grupo debe tener un identificador.');
    }

    if (group.creatorId.trim().isEmpty) {
      throw ArgumentError('El grupo debe tener un creador.');
    }

    if (group.name.trim().isEmpty) {
      throw ArgumentError('El grupo debe tener un nombre.');
    }

    final members = group.memberIds.map((id) => id.trim()).toSet().toList();

    if (members.any((id) => id.isEmpty)) {
      throw ArgumentError('Los integrantes deben tener identificadores.');
    }

    if (!members.contains(group.creatorId.trim())) {
      members.add(group.creatorId.trim());
    }

    await db.transaction((txn) async {
      await txn.insert('groups', {
        'id': group.id.trim(),
        'name': group.name.trim(),
        'creator_id': group.creatorId.trim(),
        'created_at': group.createdAt.toIso8601String(),
      });

      for (final memberId in members) {
        await txn.insert('group_members', {
          'group_id': group.id.trim(),
          'user_id': memberId,
        });
      }
    });
  }

  Future<void> addGroupMember(String groupId, String userId) async {
    if (groupId.trim().isEmpty || userId.trim().isEmpty) {
      throw ArgumentError(
        'Los identificadores del grupo y usuario son obligatorios.',
      );
    }

    final db = await database;

    await db.transaction((txn) async {
      await txn.insert('group_members', {
        'group_id': groupId.trim(),
        'user_id': userId.trim(),
      });

      await txn.update(
        'groups',
        {'sync_status': 'pending'},
        where: 'id = ?',
        whereArgs: [groupId.trim()],
      );
    });
  }

  Future<List<GroupModel>> getGroupsForUser(String userId) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('El identificador del usuario no puede estar vacío.');
    }

    final db = await database;

    final result = await db.rawQuery(
      '''
      SELECT g.*
      FROM groups g
      INNER JOIN group_members gm
        ON g.id = gm.group_id
      WHERE gm.user_id = ?
      ORDER BY g.created_at DESC
      ''',
      [userId.trim()],
    );

    final groups = <GroupModel>[];

    for (final row in result) {
      final members = await db.query(
        'group_members',
        columns: ['user_id'],
        where: 'group_id = ?',
        whereArgs: [row['id']],
        orderBy: 'user_id ASC',
      );

      groups.add(
        GroupModel.fromMap({
          ...row,
          'member_ids': members
              .map((member) => member['user_id'] as String)
              .toList(),
        }),
      );
    }

    return groups;
  }

  Future<List<UserModel>> getGroupMembers(String groupId) async {
    if (groupId.trim().isEmpty) {
      throw ArgumentError('El identificador del grupo no puede estar vacío.');
    }

    final db = await database;

    final result = await db.rawQuery(
      '''
      SELECT u.*
      FROM users u
      INNER JOIN group_members gm
        ON u.id = gm.user_id
      WHERE gm.group_id = ?
      ORDER BY u.name ASC
      ''',
      [groupId.trim()],
    );

    return result.map(UserModel.fromMap).toList();
  }

  // GASTOS

  Future<void> insertExpense(ExpenseModel expense) async {
    if (expense.id.trim().isEmpty) {
      throw ArgumentError('El gasto debe tener un identificador.');
    }

    if (expense.groupId.trim().isEmpty) {
      throw ArgumentError('El gasto debe pertenecer a un grupo.');
    }

    if (expense.description.trim().isEmpty) {
      throw ArgumentError('El gasto debe tener una descripción.');
    }

    if (expense.amount <= 0) {
      throw ArgumentError('El importe debe ser mayor que cero.');
    }

    final currency = CurrencyUtils.normalize(expense.currency);

    if (expense.payerId.trim().isEmpty) {
      throw ArgumentError('El gasto debe tener un pagador.');
    }

    if (expense.participants.isEmpty) {
      throw ArgumentError('El gasto debe tener participantes.');
    }

    final participantIds = expense.participants
        .map((participant) => participant.userId.trim())
        .toList();

    if (participantIds.any((id) => id.isEmpty)) {
      throw ArgumentError('Los participantes deben tener identificadores.');
    }

    if (participantIds.toSet().length != participantIds.length) {
      throw ArgumentError('Hay participantes duplicados.');
    }

    if (expense.participants.any(
      (participant) => participant.shareAmount < 0,
    )) {
      throw ArgumentError('Las participaciones no pueden ser negativas.');
    }

    final totalShares = expense.participants.fold<int>(
      0,
      (total, participant) => total + participant.shareAmount,
    );

    if (totalShares != expense.amount) {
      throw ArgumentError('Las participaciones deben sumar el importe total.');
    }

    final db = await database;

    await db.transaction((txn) async {
      final group = await txn.query(
        'groups',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [expense.groupId.trim()],
      );

      if (group.isEmpty) {
        throw ArgumentError('El grupo no existe.');
      }

      final members = await txn.query(
        'group_members',
        columns: ['user_id'],
        where: 'group_id = ?',
        whereArgs: [expense.groupId.trim()],
      );

      final memberIds = members
          .map((member) => member['user_id'] as String)
          .toSet();

      if (!memberIds.contains(expense.payerId.trim())) {
        throw ArgumentError('El pagador no pertenece al grupo.');
      }

      if (!memberIds.containsAll(participantIds)) {
        throw ArgumentError(
          'Todos los participantes deben pertenecer al grupo.',
        );
      }

      await txn.insert('expenses', {
        'id': expense.id.trim(),
        'group_id': expense.groupId.trim(),
        'description': expense.description.trim(),
        'amount': expense.amount,
        'currency': currency,
        'date': expense.date.toIso8601String(),
        'payer_id': expense.payerId.trim(),
        'created_at': expense.createdAt.toIso8601String(),
      });

      for (var index = 0; index < expense.participants.length; index++) {
        final participant = expense.participants[index];

        await txn.insert('expense_participants', {
          'expense_id': expense.id.trim(),
          'user_id': participant.userId.trim(),
          'share_amount': participant.shareAmount,
        });
      }
    });
  }

  Future<List<ExpenseModel>> getExpensesByGroup(String groupId) async {
    if (groupId.trim().isEmpty) {
      throw ArgumentError('El identificador del grupo no puede estar vacío.');
    }

    final db = await database;

    final result = await db.query(
      'expenses',
      where: 'group_id = ?',
      whereArgs: [groupId.trim()],
      orderBy: 'date DESC',
    );

    final expenses = <ExpenseModel>[];

    for (final row in result) {
      final participants = await db.query(
        'expense_participants',
        where: 'expense_id = ?',
        whereArgs: [row['id']],
        orderBy: 'user_id ASC',
      );

      expenses.add(
        ExpenseModel.fromMap({
          ...row,
          'participants': participants.map((participant) {
            return {
              'user_id': participant['user_id'],
              'share_amount': participant['share_amount'],
            };
          }).toList(),
        }),
      );
    }

    return expenses;
  }

  // PAGOS

  Future<void> insertPayment(PaymentModel payment) async {
    if (payment.id.trim().isEmpty) {
      throw ArgumentError('El pago debe tener un identificador.');
    }

    if (payment.groupId.trim().isEmpty) {
      throw ArgumentError('El pago debe pertenecer a un grupo.');
    }

    if (payment.amount <= 0) {
      throw ArgumentError('El importe del pago debe ser mayor que cero.');
    }

    final currency = CurrencyUtils.normalize(payment.currency);

    if (payment.debtorId.trim().isEmpty || payment.creditorId.trim().isEmpty) {
      throw ArgumentError('Los usuarios del pago deben tener identificadores.');
    }

    if (payment.debtorId.trim() == payment.creditorId.trim()) {
      throw ArgumentError('El pagador y el receptor deben ser diferentes.');
    }

    final db = await database;

    await db.transaction((txn) async {
      final members = await txn.query(
        'group_members',
        columns: ['user_id'],
        where: 'group_id = ?',
        whereArgs: [payment.groupId.trim()],
      );

      final memberIds = members
          .map((member) => member['user_id'] as String)
          .toSet();

      if (!memberIds.contains(payment.debtorId.trim()) ||
          !memberIds.contains(payment.creditorId.trim())) {
        throw ArgumentError('Ambos usuarios deben pertenecer al grupo.');
      }

      await txn.insert('payments', {
        'id': payment.id.trim(),
        'group_id': payment.groupId.trim(),
        'debtor_id': payment.debtorId.trim(),
        'creditor_id': payment.creditorId.trim(),
        'amount': payment.amount,
        'currency': currency,
        'paid_at': payment.paidAt.toIso8601String(),
        'created_at': payment.createdAt.toIso8601String(),
      });
    });
  }

  Future<List<PaymentModel>> getPaymentsByGroup(String groupId) async {
    if (groupId.trim().isEmpty) {
      throw ArgumentError('El identificador del grupo no puede estar vacío.');
    }

    final db = await database;

    final result = await db.query(
      'payments',
      where: 'group_id = ?',
      whereArgs: [groupId.trim()],
      orderBy: 'paid_at DESC',
    );

    return result.map(PaymentModel.fromMap).toList();
  }

  // SINCRONIZACIÓN

  Future<Map<String, List<Map<String, dynamic>>>>
  getPendingSyncRecords() async {
    final db = await database;

    final pending = <String, List<Map<String, dynamic>>>{};

    pending['users'] = await db.query(
      'users',
      where: 'sync_status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );

    final groups = await db.query(
      'groups',
      where: 'sync_status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );

    pending['groups'] = [];

    for (final group in groups) {
      final members = await db.query(
        'group_members',
        columns: ['user_id'],
        where: 'group_id = ?',
        whereArgs: [group['id']],
        orderBy: 'user_id ASC',
      );

      pending['groups']!.add({
        ...group,
        'member_ids': members
            .map((member) => member['user_id'] as String)
            .toList(),
      });
    }

    final expenses = await db.query(
      'expenses',
      where: 'sync_status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );

    pending['expenses'] = [];

    for (final expense in expenses) {
      final participants = await db.query(
        'expense_participants',
        where: 'expense_id = ?',
        whereArgs: [expense['id']],
        orderBy: 'user_id ASC',
      );

      pending['expenses']!.add({
        ...expense,
        'participants': participants.map((participant) {
          return {
            'user_id': participant['user_id'],
            'share_amount': participant['share_amount'],
          };
        }).toList(),
      });
    }

    pending['payments'] = await db.query(
      'payments',
      where: 'sync_status = ?',
      whereArgs: ['pending'],
      orderBy: 'created_at ASC',
    );

    return pending;
  }

  Future<void> markAsSynced(String table, String id) async {
    const allowedTables = {'users', 'groups', 'expenses', 'payments'};

    if (!allowedTables.contains(table)) {
      throw ArgumentError('Tabla no permitida.');
    }

    if (id.trim().isEmpty) {
      throw ArgumentError('El identificador no puede estar vacío.');
    }

    final db = await database;

    final updatedRows = await db.update(
      table,
      {'sync_status': 'synced'},
      where: 'id = ?',
      whereArgs: [id.trim()],
    );

    if (updatedRows == 0) {
      throw StateError(
        'No existe un registro con identificador "$id" en "$table".',
      );
    }
  }

  // CIERRE

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
