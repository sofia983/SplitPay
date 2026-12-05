import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gastofacil/data/local/database_helper.dart';
import 'package:gastofacil/models/group_model.dart';
import 'package:gastofacil/models/payment_model.dart';
import 'package:gastofacil/models/user_model.dart';
import 'package:gastofacil/repositories/implementations/local/local_payment_repository.dart';

void main() {
  late DatabaseHelper dbHelper;
  late LocalPaymentRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
    await dbHelper.close();

    final path = join(await getDatabasesPath(), 'splitpay.db');
    await databaseFactory.deleteDatabase(path);

    repository = LocalPaymentRepository(databaseHelper: dbHelper);
  });

  tearDown(() async {
    await dbHelper.close();
  });

  Future<void> insertTestGroup() async {
    for (final id in ['ana', 'juan']) {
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
        memberIds: const ['ana', 'juan'],
        createdAt: DateTime(2026, 12, 3),
      ),
    );
  }

  PaymentModel createPayment() {
    return PaymentModel(
      id: 'payment1',
      groupId: 'group1',
      debtorId: 'juan',
      creditorId: 'ana',
      amount: 20,
      currency: 'COP',
      paidAt: DateTime(2026, 12, 3),
      createdAt: DateTime(2026, 12, 3),
    );
  }

  group('LocalPaymentRepository', () {
    test('Inserta y consulta un pago de un grupo', () async {
      await insertTestGroup();

      await repository.insertPayment(createPayment());

      final payments = await repository.getPaymentsByGroup('group1');

      expect(payments.length, 1);
      expect(payments.first.id, 'payment1');
      expect(payments.first.debtorId, 'juan');
      expect(payments.first.creditorId, 'ana');
      expect(payments.first.amount, 20);
      expect(payments.first.currency, 'COP');
    });

    test('Devuelve una lista vacía cuando no hay pagos', () async {
      await insertTestGroup();

      final payments = await repository.getPaymentsByGroup('group1');

      expect(payments, isEmpty);
    });
  });
}
