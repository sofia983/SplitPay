import 'package:flutter_test/flutter_test.dart';

import 'package:gastofacil/models/balance_model.dart';
import 'package:gastofacil/models/expense_model.dart';
import 'package:gastofacil/models/expense_participant_model.dart';
import 'package:gastofacil/models/group_model.dart';
import 'package:gastofacil/models/payment_model.dart';
import 'package:gastofacil/models/user_model.dart';

void main() {
  final createdAt = DateTime(2026, 12, 3, 10, 30);
  final expenseDate = DateTime(2026, 12, 2, 15, 45);
  final paidAt = DateTime(2026, 12, 3, 12, 0);

  group('UserModel', () {
    test('Convierte un usuario a Map correctamente', () {
      final user = UserModel(
        id: 'user1',
        name: 'Ana',
        email: 'ana@test.com',
        createdAt: createdAt,
      );

      final map = user.toMap();

      expect(map['id'], 'user1');
      expect(map['name'], 'Ana');
      expect(map['email'], 'ana@test.com');
      expect(map['created_at'], createdAt.toIso8601String());
    });

    test('Reconstruye un usuario desde un Map', () {
      final user = UserModel(
        id: 'user1',
        name: 'Ana',
        email: 'ana@test.com',
        createdAt: createdAt,
      );

      final restored = UserModel.fromMap(user.toMap());

      expect(restored.id, user.id);
      expect(restored.name, user.name);
      expect(restored.email, user.email);
      expect(restored.createdAt, user.createdAt);
    });
  });

  group('GroupModel', () {
    test('Convierte un grupo a Map correctamente', () {
      final group = GroupModel(
        id: 'group1',
        name: 'Viaje',
        creatorId: 'user1',
        memberIds: const ['user1', 'user2', 'user3'],
        createdAt: createdAt,
      );

      final map = group.toMap();

      expect(map['id'], 'group1');
      expect(map['name'], 'Viaje');
      expect(map['creator_id'], 'user1');
      expect(map['member_ids'], ['user1', 'user2', 'user3']);
      expect(map['created_at'], createdAt.toIso8601String());
    });

    test('Reconstruye un grupo desde un Map', () {
      final group = GroupModel(
        id: 'group1',
        name: 'Viaje',
        creatorId: 'user1',
        memberIds: const ['user1', 'user2', 'user3'],
        createdAt: createdAt,
      );

      final restored = GroupModel.fromMap(group.toMap());

      expect(restored.id, group.id);
      expect(restored.name, group.name);
      expect(restored.creatorId, group.creatorId);
      expect(restored.memberIds, group.memberIds);
      expect(restored.createdAt, group.createdAt);
    });

    test('No permite modificar la lista de integrantes', () {
      final group = GroupModel(
        id: 'group1',
        name: 'Viaje',
        creatorId: 'user1',
        memberIds: ['user1', 'user2'],
        createdAt: createdAt,
      );

      expect(() => group.memberIds.add('user3'), throwsUnsupportedError);
    });
  });

  group('ExpenseParticipantModel', () {
    test('Convierte un participante a Map correctamente', () {
      const participant = ExpenseParticipantModel(
        userId: 'user1',
        shareAmount: 5000,
      );

      final map = participant.toMap();

      expect(map['user_id'], 'user1');
      expect(map['share_amount'], 5000);
    });

    test('Reconstruye un participante desde un Map', () {
      const participant = ExpenseParticipantModel(
        userId: 'user1',
        shareAmount: 5000,
      );

      final restored = ExpenseParticipantModel.fromMap(participant.toMap());

      expect(restored.userId, participant.userId);
      expect(restored.shareAmount, participant.shareAmount);
    });
  });

  group('ExpenseModel', () {
    test('Convierte un gasto con participantes a Map correctamente', () {
      final expense = ExpenseModel(
        id: 'expense1',
        groupId: 'group1',
        description: 'Cena',
        amount: 90000,
        currency: 'COP',
        date: expenseDate,
        payerId: 'user1',
        participants: const [
          ExpenseParticipantModel(userId: 'user1', shareAmount: 30000),
          ExpenseParticipantModel(userId: 'user2', shareAmount: 30000),
          ExpenseParticipantModel(userId: 'user3', shareAmount: 30000),
        ],
        createdAt: createdAt,
      );

      final map = expense.toMap();
      final participants = map['participants'] as List;

      expect(map['id'], 'expense1');
      expect(map['group_id'], 'group1');
      expect(map['description'], 'Cena');
      expect(map['amount'], 90000);
      expect(map['currency'], 'COP');
      expect(map['date'], expenseDate.toIso8601String());
      expect(map['payer_id'], 'user1');
      expect(map['created_at'], createdAt.toIso8601String());
      expect(participants.length, 3);
      expect(participants.first['user_id'], 'user1');
      expect(participants.first['share_amount'], 30000);
    });

    test('Reconstruye un gasto y sus participantes desde un Map', () {
      final expense = ExpenseModel(
        id: 'expense1',
        groupId: 'group1',
        description: 'Cena',
        amount: 90000,
        currency: 'COP',
        date: expenseDate,
        payerId: 'user1',
        participants: const [
          ExpenseParticipantModel(userId: 'user1', shareAmount: 30000),
          ExpenseParticipantModel(userId: 'user2', shareAmount: 30000),
          ExpenseParticipantModel(userId: 'user3', shareAmount: 30000),
        ],
        createdAt: createdAt,
      );

      final restored = ExpenseModel.fromMap(expense.toMap());

      expect(restored.id, expense.id);
      expect(restored.groupId, expense.groupId);
      expect(restored.description, expense.description);
      expect(restored.amount, expense.amount);
      expect(restored.currency, expense.currency);
      expect(restored.date, expense.date);
      expect(restored.payerId, expense.payerId);
      expect(restored.createdAt, expense.createdAt);

      expect(restored.participants.length, 3);

      for (var i = 0; i < expense.participants.length; i++) {
        expect(restored.participants[i].userId, expense.participants[i].userId);
        expect(
          restored.participants[i].shareAmount,
          expense.participants[i].shareAmount,
        );
      }
    });

    test('No permite modificar la lista de participantes', () {
      final expense = ExpenseModel(
        id: 'expense1',
        groupId: 'group1',
        description: 'Cena',
        amount: 10000,
        currency: 'COP',
        date: expenseDate,
        payerId: 'user1',
        participants: const [
          ExpenseParticipantModel(userId: 'user1', shareAmount: 5000),
          ExpenseParticipantModel(userId: 'user2', shareAmount: 5000),
        ],
        createdAt: createdAt,
      );

      expect(() => expense.participants.clear(), throwsUnsupportedError);
    });
  });

  group('PaymentModel', () {
    test('Convierte un pago a Map correctamente', () {
      final payment = PaymentModel(
        id: 'payment1',
        groupId: 'group1',
        debtorId: 'user2',
        creditorId: 'user1',
        amount: 25000,
        currency: 'COP',
        paidAt: paidAt,
        createdAt: createdAt,
      );

      final map = payment.toMap();

      expect(map['id'], 'payment1');
      expect(map['group_id'], 'group1');
      expect(map['debtor_id'], 'user2');
      expect(map['creditor_id'], 'user1');
      expect(map['amount'], 25000);
      expect(map['currency'], 'COP');
      expect(map['paid_at'], paidAt.toIso8601String());
      expect(map['created_at'], createdAt.toIso8601String());
    });

    test('Reconstruye un pago desde un Map', () {
      final payment = PaymentModel(
        id: 'payment1',
        groupId: 'group1',
        debtorId: 'user2',
        creditorId: 'user1',
        amount: 25000,
        currency: 'COP',
        paidAt: paidAt,
        createdAt: createdAt,
      );

      final restored = PaymentModel.fromMap(payment.toMap());

      expect(restored.id, payment.id);
      expect(restored.groupId, payment.groupId);
      expect(restored.debtorId, payment.debtorId);
      expect(restored.creditorId, payment.creditorId);
      expect(restored.amount, payment.amount);
      expect(restored.currency, payment.currency);
      expect(restored.paidAt, payment.paidAt);
      expect(restored.createdAt, payment.createdAt);
    });
  });

  group('BalanceModel', () {
    test('Identifica correctamente los saldos positivos', () {
      const balance = BalanceModel(
        userId: 'user1',
        currency: 'COP',
        balance: 50000,
      );

      expect(balance.hasMoneyToReceive, isTrue);
      expect(balance.hasMoneyToPay, isFalse);
    });

    test('Identifica correctamente los saldos negativos', () {
      const balance = BalanceModel(
        userId: 'user2',
        currency: 'COP',
        balance: -30000,
      );

      expect(balance.hasMoneyToReceive, isFalse);
      expect(balance.hasMoneyToPay, isTrue);
    });

    test('Un saldo cero no representa dinero por recibir ni por pagar', () {
      const balance = BalanceModel(
        userId: 'user3',
        currency: 'COP',
        balance: 0,
      );

      expect(balance.hasMoneyToReceive, isFalse);
      expect(balance.hasMoneyToPay, isFalse);
    });
  });

  group('DebtSuggestionModel', () {
    test('Conserva correctamente los datos de una sugerencia de pago', () {
      const suggestion = DebtSuggestionModel(
        debtorId: 'user2',
        creditorId: 'user1',
        currency: 'COP',
        amount: 25000,
      );

      expect(suggestion.debtorId, 'user2');
      expect(suggestion.creditorId, 'user1');
      expect(suggestion.currency, 'COP');
      expect(suggestion.amount, 25000);
    });
  });
}
