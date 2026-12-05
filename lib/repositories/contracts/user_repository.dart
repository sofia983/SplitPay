import '../../models/user_model.dart';

abstract class UserRepository {
  Future<void> insertUser(UserModel user);

  Future<List<UserModel>> getUsers();

  Future<UserModel?> getUserById(String id);
}
