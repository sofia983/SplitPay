import '../data/local/database_helper.dart';
import '../repositories/contracts/expense_repository.dart';
import '../repositories/contracts/group_repository.dart';
import '../repositories/contracts/payment_repository.dart';
import '../repositories/contracts/user_repository.dart';
import '../repositories/implementations/local/local_expense_repository.dart';
import '../repositories/implementations/local/local_group_repository.dart';
import '../repositories/implementations/local/local_payment_repository.dart';
import '../repositories/implementations/local/local_user_repository.dart';
import '../services/connectivity_service.dart';
import '../services/financial_service.dart';
import '../services/preferences_service.dart';
import '../services/secure_storage_service.dart';

class AppDependencies {
  final DatabaseHelper database;
  final UserRepository users;
  final GroupRepository groups;
  final ExpenseRepository expenses;
  final PaymentRepository payments;
  final FinancialService financial;
  final PreferencesService preferences;
  final SecureStorageService secureStorage;
  final ConnectivityService connectivity;

  AppDependencies._({
    required this.database,
    required this.users,
    required this.groups,
    required this.expenses,
    required this.payments,
    required this.financial,
    required this.preferences,
    required this.secureStorage,
    required this.connectivity,
  });

  factory AppDependencies.local({
    DatabaseHelper? databaseHelper,
    PreferencesService? preferencesService,
    SecureStorageService? secureStorageService,
    ConnectivityService? connectivityService,
  }) {
    final database = databaseHelper ?? DatabaseHelper.instance;

    return AppDependencies._(
      database: database,
      users: LocalUserRepository(databaseHelper: database),
      groups: LocalGroupRepository(databaseHelper: database),
      expenses: LocalExpenseRepository(databaseHelper: database),
      payments: LocalPaymentRepository(databaseHelper: database),
      financial: FinancialService(),
      preferences: preferencesService ?? PreferencesService(),
      secureStorage: secureStorageService ?? SecureStorageService(),
      connectivity: connectivityService ?? ConnectivityService(),
    );
  }
}
