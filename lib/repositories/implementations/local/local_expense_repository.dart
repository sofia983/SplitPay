import '../../../data/local/database_helper.dart';
import '../../../models/expense_model.dart';
import '../../contracts/expense_repository.dart';

class LocalExpenseRepository implements ExpenseRepository {
  final DatabaseHelper databaseHelper;

  LocalExpenseRepository({DatabaseHelper? databaseHelper})
    : databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  @override
  Future<void> insertExpense(ExpenseModel expense) {
    return databaseHelper.insertExpense(expense);
  }

  @override
  Future<List<ExpenseModel>> getExpensesByGroup(String groupId) {
    return databaseHelper.getExpensesByGroup(groupId);
  }
}
