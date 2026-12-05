import '../../../data/local/database_helper.dart';
import '../../../models/group_model.dart';
import '../../../models/user_model.dart';
import '../../contracts/group_repository.dart';

class LocalGroupRepository implements GroupRepository {
  final DatabaseHelper databaseHelper;

  LocalGroupRepository({DatabaseHelper? databaseHelper})
    : databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  @override
  Future<void> insertGroup(GroupModel group) {
    return databaseHelper.insertGroup(group);
  }

  @override
  Future<void> addGroupMember(String groupId, String userId) {
    return databaseHelper.addGroupMember(groupId, userId);
  }

  @override
  Future<List<GroupModel>> getGroupsForUser(String userId) {
    return databaseHelper.getGroupsForUser(userId);
  }

  @override
  Future<List<UserModel>> getGroupMembers(String groupId) {
    return databaseHelper.getGroupMembers(groupId);
  }
}
