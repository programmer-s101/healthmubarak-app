import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/features/user/cart/providers/cart_provider.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final items = cartState.items.values.toList();

    return LoadingOverlay(
      isLoading: cartState.isLoading,
      message: 'Placing Order...',
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Cart'),
          backgroundColor: AppColors.primary,
          elevation: 0,
        ),
        body: items.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shopping_basket_outlined,
                        size: 80, color: AppColors.border),
                    const SizedBox(height: 16),
                    const Text('Your cart is empty',
                        style: AppTextStyles.headlineMedium),
                    const SizedBox(height: 8),
                    Text('Add items from the menu to see them here.',
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppColors.textSecondary)),
                    const SizedBox(height: 32),
                    AppButton(
                      label: 'Browse Menu',
                      width: 200,
                      onPressed: () => context.go(AppRoutes.userItems),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (ctx, i) =>
                          _CartItemCard(cartItem: items[i]),
                    ),
                  ),
                  // Bottom Chekout Bar
                  Container(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 20,
                          offset: const Offset(0, -10),
                        )
                      ],
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Amount',
                                style: AppTextStyles.headlineMedium),
                            Text(
                              '₹${cartState.totalPrice.toStringAsFixed(0)}',
                              style: AppTextStyles.displaySmall
                                  .copyWith(color: AppColors.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        AppButton(
                          label: 'Confirm Order',
                          icon: Icons.check_circle_rounded,
                          onPressed: () async {
                            final ok = await showConfirmDialog(
                              context,
                              title: 'Confirm Order',
                              message:
                                  'Place order for ₹${cartState.totalPrice.toStringAsFixed(0)}?',
                              confirmLabel: 'Place Order',
                            );
                            if (ok) {
                              final success = await ref
                                  .read(cartProvider.notifier)
                                  .placeOrder();
                              if (success && context.mounted) {
                                showSuccessSnack(
                                    context, 'Order placed successfully! 🥗');
                                context.go(AppRoutes
                                    .userStatus); // Redirect to Status tab
                              } else if (context.mounted) {
                                showErrorSnack(context,
                                    'Failed to place order. Try again.');
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CartItemCard extends ConsumerWidget {
  final dynamic cartItem; // CartItemModel

  const _CartItemCard({required this.cartItem});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = cartItem.item;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 80,
              height: 80,
              color: AppColors.surfaceVariant,
              child: item.imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: item.imageUrl, fit: BoxFit.cover)
                  : const Icon(Icons.fastfood_rounded,
                      color: AppColors.textHint),
            ),
          ),
          const SizedBox(width: 16),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: AppTextStyles.headlineSmall, maxLines: 1),
                const SizedBox(height: 4),
                Text(
                  '₹${cartItem.totalPrice.toStringAsFixed(0)}',
                  style: AppTextStyles.titleMedium
                      .copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 12),

                // Stepper or Fixed Qty
                if (item.isQuantityEditable) ...[
                  Row(
                    children: [
                      _StepperBtn(
                        icon: Icons.remove_rounded,
                        onTap: () {
                          final nq = cartItem.quantity - item.stepSize;
                          ref
                              .read(cartProvider.notifier)
                              .updateQuantity(item.id, nq);
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          cartItem.displayQty,
                          style: AppTextStyles.labelLarge,
                        ),
                      ),
                      _StepperBtn(
                        icon: Icons.add_rounded,
                        onTap: () {
                          final nq = cartItem.quantity + item.stepSize;
                          ref
                              .read(cartProvider.notifier)
                              .updateQuantity(item.id, nq);
                        },
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.error),
                        onPressed: () =>
                            ref.read(cartProvider.notifier).removeItem(item.id),
                      ),
                    ],
                  )
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          'Fixed: ${cartItem.displayQty}',
                          style: AppTextStyles.labelMedium,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.error),
                        onPressed: () =>
                            ref.read(cartProvider.notifier).removeItem(item.id),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepperBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: AppColors.primary),
      ),
    );
  }
}
