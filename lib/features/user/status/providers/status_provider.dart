import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/models.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';

// Stream of current user's order history
final userOrdersProvider = StreamProvider.autoDispose<List<OrderModel>>((ref) {
  final user = ref.watch(authProvider).user;
  if (user == null) return const Stream.empty();

  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colOrders)
      .where('userId', isEqualTo: user.id)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
});

// Stream of user's payment history
final userPaymentsProvider =
    StreamProvider.autoDispose<List<PaymentRecordModel>>((ref) {
  final user = ref.watch(authProvider).user;
  if (user == null) return const Stream.empty();

  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colPayments)
      .where('userId', isEqualTo: user.id)
      .orderBy('confirmedAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) => PaymentRecordModel.fromFirestore(doc))
          .toList());
});

// Stream of App payment info (Admin UPI)
final appPaymentConfigProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  final fb = ref.watch(firebaseServiceProvider);
  return fb.getPaymentConfig();
});
