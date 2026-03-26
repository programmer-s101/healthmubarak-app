import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/core/models/order_model.dart';
import 'package:healthmubarak/features/admin/orders/providers/admin_orders_provider.dart';

class OrderDetailPage extends ConsumerWidget {
  final String orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(adminSingleOrderProvider(orderId));

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: const BackButton(), // default back
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null)
            return const Center(child: Text('Order not found'));
          return _buildBody(context, ref, order);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, OrderModel order) {
    final isPending = order.isPending;
    final date = order.createdAt != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt!)
        : 'Unknown date';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header Status ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isPending
                      ? AppColors.warning.withOpacity(0.1)
                      : AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: isPending ? AppColors.warning : AppColors.success),
                ),
                child: Text(
                  order.status.toUpperCase(),
                  style: AppTextStyles.labelLarge.copyWith(
                    color: isPending ? AppColors.warning : AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(date,
                  style: AppTextStyles.labelMedium
                      .copyWith(color: AppColors.textHint)),
            ],
          ),
          const SizedBox(height: 24),

          // ── Customer Details ──
          const Text('Customer Details', style: AppTextStyles.headlineSmall),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryLight.withOpacity(0.2),
                  child: const Icon(Icons.person_rounded,
                      color: AppColors.primaryLight),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.userName, style: AppTextStyles.headlineMedium),
                      const SizedBox(height: 4),
                      Text(order.userPhone,
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                IconButton(
                  icon:
                      const Icon(Icons.call_rounded, color: AppColors.primary),
                  onPressed: () => showSuccessSnack(
                      context, 'Dialing ${order.userPhone}...'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // ── Order Items ──
          const Text('Items Ordered', style: AppTextStyles.headlineSmall),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: order.items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final item = order.items[i];
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.fastfood_rounded,
                            color: AppColors.textHint, size: 20),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: AppTextStyles.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              'Qty: ${item.displayQty}',
                              style: AppTextStyles.labelMedium
                                  .copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '₹${item.price.toStringAsFixed(0)}',
                        style: AppTextStyles.titleMedium
                            .copyWith(color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // ── Note / Instructions ──
          if (order.notes != null && order.notes!.isNotEmpty) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.warning.withOpacity(0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.speaker_notes_rounded,
                      color: AppColors.warning),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Customer Note',
                            style: AppTextStyles.labelLarge
                                .copyWith(color: AppColors.warning)),
                        const SizedBox(height: 4),
                        Text(order.notes!, style: AppTextStyles.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),

          // ── Total Summary ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Amount', style: AppTextStyles.headlineMedium),
              Text(
                '₹${order.totalAmount.toStringAsFixed(0)}',
                style: AppTextStyles.displaySmall
                    .copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 48),

          // ── Action Buttons (Only if pending) ──
          if (isPending) ...[
            AppButton(
              label: 'Mark as Completed',
              icon: Icons.check_circle_rounded,
              onPressed: () => _completeOrder(context, ref, order),
            ),
            const SizedBox(height: 16),
            AppButton(
              label: 'Reject Order',
              isOutlined: true,
              textColor: AppColors.error,
              onPressed: () => _rejectOrder(context, ref, order),
            ),
            const SizedBox(height: 40),
          ],
        ],
      ),
    );
  }

  Future<void> _completeOrder(
      BuildContext context, WidgetRef ref, OrderModel order) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Complete Order',
      message:
          'Are you sure you want to mark this order as completed? This will finalize the bill.',
      confirmLabel: 'Yes, Complete',
    );
    if (ok) {
      ref
          .read(adminOrdersProvider.notifier)
          .updateOrderStatus(order.id, 'completed');
      if (context.mounted) {
        showSuccessSnack(context, 'Order marked as completed.');
        context.pop();
      }
    }
  }

  Future<void> _rejectOrder(
      BuildContext context, WidgetRef ref, OrderModel order) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Reject Order',
      message: 'Are you sure you want to reject and cancel this order?',
      isDanger: true,
      confirmLabel: 'Cancel Order',
    );
    if (ok) {
      ref.read(adminOrdersProvider.notifier).rejectOrder(order.id);
      if (context.mounted) {
        showErrorSnack(context, 'Order has been rejected.');
        context.pop();
      }
    }
  }
}
