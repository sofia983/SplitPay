import '../../models/payment_model.dart';

abstract class PaymentRepository {
  Future<void> insertPayment(PaymentModel payment);

  Future<List<PaymentModel>> getPaymentsByGroup(String groupId);
}
