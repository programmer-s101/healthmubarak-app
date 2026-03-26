// ─── App-wide Constants ────────────────────────────────────────────────────
class AppConstants {
  AppConstants._();

  // ── Firestore Collections ─────────────────────────────────────────────────
  static const String colUsers           = 'users';
  static const String colItems           = 'items';
  static const String colOrders          = 'orders';
  static const String colSubscriptions   = 'subscriptions';
  static const String colSubEntries      = 'subscription_entries';
  static const String colDeliveryBoys    = 'delivery_boys';
  static const String colRoutes          = 'routes';
  static const String colPayments        = 'payments';
  static const String colAppConfig       = 'app_config';

  // ── App Config Doc IDs ────────────────────────────────────────────────────
  static const String docAdminConfig     = 'admin_config';
  static const String docPaymentConfig   = 'payment_config';
  
  // WhatsApp Meta Cloud API (Spark Migration)
  // TODO: Replace with real credentials or move to secure storage
  static const String waAccessToken = 'YOUR_TEST_TOKEN'; 
  static const String waPhoneId     = 'YOUR_PHONE_ID';
  static const String waVersion     = 'v17.0';

  // ── Roles ─────────────────────────────────────────────────────────────────
  static const String roleAdmin          = 'admin';
  static const String roleUser           = 'user';
  static const String roleDelivery       = 'delivery';

  // ── Order Status ──────────────────────────────────────────────────────────
  static const String orderPending       = 'pending';
  static const String orderCompleted     = 'completed';
  static const String orderCancelled     = 'cancelled';

  // ── Device Limits ─────────────────────────────────────────────────────────
  static const int maxUserDevices        = 5;
  static const int maxAdminDevices       = 1;
  static const int maxDeliveryDevices    = 1;

  // ── Cleanup Rule ──────────────────────────────────────────────────────────
  /// Days after which settled (balance <= 0) records are auto-archived
  static const int cleanupAfterDays      = 7;

  // ── Pre-seeded Admin Phone ─────────────────────────────────────────────────
  static const String adminPhone         = '+919346772962';

  // ── Pre-seeded UPI Info (editable in Firestore / UI) ──────────────────────
  static const String defaultUpiPhone    = '9346772962';
  static const String defaultUpiId       = 'kghouse001@okicici';

  // ── Default Routes (seeded on first launch) ─────────────────────────────
  static const List<String> defaultRoutes = ['Route 1', 'Route 2'];

  // ── Shared Prefs Keys ─────────────────────────────────────────────────────
  static const String prefDeviceId       = 'device_id';
  static const String prefUserId         = 'user_id';
  static const String prefRole           = 'role';
}
