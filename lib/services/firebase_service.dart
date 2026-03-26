import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/models.dart';

/// Central Firebase wrapper used by all Riverpod providers.
class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _store = FirebaseStorage.instance;
  final _uuid = const Uuid();

  // ── Getters ────────────────────────────────────────────────────────────
  FirebaseFirestore get db => _db;
  FirebaseAuth get auth => _auth;
  FirebaseStorage get store => _store;

  // ── Device ID ──────────────────────────────────────────────────────────
  Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? id = prefs.getString(AppConstants.prefDeviceId);
    if (id == null) {
      id = _uuid.v4();
      await prefs.setString(AppConstants.prefDeviceId, id);
    }
    return id;
  }

  // ── Session Persistence ────────────────────────────────────────────────
  Future<void> saveSession(String userId, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefUserId, userId);
    await prefs.setString(AppConstants.prefRole, role);
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefUserId);
    await prefs.remove(AppConstants.prefRole);
  }

  Future<Map<String, String?>> getSession() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'userId': prefs.getString(AppConstants.prefUserId),
      'role': prefs.getString(AppConstants.prefRole),
    };
  }

  // ── User Helpers ───────────────────────────────────────────────────────
  Future<UserModel?> getUserById(String uid) async {
    final doc = await _db.collection(AppConstants.colUsers).doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  Future<UserModel?> getUserByPhone(String phone) async {
    final q = await _db
        .collection(AppConstants.colUsers)
        .where('phone', isEqualTo: phone)
        .limit(1)
        .get();
    if (q.docs.isEmpty) return null;
    return UserModel.fromFirestore(q.docs.first);
  }

  Stream<UserModel?> watchUser(String uid) => _db
      .collection(AppConstants.colUsers)
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? UserModel.fromFirestore(s) : null);

  // ── Device Session Update ──────────────────────────────────────────────
  Future<void> updateDeviceSession({
    required String userId,
    required String role,
    required String deviceId,
  }) async {
    final ref = _db.collection(AppConstants.colUsers).doc(userId);
    if (role == AppConstants.roleAdmin || role == AppConstants.roleDelivery) {
      // Single device: always replace
      await ref.update({
        'activeDevices': [deviceId],
        'lastLoginDevice': deviceId,
      });
    } else {
      // User: max 5 devices, remove oldest if needed
      final snap = await ref.get();
      final user = UserModel.fromFirestore(snap);
      List<String> devices = List.from(user.activeDevices);
      if (!devices.contains(deviceId)) {
        if (devices.length >= AppConstants.maxUserDevices) {
          devices.removeAt(0); // remove oldest
        }
        devices.add(deviceId);
      }
      await ref.update({
        'activeDevices': devices,
        'lastLoginDevice': deviceId,
      });
    }
  }

  // ── Image Upload ───────────────────────────────────────────────────────
  Future<String> uploadItemImage(File imageFile, String itemId) async {
    final ref = _store.ref().child('items/$itemId.jpg');
    await ref.putFile(imageFile);
    return await ref.getDownloadURL();
  }

  // ── App Config ─────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getPaymentConfig() async {
    final doc = await _db
        .collection(AppConstants.colAppConfig)
        .doc(AppConstants.docPaymentConfig)
        .get();
    if (!doc.exists) {
      // First-run: seed defaults
      final defaults = {
        'phone': AppConstants.defaultUpiPhone,
        'upiId': AppConstants.defaultUpiId,
        'dueDateDay': 5,
      };
      await doc.reference.set(defaults);
      return defaults;
    }
    return doc.data()!;
  }

  Future<void> updatePaymentConfig(Map<String, dynamic> data) => _db
      .collection(AppConstants.colAppConfig)
      .doc(AppConstants.docPaymentConfig)
      .set(data, SetOptions(merge: true));

  // ── Routes Seeding ─────────────────────────────────────────────────────
  Future<void> seedDefaultRoutes() async {
    final snap = await _db.collection(AppConstants.colRoutes).limit(1).get();
    if (snap.docs.isEmpty) {
      final batch = _db.batch();
      for (final name in AppConstants.defaultRoutes) {
        final ref = _db.collection(AppConstants.colRoutes).doc();
        batch.set(
            ref, {'name': name, 'createdAt': FieldValue.serverTimestamp()});
      }
      await batch.commit();
    }
  }

  // ── Admin Seeding ──────────────────────────────────────────────────────
  Future<void> seedAdminIfNeeded() async {
    final q = await _db
        .collection(AppConstants.colUsers)
        .where('role', isEqualTo: AppConstants.roleAdmin)
        .limit(1)
        .get();
    if (q.docs.isEmpty) {
      // Admin record will be created when they first log in via OTP.
      // We can pre-create a placeholder:
      await _db.collection(AppConstants.colUsers).add({
        'name': 'Admin',
        'phone': AppConstants.adminPhone,
        'email': '',
        'address': '',
        'role': AppConstants.roleAdmin,
        'activeDevices': [],
        'lastLoginDevice': '',
        'totalAmount': 0,
        'amountPaid': 0,
        'balance': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
