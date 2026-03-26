import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/delivery_boy_model.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';

// Stream of all delivery boys
final adminDeliveryBoysProvider =
    StreamProvider.autoDispose<List<DeliveryBoyModel>>((ref) {
  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colUsers)
      .where('role', isEqualTo: AppConstants.roleDelivery)
      .snapshots()
      .map((snap) =>
          snap.docs.map((doc) => DeliveryBoyModel.fromFirestore(doc)).toList());
});

class AdminDeliveryBoyNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  AdminDeliveryBoyNotifier(this._ref) : super(const AsyncData(null));

  Future<void> addDeliveryBoy(
      {required String name, required String phone}) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      final formatted = phone.startsWith('+') ? phone : '+91$phone';

      // Ensure they don't already exist
      final q = await db
          .collection(AppConstants.colUsers)
          .where('phone', isEqualTo: formatted)
          .get();
      if (q.docs.isNotEmpty) {
        throw Exception('User with this phone number already exists.');
      }

      await db.collection(AppConstants.colUsers).add({
        'name': name.trim(),
        'phone': formatted,
        'role': AppConstants.roleDelivery,
        'activeDevices': [],
        'lastLoginDevice': '',
        'status': 'active', // active / logging_in
        'createdAt': DateTime.now(),
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> forceLogout(String id) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colUsers).doc(id).update({
        'activeDevices': [],
        'lastLoginDevice': '',
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> deleteDeliveryBoy(String id) async {
    try {
      // Deleting forces logout too if we rely on Auth State stream
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colUsers).doc(id).delete();
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final adminDeliveryBoyNotifierProvider =
    StateNotifierProvider<AdminDeliveryBoyNotifier, AsyncValue<void>>((ref) {
  return AdminDeliveryBoyNotifier(ref);
});
