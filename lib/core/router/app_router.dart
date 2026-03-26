import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';

// ── Auth screens
import 'package:healthmubarak/features/auth/presentation/splash_screen.dart';
import 'package:healthmubarak/features/auth/presentation/login_screen.dart';
import 'package:healthmubarak/features/auth/presentation/signup_screen.dart';
import 'package:healthmubarak/features/auth/presentation/otp_screen.dart';

// ── Admin screens
import 'package:healthmubarak/features/admin/presentation/admin_shell.dart';
import 'package:healthmubarak/features/admin/items/presentation/admin_items_page.dart';
import 'package:healthmubarak/features/admin/items/presentation/add_edit_item_page.dart';
import 'package:healthmubarak/features/admin/users/presentation/admin_users_page.dart';
import 'package:healthmubarak/features/admin/users/presentation/user_profile_page.dart';
import 'package:healthmubarak/features/admin/users/presentation/create_order_for_user_page.dart';
import 'package:healthmubarak/features/admin/orders/presentation/admin_orders_page.dart';
import 'package:healthmubarak/features/admin/orders/presentation/order_detail_page.dart';
import 'package:healthmubarak/features/admin/subscription/presentation/admin_subscription_page.dart';
import 'package:healthmubarak/features/admin/delivery_boy/presentation/admin_delivery_boy_page.dart';

// ── User screens
import 'package:healthmubarak/features/user/presentation/user_shell.dart';
import 'package:healthmubarak/features/user/items/presentation/user_items_page.dart';
import 'package:healthmubarak/features/user/cart/presentation/cart_page.dart';
import 'package:healthmubarak/features/user/status/presentation/status_page.dart';

// ── Delivery Boy screens
import 'package:healthmubarak/features/delivery/presentation/delivery_shell.dart';
import 'package:healthmubarak/features/delivery/subscription/presentation/delivery_subscription_page.dart';

// ─── Route names ──────────────────────────────────────────────────────────
class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String otp = '/otp';

  // Admin
  static const String adminShell = '/admin';
  static const String adminItems = '/admin/items';
  static const String adminAddItem = '/admin/items/add';
  static const String adminEditItem = '/admin/items/edit/:itemId';
  static const String adminUsers = '/admin/users';
  static const String adminUserProfile = '/admin/users/:userId';
  static const String adminCreateOrder = '/admin/users/:userId/create-order';
  static const String adminOrders = '/admin/orders';
  static const String adminOrderDetail = '/admin/orders/:orderId';
  static const String adminSubscription = '/admin/subscription';
  static const String adminDeliveryBoy = '/admin/delivery-boy';

  // User
  static const String userHome = '/user';
  static const String userItems = '/user/items';
  static const String userCart = '/user/cart';
  static const String userStatus = '/user/status';

  // Delivery
  static const String deliveryHome = '/delivery';
  static const String deliverySubs = '/delivery/subscription';
}

// ─── Router Provider ──────────────────────────────────────────────────────
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      // ── Auth ──────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (_, __) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.otp,
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return OtpScreen(
            phoneNumber: extra['phone'] ?? '',
            verificationId: extra['verificationId'] ?? '',
            onVerified: extra['onVerified'],
          );
        },
      ),

      // ── Admin ─────────────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.adminItems,
            builder: (_, __) => const AdminItemsPage(),
            routes: [
              GoRoute(
                path: 'add',
                builder: (_, __) => const AddEditItemPage(),
              ),
              GoRoute(
                path: 'edit/:itemId',
                builder: (_, state) => AddEditItemPage(
                  itemId: state.pathParameters['itemId'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.adminUsers,
            builder: (_, __) => const AdminUsersPage(),
            routes: [
              GoRoute(
                path: ':userId',
                builder: (_, state) => UserProfilePage(
                  userId: state.pathParameters['userId']!,
                ),
                routes: [
                  GoRoute(
                    path: 'create-order',
                    builder: (_, state) => CreateOrderForUserPage(
                      userId: state.pathParameters['userId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.adminOrders,
            builder: (_, __) => const AdminOrdersPage(),
            routes: [
              GoRoute(
                path: ':orderId',
                builder: (_, state) => OrderDetailPage(
                  orderId: state.pathParameters['orderId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.adminSubscription,
            builder: (_, __) => const AdminSubscriptionPage(),
          ),
          GoRoute(
            path: AppRoutes.adminDeliveryBoy,
            builder: (_, __) => const AdminDeliveryBoyPage(),
          ),
        ],
      ),

      // ── User ──────────────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => UserShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.userItems,
            builder: (_, __) => const UserItemsPage(),
          ),
          GoRoute(
            path: AppRoutes.userCart,
            builder: (_, __) => const CartPage(),
          ),
          GoRoute(
            path: AppRoutes.userStatus,
            builder: (_, __) => const StatusPage(),
          ),
        ],
      ),

      // ── Delivery ─────────────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => DeliveryShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.deliverySubs,
            builder: (_, __) => const DeliverySubscriptionPage(),
          ),
        ],
      ),
    ],

    // ── Redirect logic ────────────────────────────────────────
    redirect: (context, state) async {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString(AppConstants.prefUserId);
      final role = prefs.getString(AppConstants.prefRole);

      final isSplash = state.matchedLocation == AppRoutes.splash;
      final isAuth = state.matchedLocation.startsWith('/login') ||
          state.matchedLocation.startsWith('/signup') ||
          state.matchedLocation.startsWith('/otp');

      if (userId == null || role == null) {
        // Not logged in
        if (isSplash || isAuth) return null;
        return AppRoutes.login;
      }

      // Already logged in — redirect from splash/auth to home
      if (isSplash || isAuth) {
        return _homeForRole(role);
      }

      // Role-guard: prevent cross-role navigation
      if (role == AppConstants.roleAdmin &&
          !state.matchedLocation.startsWith('/admin')) {
        return AppRoutes.adminUsers;
      }
      if (role == AppConstants.roleDelivery &&
          !state.matchedLocation.startsWith('/delivery')) {
        return AppRoutes.deliverySubs;
      }
      if (role == AppConstants.roleUser &&
          !state.matchedLocation.startsWith('/user')) {
        return AppRoutes.userItems;
      }

      return null;
    },
  );
});

String _homeForRole(String role) {
  switch (role) {
    case AppConstants.roleAdmin:
      return AppRoutes.adminUsers;
    case AppConstants.roleDelivery:
      return AppRoutes.deliverySubs;
    default:
      return AppRoutes.userItems;
  }
}
