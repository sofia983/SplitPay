import '../../models/group_model.dart';
import '../../models/user_model.dart';

abstract class GroupRepository {
  Future<void> insertGroup(GroupModel group);

  Future<void> addGroupMember(String groupId, String userId);

  Future<List<GroupModel>> getGroupsForUser(String userId);

  Future<List<UserModel>> getGroupMembers(String groupId);
}
