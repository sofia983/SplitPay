import 'package:flutter_test/flutter_test.dart';
import 'package:gastofacil/models/balance_model.dart';
import 'package:gastofacil/models/expense_model.dart';
import 'package:gastofacil/models/expense_participant_model.dart';
import 'package:gastofacil/models/payment_model.dart';
import 'package:gastofacil/services/financial_service.dart';

void main() {
  const service = FinancialService();

  final date = DateTime(2026, 12, 3);

  ExpenseModel createExpense({
    required String id,
    required int amount,
    required String payerId,
    required List<ExpenseParticipantModel> participants,
    String currency = 'COP',
  }) {
    return ExpenseModel(
      id: id,
      groupId: 'group1',
      description: 'Gasto de prueba',
      amount: amount,
      currency: currency,
      date: date,
      payerId: payerId,
      participants: participants,
      createdAt: date,
    );
  }

  PaymentModel createPayment({
    required String id,
    required String debtorId,
    required String creditorId,
    required int amount,
    String currency = 'COP',
  }) {
    return PaymentModel(
      id: id,
      groupId: 'group1',
      debtorId: debtorId,
      creditorId: creditorId,
      amount: amount,
      currency: currency,
      paidAt: date,
      createdAt: date,
    );
  }

  group('FinancialService', () {
    group('splitEqually', () {
      test('Divide un importe equitativamente', () {
        final result = service.splitEqually(100, ['ana', 'juan', 'luis']);

        expect(result, [34, 33, 33]);
        expect(result.reduce((a, b) => a + b), 100);
      });

      test('Rechaza un importe igual o menor que cero', () {
        expect(() => service.splitEqually(0, ['ana']), throwsArgumentError);
        expect(() => service.splitEqually(-100, ['ana']), throwsArgumentError);
      });

      test('Rechaza una lista vacía de participantes', () {
        expect(() => service.splitEqually(100, []), throwsArgumentError);
      });

      test('Rechaza participantes duplicados', () {
        expect(
          () => service.splitEqually(100, ['ana', 'ana']),
          throwsArgumentError,
        );
      });

      test('Rechaza identificadores vacíos', () {
        expect(
          () => service.splitEqually(100, ['ana', '  ']),
          throwsArgumentError,
        );
      });

      test('Detecta duplicados después de quitar espacios', () {
        expect(
          () => service.splitEqually(100, ['ana', ' ana ']),
          throwsArgumentError,
        );
      });
    });

    group('calculateBalances', () {
      test('Calcula correctamente los balances de un gasto', () {
        final expense = createExpense(
          id: 'expense1',
          amount: 120000,
          payerId: 'ana',
          participants: [
            const ExpenseParticipantModel(userId: 'ana', shareAmount: 40000),
            const ExpenseParticipantModel(userId: 'juan', shareAmount: 40000),
            const ExpenseParticipantModel(userId: 'luis', shareAmount: 40000),
          ],
        );

        final balances = service.calculateBalances(
          expenses: [expense],
          payments: [],
        );

        final balancesByUser = {
          for (final item in balances) item.userId: item.balance,
        };

        expect(balancesByUser['ana'], 80000);
        expect(balancesByUser['juan'], -40000);
        expect(balancesByUser['luis'], -40000);
      });

      test('Un pago reduce el saldo pendiente', () {
        final expense = createExpense(
          id: 'expense1',
          amount: 120000,
          payerId: 'ana',
          participants: [
            const ExpenseParticipantModel(userId: 'ana', shareAmount: 40000),
            const ExpenseParticipantModel(userId: 'juan', shareAmount: 40000),
            const ExpenseParticipantModel(userId: 'luis', shareAmount: 40000),
          ],
        );

        final payment = createPayment(
          id: 'payment1',
          debtorId: 'juan',
          creditorId: 'ana',
          amount: 20000,
        );

        final balances = service.calculateBalances(
          expenses: [expense],
          payments: [payment],
        );

        final balancesByUser = {
          for (final item in balances) item.userId: item.balance,
        };

        expect(balancesByUser['juan'], -20000);
        expect(balancesByUser['ana'], 60000);
        expect(balancesByUser['luis'], -40000);
      });

      test('No mezcla balances de monedas diferentes', () {
        final copExpense = createExpense(
          id: 'expense1',
          amount: 100000,
          payerId: 'ana',
          participants: [
            const ExpenseParticipantModel(userId: 'juan', shareAmount: 100000),
          ],
          currency: 'COP',
        );

        final usdExpense = createExpense(
          id: 'expense2',
          amount: 5000,
          payerId: 'juan',
          participants: [
            const ExpenseParticipantModel(userId: 'ana', shareAmount: 5000),
          ],
          currency: 'USD',
        );

        final balances = service.calculateBalances(
          expenses: [copExpense, usdExpense],
          payments: [],
        );

        expect(balances.where((item) => item.currency == 'COP').length, 2);
        expect(balances.where((item) => item.currency == 'USD').length, 2);

        final balancesByUserAndCurrency = {
          for (final item in balances)
            '${item.userId}_${item.currency}': item.balance,
        };

        expect(balancesByUserAndCurrency['ana_COP'], 100000);
        expect(balancesByUserAndCurrency['juan_COP'], -100000);
        expect(balancesByUserAndCurrency['juan_USD'], 5000);
        expect(balancesByUserAndCurrency['ana_USD'], -5000);
      });

      test('Normaliza la moneda del gasto', () {
        final expense = createExpense(
          id: 'expense1',
          amount: 100,
          payerId: 'ana',
          currency: ' cop ',
          participants: [
            const ExpenseParticipantModel(userId: 'juan', shareAmount: 100),
          ],
        );

        final balances = service.calculateBalances(
          expenses: [expense],
          payments: [],
        );

        expect(balances.every((item) => item.currency == 'COP'), isTrue);
      });

      test('Rechaza monedas no compatibles en los gastos', () {
        final expense = createExpense(
          id: 'expense1',
          amount: 100,
          payerId: 'ana',
          currency: 'XYZ',
          participants: [
            const ExpenseParticipantModel(userId: 'juan', shareAmount: 100),
          ],
        );

        expect(
          () => service.calculateBalances(expenses: [expense], payments: []),
          throwsArgumentError,
        );
      });

      test('Rechaza participantes con identificadores vacíos', () {
        final expense = createExpense(
          id: 'expense1',
          amount: 100,
          payerId: 'ana',
          participants: [
            const ExpenseParticipantModel(userId: '  ', shareAmount: 100),
          ],
        );

        expect(
          () => service.calculateBalances(expenses: [expense], payments: []),
          throwsArgumentError,
        );
      });

      test('Rechaza participantes duplicados después de normalizarlos', () {
        final expense = createExpense(
          id: 'expense1',
          amount: 100,
          payerId: 'ana',
          participants: [
            const ExpenseParticipantModel(userId: 'juan', shareAmount: 50),
            const ExpenseParticipantModel(userId: ' juan ', shareAmount: 50),
          ],
        );

        expect(
          () => service.calculateBalances(expenses: [expense], payments: []),
          throwsArgumentError,
        );
      });

      test('Rechaza identificadores vacíos en los pagos', () {
        final payment = createPayment(
          id: 'payment1',
          debtorId: ' ',
          creditorId: 'ana',
          amount: 100,
        );

        expect(
          () => service.calculateBalances(expenses: [], payments: [payment]),
          throwsArgumentError,
        );
      });

      test('Normaliza la moneda de los pagos', () {
        final payment = createPayment(
          id: 'payment1',
          debtorId: 'juan',
          creditorId: 'ana',
          amount: 100,
          currency: ' cop ',
        );

        final balances = service.calculateBalances(
          expenses: [],
          payments: [payment],
        );

        expect(balances.every((item) => item.currency == 'COP'), isTrue);
      });

      test('Rechaza monedas no compatibles en los pagos', () {
        final payment = createPayment(
          id: 'payment1',
          debtorId: 'juan',
          creditorId: 'ana',
          amount: 100,
          currency: 'XYZ',
        );

        expect(
          () => service.calculateBalances(expenses: [], payments: [payment]),
          throwsArgumentError,
        );
      });
    });

    group('suggestSettlements', () {
      test('Genera sugerencias para saldar los balances', () {
        final expense = createExpense(
          id: 'expense1',
          amount: 120000,
          payerId: 'ana',
          participants: [
            const ExpenseParticipantModel(userId: 'ana', shareAmount: 40000),
            const ExpenseParticipantModel(userId: 'juan', shareAmount: 40000),
            const ExpenseParticipantModel(userId: 'luis', shareAmount: 40000),
          ],
        );

        final balances = service.calculateBalances(
          expenses: [expense],
          payments: [],
        );

        final suggestions = service.suggestSettlements(balances);

        expect(suggestions.length, 2);

        expect(
          suggestions.fold<int>(0, (total, item) => total + item.amount),
          80000,
        );

        expect(suggestions.every((item) => item.creditorId == 'ana'), isTrue);
        expect(suggestions.every((item) => item.currency == 'COP'), isTrue);
      });

      test('Rechaza balances duplicados del mismo usuario y moneda', () {
        final balances = [
          BalanceModel(userId: 'ana', currency: 'COP', balance: 100),
          BalanceModel(userId: 'ana', currency: ' cop ', balance: -100),
        ];

        expect(() => service.suggestSettlements(balances), throwsArgumentError);
      });

      test('Rechaza balances cuya suma no sea cero', () {
        final balances = [
          BalanceModel(userId: 'ana', currency: 'COP', balance: 100),
          BalanceModel(userId: 'juan', currency: 'COP', balance: -50),
        ];

        expect(() => service.suggestSettlements(balances), throwsArgumentError);
      });

      test('Normaliza la moneda en las sugerencias', () {
        final balances = [
          BalanceModel(userId: 'ana', currency: ' cop ', balance: 100),
          BalanceModel(userId: 'juan', currency: 'COP', balance: -100),
        ];

        final suggestions = service.suggestSettlements(balances);

        expect(suggestions, hasLength(1));
        expect(suggestions.first.currency, 'COP');
        expect(suggestions.first.amount, 100);
        expect(suggestions.first.debtorId, 'juan');
        expect(suggestions.first.creditorId, 'ana');
      });

      test('Rechaza monedas no compatibles en los balances', () {
        final balances = [
          BalanceModel(userId: 'ana', currency: 'XYZ', balance: 100),
          BalanceModel(userId: 'juan', currency: 'XYZ', balance: -100),
        ];

        expect(() => service.suggestSettlements(balances), throwsArgumentError);
      });

      test('Rechaza identificadores vacíos en los balances', () {
        final balances = [
          BalanceModel(userId: ' ', currency: 'COP', balance: 100),
          BalanceModel(userId: 'juan', currency: 'COP', balance: -100),
        ];

        expect(() => service.suggestSettlements(balances), throwsArgumentError);
      });
    });
  });
}
