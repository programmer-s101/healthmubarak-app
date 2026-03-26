import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/firebase_service.dart';

// ── Core service provider ──────────────────────────────────────────────────
final firebaseServiceProvider = Provider<FirebaseService>((_) => FirebaseService());
