import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/models.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';

// Provides all active subscriptions filtered by selected route
final deliverySubscriptionsByRouteProvider = StreamProvider.autoDispose
    .family<List<SubscriptionModel>, String>((ref, routeId) {
  if (routeId.isEmpty) return const Stream.empty();

  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colSubscriptions)
      .where('isActive', isEqualTo: true)
      .where('routeId', isEqualTo: routeId)
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) => SubscriptionModel.fromFirestore(doc))
          .toList());
});

// Provides existing entries for a specific route & date
final deliveryEntriesProvider = StreamProvider.autoDispose
    .family<List<SubscriptionEntryModel>, (String, DateTime)>((ref, params) {
  final routeId = params.$1;
  final date = params.$2; // We only care about Year-Month-Day

  if (routeId.isEmpty) return const Stream.empty();

  // Create a strict boundary for the day to query Firestore safely
  final startOfDay = DateTime(date.year, date.month, date.day);
  final endOfDay = startOfDay.add(const Duration(days: 1));

  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colSubEntries)
      .where('routeId', isEqualTo: routeId)
      .where('date', isGreaterThanOrEqualTo: startOfDay)
      .where('date', isLessThan: endOfDay)
      .snapshots()
      .map((snap) => snap.docs
          .map((doc) => SubscriptionEntryModel.fromFirestore(doc))
          .toList());
});

class DeliveryNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  DeliveryNotifier(this._ref) : super(const AsyncData(null));

  Future<void> saveEntry({
    required SubscriptionModel subscription,
    required DateTime targetDate,
    required double adjustedQty,
    String? existingEntryId,
  }) async {
    try {
      final fb = _ref.read(firebaseServiceProvider);
      final boy = _ref.read(authProvider).user;
      if (boy == null) throw Exception('Delivery Boy session not found');

      final entry = SubscriptionEntryModel(
        id: existingEntryId ??
            fb.db.collection(AppConstants.colSubEntries).doc().id,
        subscriptionId: subscription.id,
        userId: subscription.userId,
        userName: subscription.userName,
        itemId: subscription.itemId,
        itemName: subscription.itemName,
        quantity: adjustedQty,
        unit: subscription.unit,
        route: subscription.route,
        routeId: subscription.routeId,
        date: targetDate, // The logical day this entry applies to
        deliveryBoyId: boy.id,
        deliveryBoyName: boy.name,
      );

      final docRef = fb.db.collection(AppConstants.colSubEntries).doc(entry.id);

      if (existingEntryId != null) {
        await docRef.update(entry.toFirestore());
      } else {
        await docRef.set(entry.toFirestore());
      }

      // --- TRANSACTIONAL BILLING (Spark Migration) ---
      // We perform all writes in a transaction to ensure data consistency
      // as we are no longer using Cloud Function triggers.

      await fb.db.runTransaction((transaction) async {
        // 1. Get the latest item data to ensure correct price
        final itemDoc = await transaction.get(
            fb.db.collection(AppConstants.colItems).doc(subscription.itemId));
        if (!itemDoc.exists)
          throw Exception('Item not found: ${subscription.itemId}');
        final item = ItemModel.fromFirestore(itemDoc);

        // 2. Get the latest user data to update balance
        final userRef =
            fb.db.collection(AppConstants.colUsers).doc(subscription.userId);
        final userDoc = await transaction.get(userRef);
        if (!userDoc.exists)
          throw Exception('User not found: ${subscription.userId}');
        final user = UserModel.fromFirestore(userDoc);

        // 3. Calculate added cost based on quantity change
        double oldCost = 0;
        if (existingEntryId != null) {
          final oldEntryDoc = await transaction.get(docRef);
          if (oldEntryDoc.exists) {
            final oldQty = oldEntryDoc.data()?['quantity'] ?? 0.0;
            oldCost = (oldQty / item.baseQuantity) * item.basePrice;
          }
        }

        final newCost = (adjustedQty / item.baseQuantity) * item.basePrice;
        final addedCost = newCost - oldCost;

        // 4. Update User fields
        if (addedCost != 0) {
          transaction.update(userRef, {
            'totalAmount': (user.totalAmount) + addedCost,
            'balance': (user.balance) -
                addedCost, // Balance decreases as debt increases
          });
        }

        // 5. Write the Entry
        transaction.set(docRef, entry.toFirestore());
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final deliveryNotifierProvider =
    StateNotifierProvider<DeliveryNotifier, AsyncValue<void>>((ref) {
  return DeliveryNotifier(ref);
});
