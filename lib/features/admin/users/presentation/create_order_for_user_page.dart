import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';

class CreateOrderForUserPage extends ConsumerWidget {
  final String userId;

  const CreateOrderForUserPage({super.key, required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Order for User'),
        backgroundColor: AppColors.primary,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.shopping_cart_checkout_rounded,
                  size: 80, color: AppColors.primary),
              const SizedBox(height: 24),
              const Text(
                'Select items below',
                style: AppTextStyles.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'This will open the standard Cart flow, but explicitly linked to user ID: $userId instead of the admin.',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),

              // Note: Implementation of this requires refactoring the Cart Provider to accept
              // an optional "targetUserId" override. For Phase 2 we mock the UI boundary.
              AppButton(
                label: 'Proceed to Item Selection',
                icon: Icons.arrow_forward_rounded,
                onPressed: () {
                  showSuccessSnack(context, 'Navigating to catalog...');
                  // Future: context.push('/admin/users/$userId/create-order/catalog');
                },
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Cancel',
                isOutlined: true,
                onPressed: () => context.pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
