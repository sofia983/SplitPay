class BalanceModel {
  final String userId;
  final String currency;
  final int balance;

  const BalanceModel({
    required this.userId,
    required this.currency,
    required this.balance,
  });

  bool get hasMoneyToReceive => balance > 0;

  bool get hasMoneyToPay => balance < 0;
}

class DebtSuggestionModel {
  final String debtorId;
  final String creditorId;
  final String currency;
  final int amount;

  const DebtSuggestionModel({
    required this.debtorId,
    required this.creditorId,
    required this.currency,
    required this.amount,
  });
}
