import '../models/balance_model.dart';
import '../models/expense_model.dart';
import '../models/payment_model.dart';
import '../utils/currency_utils.dart';

class FinancialService {
  const FinancialService();

  /// Divide un importe en partes iguales.
  ///
  /// Las unidades sobrantes se distribuyen de una en una,
  /// respetando el orden original de los participantes.
  List<int> splitEqually(int amount, List<String> participantIds) {
    if (amount <= 0) {
      throw ArgumentError('El importe debe ser mayor que cero.');
    }

    if (participantIds.isEmpty) {
      throw ArgumentError('Debe existir al menos un participante.');
    }

    final normalizedIds = participantIds.map((id) => id.trim()).toList();

    if (normalizedIds.any((id) => id.isEmpty)) {
      throw ArgumentError('Los identificadores no pueden estar vacíos.');
    }

    if (normalizedIds.toSet().length != normalizedIds.length) {
      throw ArgumentError('No puede haber participantes duplicados.');
    }

    final baseAmount = amount ~/ normalizedIds.length;
    final remainder = amount % normalizedIds.length;

    return List<int>.generate(
      normalizedIds.length,
      (index) => baseAmount + (index < remainder ? 1 : 0),
    );
  }

  /// Calcula los balances de los integrantes a partir de gastos y pagos.
  ///
  /// Los balances positivos representan dinero por recibir.
  /// Los balances negativos representan dinero por pagar.
  /// Cada moneda se calcula independientemente.
  List<BalanceModel> calculateBalances({
    required List<ExpenseModel> expenses,
    required List<PaymentModel> payments,
  }) {
    final balances = <String, Map<String, int>>{};

    void addBalance(String userId, String currency, int amount) {
      final normalizedUserId = userId.trim();
      final normalizedCurrency = CurrencyUtils.normalize(currency);

      if (normalizedUserId.isEmpty) {
        throw ArgumentError('El identificador del usuario está vacío.');
      }

      balances.putIfAbsent(normalizedCurrency, () => {});
      balances[normalizedCurrency]![normalizedUserId] =
          (balances[normalizedCurrency]![normalizedUserId] ?? 0) + amount;
    }

    for (final expense in expenses) {
      if (expense.amount <= 0 || expense.participants.isEmpty) {
        throw ArgumentError('El gasto contiene datos inválidos.');
      }

      final payerId = expense.payerId.trim();

      if (payerId.isEmpty) {
        throw ArgumentError('El pagador del gasto no es válido.');
      }

      final currency = CurrencyUtils.normalize(expense.currency);

      final participantIds = expense.participants
          .map((participant) => participant.userId.trim())
          .toList();

      if (participantIds.any((id) => id.isEmpty)) {
        throw ArgumentError(
          'El gasto contiene identificadores de participantes vacíos.',
        );
      }

      if (participantIds.toSet().length != participantIds.length) {
        throw ArgumentError('El gasto contiene participantes duplicados.');
      }

      if (expense.participants.any(
        (participant) => participant.shareAmount < 0,
      )) {
        throw ArgumentError('Las participaciones no pueden ser negativas.');
      }

      final totalShares = expense.participants.fold<int>(
        0,
        (total, participant) => total + participant.shareAmount,
      );

      if (totalShares != expense.amount) {
        throw ArgumentError(
          'Las participaciones no coinciden con el importe del gasto.',
        );
      }

      addBalance(payerId, currency, expense.amount);

      for (final participant in expense.participants) {
        addBalance(participant.userId, currency, -participant.shareAmount);
      }
    }

    for (final payment in payments) {
      if (payment.amount <= 0) {
        throw ArgumentError('El pago debe ser mayor que cero.');
      }

      final debtorId = payment.debtorId.trim();
      final creditorId = payment.creditorId.trim();

      if (debtorId.isEmpty || creditorId.isEmpty) {
        throw ArgumentError(
          'Los identificadores de los usuarios del pago no pueden estar vacíos.',
        );
      }

      if (debtorId == creditorId) {
        throw ArgumentError('Los usuarios del pago deben ser diferentes.');
      }

      final currency = CurrencyUtils.normalize(payment.currency);

      addBalance(debtorId, currency, payment.amount);
      addBalance(creditorId, currency, -payment.amount);
    }

    final result = <BalanceModel>[];

    for (final currency in balances.keys) {
      final users = balances[currency]!.keys.toList()..sort();

      for (final userId in users) {
        result.add(
          BalanceModel(
            userId: userId,
            currency: currency,
            balance: balances[currency]![userId]!,
          ),
        );
      }
    }

    result.sort((a, b) {
      final currencyComparison = a.currency.compareTo(b.currency);
      if (currencyComparison != 0) return currencyComparison;
      return a.userId.compareTo(b.userId);
    });

    return result;
  }

  /// Propone cómo saldar los balances netos de cada moneda.
  ///
  /// No registra pagos: solamente genera sugerencias.
  List<DebtSuggestionModel> suggestSettlements(List<BalanceModel> balances) {
    final normalizedBalances = <BalanceModel>[];
    final seenEntries = <String>{};
    final currencyTotals = <String, int>{};

    for (final item in balances) {
      final userId = item.userId.trim();
      final currency = CurrencyUtils.normalize(item.currency);

      if (userId.isEmpty) {
        throw ArgumentError('El identificador del usuario está vacío.');
      }

      final entryKey = '$currency|$userId';

      if (!seenEntries.add(entryKey)) {
        throw ArgumentError(
          'Existen balances duplicados para el mismo usuario y moneda.',
        );
      }

      currencyTotals[currency] = (currencyTotals[currency] ?? 0) + item.balance;

      normalizedBalances.add(
        BalanceModel(userId: userId, currency: currency, balance: item.balance),
      );
    }

    for (final entry in currencyTotals.entries) {
      if (entry.value != 0) {
        throw ArgumentError('Los balances de ${entry.key} deben sumar cero.');
      }
    }

    final suggestions = <DebtSuggestionModel>[];
    final currencies = currencyTotals.keys.toList()..sort();

    for (final currency in currencies) {
      final creditors = normalizedBalances
          .where((item) => item.currency == currency && item.balance > 0)
          .map(
            (item) => _BalanceEntry(userId: item.userId, amount: item.balance),
          )
          .toList();

      final debtors = normalizedBalances
          .where((item) => item.currency == currency && item.balance < 0)
          .map(
            (item) => _BalanceEntry(userId: item.userId, amount: -item.balance),
          )
          .toList();

      creditors.sort((a, b) => a.userId.compareTo(b.userId));
      debtors.sort((a, b) => a.userId.compareTo(b.userId));

      var creditorIndex = 0;
      var debtorIndex = 0;

      while (creditorIndex < creditors.length && debtorIndex < debtors.length) {
        final creditor = creditors[creditorIndex];
        final debtor = debtors[debtorIndex];

        final amount = creditor.amount < debtor.amount
            ? creditor.amount
            : debtor.amount;

        if (amount > 0) {
          suggestions.add(
            DebtSuggestionModel(
              debtorId: debtor.userId,
              creditorId: creditor.userId,
              currency: currency,
              amount: amount,
            ),
          );
        }

        creditor.amount -= amount;
        debtor.amount -= amount;

        if (creditor.amount == 0) creditorIndex++;
        if (debtor.amount == 0) debtorIndex++;
      }
    }

    return suggestions;
  }
}

class _BalanceEntry {
  final String userId;
  int amount;

  _BalanceEntry({required this.userId, required this.amount});
}
