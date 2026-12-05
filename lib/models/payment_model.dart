class PaymentModel {
  final String id;
  final String groupId;
  final String debtorId;
  final String creditorId;
  final int amount;
  final String currency;
  final DateTime paidAt;
  final DateTime createdAt;

  const PaymentModel({
    required this.id,
    required this.groupId,
    required this.debtorId,
    required this.creditorId,
    required this.amount,
    required this.currency,
    required this.paidAt,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'group_id': groupId,
      'debtor_id': debtorId,
      'creditor_id': creditorId,
      'amount': amount,
      'currency': currency,
      'paid_at': paidAt.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'] as String,
      groupId: map['group_id'] as String,
      debtorId: map['debtor_id'] as String,
      creditorId: map['creditor_id'] as String,
      amount: map['amount'] as int,
      currency: map['currency'] as String,
      paidAt: DateTime.parse(map['paid_at'] as String),
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
