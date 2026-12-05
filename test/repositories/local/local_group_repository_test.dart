import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:gastofacil/data/local/database_helper.dart';
import 'package:gastofacil/models/group_model.dart';
import 'package:gastofacil/models/user_model.dart';
import 'package:gastofacil/repositories/implementations/local/local_group_repository.dart';

void main() {
  late DatabaseHelper dbHelper;
  late LocalGroupRepository repository;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
    await dbHelper.close();

    final path = join(await getDatabasesPath(), 'splitpay.db');
    await databaseFactory.deleteDatabase(path);

    repository = LocalGroupRepository(databaseHelper: dbHelper);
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

  GroupModel createGroup() {
    return GroupModel(
      id: 'group1',
      name: 'Grupo de prueba',
      creatorId: 'ana',
      memberIds: const ['ana', 'juan'],
      createdAt: DateTime(2026, 12, 3),
    );
  }

  Future<void> insertUsers() async {
    await dbHelper.insertUser(createUser('ana'));
    await dbHelper.insertUser(createUser('juan'));
    await dbHelper.insertUser(createUser('maria'));
  }

  group('LocalGroupRepository', () {
    test('Inserta y consulta un grupo de un usuario', () async {
      await insertUsers();
      await repository.insertGroup(createGroup());

      final groups = await repository.getGroupsForUser('ana');

      expect(groups.length, 1);
      expect(groups.first.id, 'group1');
      expect(groups.first.name, 'Grupo de prueba');
      expect(groups.first.memberIds, containsAll(['ana', 'juan']));
    });

    test('Consulta los integrantes de un grupo', () async {
      await insertUsers();
      await repository.insertGroup(createGroup());

      final members = await repository.getGroupMembers('group1');

      expect(members.length, 2);
      expect(members.map((user) => user.id), containsAll(['ana', 'juan']));
    });

    test('Agrega un integrante a un grupo existente', () async {
      await insertUsers();
      await repository.insertGroup(createGroup());

      await repository.addGroupMember('group1', 'maria');

      final members = await repository.getGroupMembers('group1');

      expect(members.length, 3);
      expect(members.map((user) => user.id), contains('maria'));
    });
  });
}
