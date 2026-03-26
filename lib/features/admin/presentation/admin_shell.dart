import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';

class AdminShell extends ConsumerWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;

    return Scaffold(
      body: child,
      drawer: _AdminDrawer(currentLocation: location, ref: ref),
    );
  }
}

class _AdminDrawer extends StatelessWidget {
  final String currentLocation;
  final WidgetRef ref;

  const _AdminDrawer({required this.currentLocation, required this.ref});

  static const _navItems = [
    _NavItem(
        icon: Icons.inventory_2_rounded,
        label: 'Items',
        route: AppRoutes.adminItems),
    _NavItem(
        icon: Icons.people_rounded,
        label: 'Users',
        route: AppRoutes.adminUsers),
    _NavItem(
        icon: Icons.receipt_long_rounded,
        label: 'Orders',
        route: AppRoutes.adminOrders),
    _NavItem(
        icon: Icons.autorenew_rounded,
        label: 'Subscription',
        route: AppRoutes.adminSubscription),
    _NavItem(
        icon: Icons.delivery_dining_rounded,
        label: 'Delivery Boys',
        route: AppRoutes.adminDeliveryBoy),
  ];

  bool _isActive(String route) => currentLocation.startsWith(route);

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: AppColors.drawerBackground,
      width: 260,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            _DrawerHeader(),
            const SizedBox(height: 12),
            const Divider(color: Colors.white12, height: 0),
            const SizedBox(height: 8),

            // Nav items
            Expanded(
              child: ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                itemCount: _navItems.length,
                itemBuilder: (ctx, i) {
                  final item = _navItems[i];
                  final active = _isActive(item.route);
                  return _DrawerNavTile(
                    icon: item.icon,
                    label: item.label,
                    isActive: active,
                    onTap: () {
                      Navigator.of(context).pop(); // close drawer
                      if (!active) context.go(item.route);
                    },
                  );
                },
              ),
            ),

            const Divider(color: Colors.white12, height: 0),
            const SizedBox(height: 8),

            // Sign Out
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: _DrawerNavTile(
                icon: Icons.logout_rounded,
                label: 'Sign Out',
                isActive: false,
                isDestructive: true,
                onTap: () async {
                  Navigator.of(context).pop();
                  final ok = await showConfirmDialog(
                    context,
                    title: 'Sign Out',
                    message: 'Are you sure you want to sign out?',
                    isDanger: true,
                    confirmLabel: 'Sign Out',
                  );
                  if (ok && context.mounted) {
                    await ref.read(authProvider.notifier).signOut();
                    context.go(AppRoutes.login);
                  }
                },
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.local_dining_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HealthMubarak',
                style:
                    AppTextStyles.headlineSmall.copyWith(color: Colors.white),
              ),
              Text(
                'Admin Dashboard',
                style: AppTextStyles.bodySmall
                    .copyWith(color: AppColors.drawerTextMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final bool isDestructive;
  final VoidCallback onTap;

  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor =
        isDestructive ? AppColors.error : AppColors.primaryLight;
    final textColor = isActive
        ? activeColor
        : isDestructive
            ? AppColors.error.withOpacity(0.8)
            : AppColors.drawerTextMuted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        color:
            isActive ? AppColors.primary.withOpacity(0.4) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: textColor, size: 22),
        title: Text(
          label,
          style: AppTextStyles.labelLarge.copyWith(color: textColor),
        ),
        trailing: isActive
            ? Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
              )
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String route;
  const _NavItem(
      {required this.icon, required this.label, required this.route});
}

// ── Shared Admin AppBar builder ─────────────────────────────────────────────
PreferredSizeWidget buildAdminAppBar(
  BuildContext context, {
  required String title,
  List<Widget>? actions,
  bool showMenuIcon = true,
}) {
  return AppBar(
    backgroundColor: AppColors.primary,
    title: Text(title),
    leading: showMenuIcon
        ? Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          )
        : null,
    actions: actions,
    elevation: 0,
  );
}
