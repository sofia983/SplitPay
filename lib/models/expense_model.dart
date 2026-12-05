import 'dart:collection';

import 'expense_participant_model.dart';

class ExpenseModel {
  final String id;
  final String groupId;
  final String description;
  final int amount;
  final String currency;
  final DateTime date;
  final String payerId;
  final List<ExpenseParticipantModel> participants;
  final DateTime createdAt;

  ExpenseModel({
    required this.id,
    required this.groupId,
    required this.description,
    required this.amount,
    required this.currency,
    required this.date,
    required this.payerId,
    required List<ExpenseParticipantModel> participants,
    required this.createdAt,
  }) : participants = UnmodifiableListView(
         List<ExpenseParticipantModel>.of(participants),
       );

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'group_id': groupId,
      'description': description,
      'amount': amount,
      'currency': currency,
      'date': date.toIso8601String(),
      'payer_id': payerId,
      'participants': participants.map((p) => p.toMap()).toList(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(
      id: map['id'] as String,
      groupId: map['group_id'] as String,
      description: map['description'] as String,
      amount: map['amount'] as int,
      currency: map['currency'] as String,
      date: DateTime.parse(map['date'] as String),
      payerId: map['payer_id'] as String,
      participants: (map['participants'] as List)
          .map(
            (p) => ExpenseParticipantModel.fromMap(
              Map<String, dynamic>.from(p as Map),
            ),
          )
          .toList(),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
