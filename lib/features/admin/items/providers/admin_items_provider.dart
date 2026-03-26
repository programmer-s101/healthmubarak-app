import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/item_model.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';

// Stream of all items ordered by creation date
final adminItemsListProvider =
    StreamProvider.autoDispose<List<ItemModel>>((ref) {
  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colItems)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((doc) => ItemModel.fromFirestore(doc)).toList());
});

// Single item provider for editing
final adminSingleItemProvider =
    FutureProvider.autoDispose.family<ItemModel?, String>((ref, id) async {
  if (id.isEmpty) return null;
  final db = ref.watch(firebaseServiceProvider).db;
  final doc = await db.collection(AppConstants.colItems).doc(id).get();
  if (!doc.exists) return null;
  return ItemModel.fromFirestore(doc);
});

class AdminItemsNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;

  AdminItemsNotifier(this._ref) : super(const AsyncData(null));

  Future<void> toggleItemVisibility(String itemId, bool isVisible) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colItems).doc(itemId).update({
        'isVisible': isVisible,
      });
      // NOTE: FCM Push Notification trigger for unhiding item is disabled
      // on Spark plan (previously handled by Cloud Functions backend).
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> deleteItem(String itemId) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colItems).doc(itemId).delete();
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final adminItemsProvider =
    StateNotifierProvider<AdminItemsNotifier, AsyncValue<void>>((ref) {
  return AdminItemsNotifier(ref);
});
