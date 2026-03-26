import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/models.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';

// ── Auth state ────────────────────────────────────────────────────────────
enum AuthStatus { initial, loading, otpSent, authenticated, error }

class AuthState {
  final AuthStatus status;
  final String? verificationId;
  final String? error;
  final UserModel? user;

  const AuthState({
    this.status = AuthStatus.initial,
    this.verificationId,
    this.error,
    this.user,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? verificationId,
    String? error,
    UserModel? user,
  }) =>
      AuthState(
        status: status ?? this.status,
        verificationId: verificationId ?? this.verificationId,
        error: error ?? this.error,
        user: user ?? this.user,
      );
}

// ── Notifier ──────────────────────────────────────────────────────────────
class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(const AuthState());

  // Step 1: Send OTP
  Future<void> sendOtp(String phoneNumber) async {
    print('AuthService: Starting OTP send for $phoneNumber');
    state = state.copyWith(status: AuthStatus.loading, error: null);

    try {
      // Ensure +91 prefix
      final formatted =
          phoneNumber.startsWith('+') ? phoneNumber : '+91$phoneNumber';

      print('AuthService: Formatted phone: $formatted');

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: formatted,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (PhoneAuthCredential cred) async {
          print('AuthService: Verification completed automatically');
          await _signInWithCredential(cred, formatted);
        },
        verificationFailed: (FirebaseAuthException e) {
          print('AuthService: Verification failed: ${e.code} - ${e.message}');
          state = state.copyWith(
            status: AuthStatus.error,
            error: e.message ?? 'Verification failed (${e.code})',
          );
        },
        codeSent: (String vId, int? resendToken) {
          print('AuthService: Code sent successfully. Verification ID: $vId');
          state = state.copyWith(
            status: AuthStatus.otpSent,
            verificationId: vId,
          );
        },
        codeAutoRetrievalTimeout: (vId) {
          print('AuthService: Retrieval timeout for $vId');
        },
      );
    } catch (e, st) {
      print('AuthService: Unexpected error in sendOtp: $e');
      print(st);
      state = state.copyWith(
        status: AuthStatus.error,
        error: 'Technical Error: $e',
      );
    }
  }

  // Step 2: Verify OTP manually
  Future<UserModel?> verifyOtp(String otp) async {
    if (state.verificationId == null) return null;
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final cred = PhoneAuthProvider.credential(
        verificationId: state.verificationId!,
        smsCode: otp,
      );
      return await _signInWithCredential(cred, null);
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        error: e.message ?? 'Invalid OTP',
      );
      return null;
    }
  }

  Future<UserModel?> _signInWithCredential(
    PhoneAuthCredential cred,
    String? phone,
  ) async {
    final fb = _ref.read(firebaseServiceProvider);
    final result = await FirebaseAuth.instance.signInWithCredential(cred);
    final uid = result.user?.uid;

    if (uid == null) {
      state = state.copyWith(status: AuthStatus.error, error: 'Auth failed');
      return null;
    }

    // 1. Look up user in Firestore by UID
    UserModel? userModel = await fb.getUserById(uid);

    // 2. If not found, look up by phone (Spark Migration / Pre-seeded Admin check)
    if (userModel == null && phone != null) {
      userModel = await fb.getUserByPhone(phone);
      if (userModel != null) {
        // Link the UID to the existing phone record
        final updatedUser = userModel.copyWith(id: uid);
        await fb.db
            .collection(AppConstants.colUsers)
            .doc(uid)
            .set(updatedUser.toFirestore());

        // Clean up the old document if it was an auto-ID placeholder
        if (userModel.id != uid) {
          try {
            await fb.db
                .collection(AppConstants.colUsers)
                .doc(userModel.id)
                .delete();
          } catch (_) {}
        }
        userModel = updatedUser;
      }
    }

    // 3. Handle Authenticated User (Found or Linked)
    if (userModel != null) {
      print(
          'AuthService: User found! UID: $uid, Phone: ${userModel.phone}, Role: ${userModel.role}');
      print('AuthService: Expecting Admin Phone: ${AppConstants.adminPhone}');

      // Role Self-Correction: Upgrade to Admin if phone matches but role is wrong
      final bool isTargetAdmin = userModel.phone == AppConstants.adminPhone ||
          userModel.phone.replaceAll(' ', '') == AppConstants.adminPhone;

      if (isTargetAdmin && userModel.role != AppConstants.roleAdmin) {
        print('AuthService: PREPARING ADMIN UPGRADE FOR ${userModel.phone}');
        userModel = userModel.copyWith(role: AppConstants.roleAdmin);
        await fb.db
            .collection(AppConstants.colUsers)
            .doc(uid)
            .update({'role': AppConstants.roleAdmin});
        print('AuthService: ADMIN UPGRADE SUCCESSFUL');
      }

      // Update device session
      final deviceId = await fb.getOrCreateDeviceId();
      await fb.updateDeviceSession(
        userId: uid,
        role: userModel.role,
        deviceId: deviceId,
      );
      await fb.saveSession(uid, userModel.role);

      print('AuthService: Auth complete. Final Role: ${userModel.role}');
      state = state.copyWith(status: AuthStatus.authenticated, user: userModel);
      return userModel;
    }

    // 4. New user — return null so signup screen can complete registration
    state = state.copyWith(status: AuthStatus.initial);
    return null;
  }

  // Sign up new user
  Future<UserModel?> signUp({
    required String name,
    required String phone,
    required String uid,
  }) async {
    state = state.copyWith(status: AuthStatus.loading);
    final fb = _ref.read(firebaseServiceProvider);
    final formatted = phone.startsWith('+') ? phone : '+91$phone';

    final newUser = UserModel(
      id: uid,
      name: name,
      phone: formatted,
      email: '',
      address: '',
      role: formatted == AppConstants.adminPhone
          ? AppConstants.roleAdmin
          : AppConstants.roleUser,
      activeDevices: [],
      lastLoginDevice: '',
      totalAmount: 0,
      amountPaid: 0,
      balance: 0,
    );

    await fb.db
        .collection(AppConstants.colUsers)
        .doc(uid)
        .set(newUser.toFirestore());

    final deviceId = await fb.getOrCreateDeviceId();
    await fb.updateDeviceSession(
      userId: uid,
      role: newUser.role,
      deviceId: deviceId,
    );
    await fb.saveSession(uid, newUser.role);

    state = state.copyWith(status: AuthStatus.authenticated, user: newUser);
    return newUser;
  }

  Future<void> signOut() async {
    final fb = _ref.read(firebaseServiceProvider);
    await fb.clearSession();
    await FirebaseAuth.instance.signOut();
    state = const AuthState();
  }

  void reset() => state = const AuthState();
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref),
);
