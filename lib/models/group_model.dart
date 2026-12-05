import 'dart:collection';

class GroupModel {
  final String id;
  final String name;
  final String creatorId;
  final List<String> memberIds;
  final DateTime createdAt;

  GroupModel({
    required this.id,
    required this.name,
    required this.creatorId,
    required List<String> memberIds,
    required this.createdAt,
  }) : memberIds = UnmodifiableListView(List<String>.of(memberIds));

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'creator_id': creatorId,
      'member_ids': memberIds,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory GroupModel.fromMap(Map<String, dynamic> map) {
    return GroupModel(
      id: map['id'] as String,
      name: map['name'] as String,
      creatorId: map['creator_id'] as String,
      memberIds: List<String>.from(map['member_ids'] as List),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
