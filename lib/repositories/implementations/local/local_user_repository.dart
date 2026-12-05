import '../../../data/local/database_helper.dart';
import '../../../models/user_model.dart';
import '../../contracts/user_repository.dart';

class LocalUserRepository implements UserRepository {
  final DatabaseHelper databaseHelper;

  LocalUserRepository({DatabaseHelper? databaseHelper})
    : databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  @override
  Future<void> insertUser(UserModel user) {
    return databaseHelper.insertUser(user);
  }

  @override
  Future<List<UserModel>> getUsers() {
    return databaseHelper.getUsers();
  }

  @override
  Future<UserModel?> getUserById(String id) {
    return databaseHelper.getUserById(id);
  }
}
