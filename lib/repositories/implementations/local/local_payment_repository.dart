import '../../../data/local/database_helper.dart';
import '../../../models/payment_model.dart';
import '../../contracts/payment_repository.dart';

class LocalPaymentRepository implements PaymentRepository {
  final DatabaseHelper databaseHelper;

  LocalPaymentRepository({DatabaseHelper? databaseHelper})
    : databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  @override
  Future<void> insertPayment(PaymentModel payment) {
    return databaseHelper.insertPayment(payment);
  }

  @override
  Future<List<PaymentModel>> getPaymentsByGroup(String groupId) {
    return databaseHelper.getPaymentsByGroup(groupId);
  }
}
