import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';

class UserShell extends ConsumerStatefulWidget {
  final Widget child;
  const UserShell({super.key, required this.child});

  @override
  ConsumerState<UserShell> createState() => _UserShellState();
}

class _UserShellState extends ConsumerState<UserShell> {
  int _currentIndex = 0;

  void _onTap(int index) {
    setState(() => _currentIndex = index);
    switch (index) {
      case 0:
        context.go(AppRoutes.userItems);
        break;
      case 1:
        context.go(AppRoutes.userCart);
        break;
      case 2:
        context.go(AppRoutes.userStatus);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Determine index from route to handle deep links or back navigation correctly
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith(AppRoutes.userItems)) _currentIndex = 0;
    if (location.startsWith(AppRoutes.userCart)) _currentIndex = 1;
    if (location.startsWith(AppRoutes.userStatus)) _currentIndex = 2;

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, -5),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: _onTap,
            backgroundColor: AppColors.surface,
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.textHint,
            showUnselectedLabels: true,
            selectedLabelStyle:
                AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
            unselectedLabelStyle: AppTextStyles.labelSmall,
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.restaurant_menu_rounded),
                activeIcon: Icon(Icons.restaurant_menu_rounded, size: 28),
                label: 'Menu',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.shopping_basket_outlined),
                activeIcon: Icon(Icons.shopping_basket_rounded, size: 28),
                label: 'Cart',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded, size: 28),
                label: 'Status',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
