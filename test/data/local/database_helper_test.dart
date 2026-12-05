import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gastofacil/data/local/database_helper.dart';
import 'package:gastofacil/models/expense_model.dart';
import 'package:gastofacil/models/expense_participant_model.dart';
import 'package:gastofacil/models/group_model.dart';
import 'package:gastofacil/models/payment_model.dart';
import 'package:gastofacil/models/user_model.dart';

void main() {
  late DatabaseHelper dbHelper;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dbHelper = DatabaseHelper.instance;

    await dbHelper.close();

    final path = join(await getDatabasesPath(), 'splitpay.db');

    await databaseFactory.deleteDatabase(path);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  UserModel createUser(String id) {
    return UserModel(
      id: id,
      name: 'Usuario $id',
      email: '$id@test.com',
      createdAt: DateTime(2026, 12, 3),
    );
  }

  GroupModel createGroup({
    String id = 'group1',
    List<String> members = const ['ana', 'juan', 'luis'],
    String? creatorId,
  }) {
    return GroupModel(
      id: id,
      name: 'Grupo de prueba',
      creatorId: creatorId ?? members.first,
      memberIds: members,
      createdAt: DateTime(2026, 12, 3),
    );
  }

  ExpenseModel createExpense({
    String id = 'expense1',
    String groupId = 'group1',
    int amount = 100,
    String payerId = 'ana',
    String currency = 'COP',
    List<ExpenseParticipantModel>? participants,
  }) {
    return ExpenseModel(
      id: id,
      groupId: groupId,
      description: 'Compra de prueba',
      amount: amount,
      currency: currency,
      date: DateTime(2026, 12, 3),
      payerId: payerId,
      participants:
          participants ??
          const [
            ExpenseParticipantModel(userId: 'ana', shareAmount: 34),
            ExpenseParticipantModel(userId: 'juan', shareAmount: 33),
            ExpenseParticipantModel(userId: 'luis', shareAmount: 33),
          ],
      createdAt: DateTime(2026, 12, 3),
    );
  }

  PaymentModel createPayment({
    String id = 'payment1',
    int amount = 20,
    String debtorId = 'juan',
    String creditorId = 'ana',
    String groupId = 'group1',
    String currency = 'COP',
  }) {
    return PaymentModel(
      id: id,
      groupId: groupId,
      debtorId: debtorId,
      creditorId: creditorId,
      amount: amount,
      currency: currency,
      paidAt: DateTime(2026, 12, 3),
      createdAt: DateTime(2026, 12, 3),
    );
  }

  Future<void> insertTestUsers() async {
    await dbHelper.insertUser(createUser('ana'));
    await dbHelper.insertUser(createUser('juan'));
    await dbHelper.insertUser(createUser('luis'));
  }

  Future<void> insertTestGroup() async {
    await insertTestUsers();
    await dbHelper.insertGroup(createGroup());
  }

  group('DatabaseHelper - Usuarios', () {
    test('Inserta y consulta usuarios', () async {
      await insertTestUsers();

      final users = await dbHelper.getUsers();

      expect(users.length, 3);
      expect(users.map((user) => user.id), contains('ana'));
      expect(users.map((user) => user.id), contains('juan'));

      final user = await dbHelper.getUserById('ana');

      expect(user, isNotNull);
      expect(user!.email, 'ana@test.com');
    });

    test('Rechaza identificadores vacíos al consultar usuarios', () {
      expect(dbHelper.getUserById('  '), throwsArgumentError);
    });
  });

  group('DatabaseHelper - Grupos', () {
    test('Crea un grupo y consulta sus integrantes', () async {
      await insertTestGroup();

      final groups = await dbHelper.getGroupsForUser('ana');
      final members = await dbHelper.getGroupMembers('group1');

      expect(groups.length, 1);
      expect(groups.first.memberIds.length, 3);
      expect(members.length, 3);
    });

    test('Marca el grupo como pendiente al agregar un integrante', () async {
      await insertTestGroup();
      await dbHelper.insertUser(createUser('maria'));

      await dbHelper.markAsSynced('groups', 'group1');

      await dbHelper.addGroupMember('group1', 'maria');

      final pending = await dbHelper.getPendingSyncRecords();
      final groups = pending['groups']!;

      expect(groups.length, 1);
      expect(groups.first['member_ids'], contains('maria'));
    });

    test('Agrega automáticamente al creador como integrante', () async {
      await insertTestUsers();

      final group = createGroup(members: ['juan', 'luis'], creatorId: 'ana');

      await dbHelper.insertGroup(group);

      final groups = await dbHelper.getGroupsForUser('ana');

      expect(groups.length, 1);
      expect(groups.first.memberIds, containsAll(['ana', 'juan', 'luis']));
    });

    test('Consolida integrantes duplicados al crear un grupo', () async {
      await insertTestUsers();

      final group = createGroup(members: ['ana', 'juan', 'juan', 'luis']);

      await dbHelper.insertGroup(group);

      final groups = await dbHelper.getGroupsForUser('ana');

      expect(groups.first.memberIds.length, 3);
    });

    test('Rechaza identificadores vacíos al consultar grupos', () {
      expect(dbHelper.getGroupsForUser('  '), throwsArgumentError);
    });

    test('Rechaza identificadores vacíos al consultar integrantes', () {
      expect(dbHelper.getGroupMembers('  '), throwsArgumentError);
    });

    test('Rechaza agregar integrantes con identificadores vacíos', () {
      expect(dbHelper.addGroupMember('group1', '  '), throwsArgumentError);
    });
  });

  group('DatabaseHelper - Gastos', () {
    test('Guarda un gasto y consulta sus participantes', () async {
      await insertTestGroup();

      await dbHelper.insertExpense(createExpense());

      final expenses = await dbHelper.getExpensesByGroup('group1');

      expect(expenses.length, 1);
      expect(expenses.first.description, 'Compra de prueba');
      expect(expenses.first.participants.length, 3);
      expect(expenses.first.amount, 100);
    });

    test('Rechaza gastos cuyas participaciones no suman el total', () async {
      await insertTestGroup();

      final expense = createExpense(
        participants: const [
          ExpenseParticipantModel(userId: 'ana', shareAmount: 30),
          ExpenseParticipantModel(userId: 'juan', shareAmount: 30),
          ExpenseParticipantModel(userId: 'luis', shareAmount: 30),
        ],
      );

      expect(dbHelper.insertExpense(expense), throwsArgumentError);
    });

    test('Rechaza gastos de grupos inexistentes', () async {
      await insertTestGroup();

      final expense = createExpense(groupId: 'grupo_inexistente');

      expect(dbHelper.insertExpense(expense), throwsArgumentError);
    });

    test('Rechaza participantes que no pertenecen al grupo', () async {
      await insertTestGroup();
      await dbHelper.insertUser(createUser('maria'));

      final expense = createExpense(
        participants: const [
          ExpenseParticipantModel(userId: 'ana', shareAmount: 50),
          ExpenseParticipantModel(userId: 'maria', shareAmount: 50),
        ],
      );

      expect(dbHelper.insertExpense(expense), throwsArgumentError);
    });

    test('Rechaza participantes duplicados', () async {
      await insertTestGroup();

      final expense = createExpense(
        participants: const [
          ExpenseParticipantModel(userId: 'ana', shareAmount: 50),
          ExpenseParticipantModel(userId: 'ana', shareAmount: 50),
        ],
      );

      expect(dbHelper.insertExpense(expense), throwsArgumentError);
    });

    test('Rechaza participaciones negativas', () async {
      await insertTestGroup();

      final expense = createExpense(
        participants: const [
          ExpenseParticipantModel(userId: 'ana', shareAmount: 120),
          ExpenseParticipantModel(userId: 'juan', shareAmount: -20),
        ],
      );

      expect(dbHelper.insertExpense(expense), throwsArgumentError);
    });

    test('Rechaza monedas no compatibles en gastos', () async {
      await insertTestGroup();

      final expense = createExpense(currency: 'XYZ');

      expect(dbHelper.insertExpense(expense), throwsArgumentError);
    });

    test('Rechaza identificadores vacíos al consultar gastos', () {
      expect(dbHelper.getExpensesByGroup('  '), throwsArgumentError);
    });

    test('Normaliza la moneda de un gasto antes de guardarlo', () async {
      await insertTestGroup();

      await dbHelper.insertExpense(createExpense(currency: ' cop '));

      final expenses = await dbHelper.getExpensesByGroup('group1');

      expect(expenses.first.currency, 'COP');
    });
  });

  group('DatabaseHelper - Pagos', () {
    test('Inserta y consulta pagos', () async {
      await insertTestGroup();

      await dbHelper.insertPayment(createPayment());

      final payments = await dbHelper.getPaymentsByGroup('group1');

      expect(payments.length, 1);
      expect(payments.first.amount, 20);
      expect(payments.first.debtorId, 'juan');
      expect(payments.first.creditorId, 'ana');
    });

    test('Rechaza pagos de usuarios que no pertenecen al grupo', () async {
      await insertTestGroup();

      await dbHelper.insertUser(createUser('maria'));

      final payment = createPayment(id: 'payment2', debtorId: 'maria');

      expect(dbHelper.insertPayment(payment), throwsArgumentError);
    });

    test('Rechaza pagos entre el mismo usuario', () async {
      await insertTestGroup();

      final payment = createPayment(debtorId: 'ana', creditorId: 'ana');

      expect(dbHelper.insertPayment(payment), throwsArgumentError);
    });

    test('Rechaza pagos con importe cero', () async {
      await insertTestGroup();

      final payment = createPayment(amount: 0);

      expect(dbHelper.insertPayment(payment), throwsArgumentError);
    });

    test('Rechaza pagos con importe negativo', () async {
      await insertTestGroup();

      final payment = createPayment(amount: -10);

      expect(dbHelper.insertPayment(payment), throwsArgumentError);
    });

    test('Rechaza monedas no compatibles en pagos', () async {
      await insertTestGroup();

      final payment = createPayment(currency: 'XYZ');

      expect(dbHelper.insertPayment(payment), throwsArgumentError);
    });

    test('Normaliza la moneda de un pago antes de guardarlo', () async {
      await insertTestGroup();

      await dbHelper.insertPayment(createPayment(currency: ' cop '));

      final payments = await dbHelper.getPaymentsByGroup('group1');

      expect(payments.first.currency, 'COP');
    });

    test('Rechaza identificadores vacíos al consultar pagos', () {
      expect(dbHelper.getPaymentsByGroup('  '), throwsArgumentError);
    });
  });

  group('DatabaseHelper - Sincronización', () {
    test('Consulta registros pendientes de sincronización', () async {
      await insertTestGroup();

      await dbHelper.insertExpense(createExpense());
      await dbHelper.insertPayment(createPayment());

      final pending = await dbHelper.getPendingSyncRecords();

      expect(pending['users']!.length, 3);
      expect(pending['groups']!.length, 1);
      expect(pending['expenses']!.length, 1);
      expect(pending['payments']!.length, 1);
    });

    test('Incluye integrantes dentro de los grupos pendientes', () async {
      await insertTestGroup();

      final pending = await dbHelper.getPendingSyncRecords();
      final group = pending['groups']!.first;

      expect(group['member_ids'], containsAll(['ana', 'juan', 'luis']));
    });

    test('Incluye participantes dentro de los gastos pendientes', () async {
      await insertTestGroup();
      await dbHelper.insertExpense(createExpense());

      final pending = await dbHelper.getPendingSyncRecords();
      final expense = pending['expenses']!.first;

      final participants =
          expense['participants'] as List<Map<String, dynamic>>;

      expect(participants.length, 3);

      final ana = participants.firstWhere(
        (participant) => participant['user_id'] == 'ana',
      );

      expect(ana['share_amount'], 34);
    });

    test('Permite marcar un usuario como sincronizado', () async {
      await insertTestUsers();

      await dbHelper.markAsSynced('users', 'ana');

      final pending = await dbHelper.getPendingSyncRecords();

      expect(pending['users']!.length, 2);
      expect(pending['users']!.any((user) => user['id'] == 'ana'), isFalse);
    });

    test('Permite marcar un grupo como sincronizado', () async {
      await insertTestGroup();

      await dbHelper.markAsSynced('groups', 'group1');

      final pending = await dbHelper.getPendingSyncRecords();

      expect(pending['groups'], isEmpty);
    });

    test('Permite marcar un gasto como sincronizado', () async {
      await insertTestGroup();
      await dbHelper.insertExpense(createExpense());

      await dbHelper.markAsSynced('expenses', 'expense1');

      final pending = await dbHelper.getPendingSyncRecords();

      expect(pending['expenses'], isEmpty);
    });

    test('Permite marcar un pago como sincronizado', () async {
      await insertTestGroup();
      await dbHelper.insertPayment(createPayment());

      await dbHelper.markAsSynced('payments', 'payment1');

      final pending = await dbHelper.getPendingSyncRecords();

      expect(pending['payments'], isEmpty);
    });

    test('Rechaza tablas no permitidas al marcar sincronización', () {
      expect(
        dbHelper.markAsSynced('group_members', 'group1'),
        throwsArgumentError,
      );
    });

    test('Rechaza identificadores vacíos al marcar sincronización', () {
      expect(dbHelper.markAsSynced('users', '  '), throwsArgumentError);
    });

    test('Rechaza registros inexistentes al marcar sincronización', () {
      expect(dbHelper.markAsSynced('users', 'inexistente'), throwsStateError);
    });
  });
}
