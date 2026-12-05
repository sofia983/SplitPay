class ExpenseParticipantModel {
  final String userId;
  final int shareAmount;

  const ExpenseParticipantModel({
    required this.userId,
    required this.shareAmount,
  });

  Map<String, dynamic> toMap() {
    return {'user_id': userId, 'share_amount': shareAmount};
  }

  factory ExpenseParticipantModel.fromMap(Map<String, dynamic> map) {
    return ExpenseParticipantModel(
      userId: map['user_id'] as String,
      shareAmount: map['share_amount'] as int,
    );
  }
}
