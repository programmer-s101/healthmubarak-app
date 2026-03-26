import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/user_model.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';
import 'package:healthmubarak/core/providers/whatsapp_provider.dart';

// Stream of all regular users
final adminUsersListProvider =
    StreamProvider.autoDispose<List<UserModel>>((ref) {
  final db = ref.watch(firebaseServiceProvider).db;
  return db
      .collection(AppConstants.colUsers)
      .where('role', isEqualTo: AppConstants.roleUser)
      // Note: Firestore requires a composite index for where() + orderBy()
      // so we order client-side to avoid forcing the user to create an index immediately,
      // though server-side is preferred for large datasets.
      .snapshots()
      .map((snap) {
    final users = snap.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    // Sort: Active users first, then by creation date
    users.sort((a, b) {
      if (a.isActive && !b.isActive) return -1;
      if (!a.isActive && b.isActive) return 1;
      return (b.createdAt ?? DateTime.now())
          .compareTo(a.createdAt ?? DateTime.now());
    });
    return users;
  });
});

final adminSingleUserProvider =
    FutureProvider.autoDispose.family<UserModel?, String>((ref, id) async {
  return ref.read(firebaseServiceProvider).getUserById(id);
});

class AdminUsersNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  AdminUsersNotifier(this._ref) : super(const AsyncData(null));

  Future<void> toggleUserStatus(String userId, bool isActive) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      await db.collection(AppConstants.colUsers).doc(userId).update({
        'isActive': isActive,
      });
      if (!isActive) {
        // Also clear their devices to force logout
        await db.collection(AppConstants.colUsers).doc(userId).update({
          'activeDevices': [],
          'lastLoginDevice': '',
        });
      }
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      final db = _ref.read(firebaseServiceProvider).db;
      // Note: A true delete should also clean up subcollections (orders, subscriptions)
      // Usually done via Firebase Extensions (Delete User Data) or Cloud Functions.
      // Here we delete the root document.
      await db.collection(AppConstants.colUsers).doc(userId).delete();
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> sendWeeklyReminders() async {
    state = const AsyncLoading();
    try {
      final fs = _ref.read(firebaseServiceProvider);
      // Fetch all regular users who owe money
      final snap = await fs.db
          .collection(AppConstants.colUsers)
          .where('role', isEqualTo: AppConstants.roleUser)
          .where('balance', isLessThan: 0)
          .get();

      for (final doc in snap.docs) {
        await sendPendingBill(doc.id);
      }
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> sendPendingBill(String userId) async {
    try {
      final fs = _ref.read(firebaseServiceProvider);
      final wa = _ref.read(whatsAppServiceProvider);

      // 1. Fetch user data for name/phone/balance
      final user = await fs.getUserById(userId);
      if (user == null) throw Exception('User not found');

      // 2. Fetch payment config for UPI details
      final config = await fs.getPaymentConfig();

      // 3. Send WhatsApp directly (Spark Migration)
      // NOTE: We keep it modular so this can be moved back to functions later.
      await wa.sendBillingReminder(
        name: user.name,
        phone: user.phone,
        balance: user.balance,
        upiId: config['upiId'] ?? AppConstants.defaultUpiId,
        upiPhone: config['phone'] ?? AppConstants.defaultUpiPhone,
      );

      // 4. Optionally log to mailQueue for history/audit
      await fs.db.collection('mailQueue').add({
        'to': userId,
        'type': 'pendingBill',
        'status': 'sent_via_client',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final adminUsersProvider =
    StateNotifierProvider<AdminUsersNotifier, AsyncValue<void>>((ref) {
  return AdminUsersNotifier(ref);
});
