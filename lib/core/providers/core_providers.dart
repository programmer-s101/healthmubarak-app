import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/services/firebase_service.dart';

// ── Core service provider ──────────────────────────────────────────────────
final firebaseServiceProvider =
    Provider<FirebaseService>((_) => FirebaseService());
