import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gastofacil/data/local/database_helper.dart';
import 'package:gastofacil/models/expense_model.dart';
import 'package:gastofacil/models/expense_participant_model.dart';
import 'package:gastofacil/models/group_model.dart';
import 'package:gastofacil/models/user_model.dart';
import 'package:gastofacil/repositories/implementations/local/local_expense_repository.dart';

void main() {
  late DatabaseHelper dbHelper;
  late LocalExpenseRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
    await dbHelper.close();

    final path = join(await getDatabasesPath(), 'splitpay.db');
    await databaseFactory.deleteDatabase(path);

    repository = LocalExpenseRepository(databaseHelper: dbHelper);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  Future<void> insertTestGroup() async {
    for (final id in ['ana', 'juan', 'luis']) {
      await dbHelper.insertUser(
        UserModel(
          id: id,
          name: 'Usuario $id',
          email: '$id@test.com',
          createdAt: DateTime(2026, 12, 3),
        ),
      );
    }

    await dbHelper.insertGroup(
      GroupModel(
        id: 'group1',
        name: 'Grupo de prueba',
        creatorId: 'ana',
        memberIds: const ['ana', 'juan', 'luis'],
        createdAt: DateTime(2026, 12, 3),
      ),
    );
  }

  ExpenseModel createExpense() {
    return ExpenseModel(
      id: 'expense1',
      groupId: 'group1',
      description: 'Compra de prueba',
      amount: 100,
      currency: 'COP',
      date: DateTime(2026, 12, 3),
      payerId: 'ana',
      participants: const [
        ExpenseParticipantModel(userId: 'ana', shareAmount: 34),
        ExpenseParticipantModel(userId: 'juan', shareAmount: 33),
        ExpenseParticipantModel(userId: 'luis', shareAmount: 33),
      ],
      createdAt: DateTime(2026, 12, 3),
    );
  }

  group('LocalExpenseRepository', () {
    test('Inserta y consulta un gasto con sus participantes', () async {
      await insertTestGroup();

      await repository.insertExpense(createExpense());

      final expenses = await repository.getExpensesByGroup('group1');

      expect(expenses.length, 1);
      expect(expenses.first.id, 'expense1');
      expect(expenses.first.description, 'Compra de prueba');
      expect(expenses.first.amount, 100);
      expect(expenses.first.currency, 'COP');
      expect(expenses.first.participants.length, 3);
    });

    test('Conserva la distribución de los importes', () async {
      await insertTestGroup();
      await repository.insertExpense(createExpense());

      final expenses = await repository.getExpensesByGroup('group1');
      final participants = expenses.first.participants;

      final ana = participants.firstWhere((p) => p.userId == 'ana');
      final juan = participants.firstWhere((p) => p.userId == 'juan');
      final luis = participants.firstWhere((p) => p.userId == 'luis');

      expect(ana.shareAmount, 34);
      expect(juan.shareAmount, 33);
      expect(luis.shareAmount, 33);
    });

    test('Devuelve una lista vacía cuando no hay gastos', () async {
      await insertTestGroup();

      final expenses = await repository.getExpensesByGroup('group1');

      expect(expenses, isEmpty);
    });
  });
}
