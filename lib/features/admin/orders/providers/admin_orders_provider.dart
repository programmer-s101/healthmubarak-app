import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/order_model.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';

// Stream of pending orders
final adminPendingOrdersProvider =
    StreamProvider.autoDispose<List<OrderModel>>((ref) {
  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colOrders)
      .where('status', isEqualTo: AppConstants.orderPending)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
});

// Stream of completed orders
final adminCompletedOrdersProvider =
    StreamProvider.autoDispose<List<OrderModel>>((ref) {
  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colOrders)
      .where('status', isEqualTo: AppConstants.orderCompleted)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((doc) => OrderModel.fromFirestore(doc)).toList());
});

// Single order fetch
final adminSingleOrderProvider =
    FutureProvider.autoDispose.family<OrderModel?, String>((ref, id) async {
  final db = ref.watch(firebaseServiceProvider).db;
  final doc = await db.collection(AppConstants.colOrders).doc(id).get();
  if (!doc.exists) return null;
  return OrderModel.fromFirestore(doc);
});

class AdminOrdersNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  AdminOrdersNotifier(this._ref) : super(const AsyncData(null));

  Future<void> updateOrderStatus(String orderId, String status) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colOrders).doc(orderId).update({
        'status': status,
        'completedAt':
            status == AppConstants.orderCompleted ? DateTime.now() : null,
      });

      // If status changed to Complete, note: Actual payment reduction logic
      // is handled either by generating a new PaymentRecord or triggering a
      // Cloud Function. We'll deduct user balance via Cloud Function onUpdate
      // to keep it secure.
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> rejectOrder(String orderId) async {
    await updateOrderStatus(orderId, AppConstants.orderCancelled);
    // Cloud Function handles restoring user limits or notifications
  }
}

final adminOrdersProvider =
    StateNotifierProvider<AdminOrdersNotifier, AsyncValue<void>>((ref) {
  return AdminOrdersNotifier(ref);
});
