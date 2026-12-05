import '../../models/expense_model.dart';

abstract class ExpenseRepository {
  Future<void> insertExpense(ExpenseModel expense);

  Future<List<ExpenseModel>> getExpensesByGroup(String groupId);
}
