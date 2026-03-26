import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/subscription_model.dart';
import 'package:healthmubarak/core/models/delivery_boy_model.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';

// Stream of all active subscriptions
final adminSubscriptionsProvider =
    StreamProvider.autoDispose<List<SubscriptionModel>>((ref) {
  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colSubscriptions)
      .where('isActive', isEqualTo: true)
      .orderBy('startingDate', descending: true)
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) => SubscriptionModel.fromFirestore(doc))
          .toList());
});

// Stream of all Routes
final adminRoutesProvider = StreamProvider.autoDispose<List<RouteModel>>((ref) {
  final db = ref.watch(firebaseServiceProvider).db;
  return db.collection(AppConstants.colRoutes).orderBy('name').snapshots().map(
      (snap) => snap.docs.map((doc) => RouteModel.fromFirestore(doc)).toList());
});

class AdminSubscriptionNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  AdminSubscriptionNotifier(this._ref) : super(const AsyncData(null));

  Future<void> addRoute(String name) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colRoutes).add({
        'name': name.trim(),
        'createdAt': DateTime.now(),
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> deleteRoute(String id) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colRoutes).doc(id).delete();
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> stopSubscription(String subId) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colSubscriptions).doc(subId).update({
        'isActive': false,
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> sendBillToAll(String messageTemplate) async {
    try {
      // NOTE: This queues a job for Cloud Functions to iterate all users with pending balances
      // and send WhatsApp notifications using the provided template.
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection('mailQueue').add({
        'type': 'bulkPendingBill',
        'template': messageTemplate,
        'createdAt': DateTime.now(),
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final adminSubscriptionNotifierProvider =
    StateNotifierProvider<AdminSubscriptionNotifier, AsyncValue<void>>((ref) {
  return AdminSubscriptionNotifier(ref);
});
