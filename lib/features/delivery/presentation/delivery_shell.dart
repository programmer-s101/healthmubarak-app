import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';

class DeliveryShell extends ConsumerWidget {
  final Widget child;
  const DeliveryShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Delivery Dashboard'),
        backgroundColor: AppColors.primary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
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
        ],
      ),
      body: child,
    );
  }
}
