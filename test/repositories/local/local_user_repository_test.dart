import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gastofacil/data/local/database_helper.dart';
import 'package:gastofacil/models/user_model.dart';
import 'package:gastofacil/repositories/implementations/local/local_user_repository.dart';

void main() {
  late DatabaseHelper dbHelper;
  late LocalUserRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
    await dbHelper.close();

    final path = join(await getDatabasesPath(), 'splitpay.db');
    await databaseFactory.deleteDatabase(path);

    repository = LocalUserRepository(databaseHelper: dbHelper);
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

  group('LocalUserRepository', () {
    test('Inserta y consulta un usuario por su identificador', () async {
      await repository.insertUser(createUser('ana'));

      final user = await repository.getUserById('ana');

      expect(user, isNotNull);
      expect(user!.id, 'ana');
      expect(user.name, 'Usuario ana');
      expect(user.email, 'ana@test.com');
    });

    test('Consulta todos los usuarios registrados', () async {
      await repository.insertUser(createUser('ana'));
      await repository.insertUser(createUser('juan'));

      final users = await repository.getUsers();

      expect(users.length, 2);
      expect(users.map((user) => user.id), containsAll(['ana', 'juan']));
    });

    test('Devuelve null cuando el usuario no existe', () async {
      final user = await repository.getUserById('inexistente');

      expect(user, isNull);
    });
  });
}
