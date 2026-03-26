import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/models/item_model.dart';
import 'package:healthmubarak/features/admin/items/providers/admin_items_provider.dart';
import 'package:healthmubarak/features/admin/presentation/admin_shell.dart';

class AdminItemsPage extends ConsumerWidget {
  const AdminItemsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsAsync = ref.watch(adminItemsListProvider);

    return Scaffold(
      appBar: buildAdminAppBar(context, title: 'Manage Items'),
      body: itemsAsync.when(
        data: (items) => _buildBody(context, ref, items),
        loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(
            child: Text('Error: $e',
                style:
                    AppTextStyles.bodyMedium.copyWith(color: AppColors.error))),
      ),
    );
  }

  Widget _buildBody(
      BuildContext context, WidgetRef ref, List<ItemModel> items) {
    return Column(
      children: [
        // Top Panel: Total Count & Add Button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Items',
                      style: AppTextStyles.labelMedium
                          .copyWith(color: AppColors.textSecondary)),
                  Text(items.length.toString(),
                      style: AppTextStyles.headlineLarge
                          .copyWith(color: AppColors.primary)),
                ],
              ),
              AppButton(
                label: 'Add New Item',
                icon: Icons.add_rounded,
                width: 150,
                height: 44,
                onPressed: () => context.go(AppRoutes.adminAddItem),
              ),
            ],
          ),
        ),

        // Items List
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    'No items found. Add your first item!',
                    style: AppTextStyles.bodyLarge
                        .copyWith(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) => _AdminItemCard(
                    index: i + 1,
                    item: items[i],
                    ref: ref,
                  ),
                ),
        ),
      ],
    );
  }
}

class _AdminItemCard extends StatelessWidget {
  final int index;
  final ItemModel item;
  final WidgetRef ref;

  const _AdminItemCard({
    required this.index,
    required this.item,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final opacity = item.isVisible ? 1.0 : 0.5;

    return Opacity(
      opacity: opacity,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.isVisible
                ? AppColors.border
                : AppColors.error.withOpacity(0.3),
            width: item.isVisible ? 1 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Serial Number badge
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$index',
                    style: AppTextStyles.labelMedium
                        .copyWith(color: AppColors.textSecondary),
                  ),
                ),
                const SizedBox(width: 12),

                // Image
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 60,
                    height: 60,
                    color: AppColors.surfaceVariant,
                    child: item.imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: item.imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => const Center(
                              child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2)),
                            ),
                            errorWidget: (_, __, ___) => const Icon(
                                Icons.image_not_supported_rounded,
                                color: AppColors.textHint),
                          )
                        : const Icon(Icons.fastfood_rounded,
                            color: AppColors.textHint, size: 28),
                  ),
                ),
                const SizedBox(width: 12),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              style: AppTextStyles.headlineSmall
                                  .copyWith(color: AppColors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!item.isVisible)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.error.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'HIDDEN',
                                style: AppTextStyles.labelSmall
                                    .copyWith(color: AppColors.error),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹${item.basePrice.toStringAsFixed(0)} / ${item.baseQuantity} ${item.unit}',
                        style: AppTextStyles.labelMedium
                            .copyWith(color: AppColors.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.description,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),

            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _ActionButton(
                  icon: item.isVisible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  label: item.isVisible ? 'Hide' : 'Show',
                  color: item.isVisible ? AppColors.warning : AppColors.success,
                  onTap: () => _toggleVisibility(context),
                ),
                const SizedBox(width: 12),
                _ActionButton(
                  icon: Icons.edit_rounded,
                  label: 'Edit',
                  color: AppColors.info,
                  onTap: () => context.go(
                      AppRoutes.adminEditItem.replaceFirst(':itemId', item.id)),
                ),
                const SizedBox(width: 12),
                _ActionButton(
                  icon: Icons.delete_rounded,
                  label: 'Delete',
                  color: AppColors.error,
                  onTap: () => _deleteItem(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleVisibility(BuildContext context) async {
    final action = item.isVisible ? 'Hide' : 'Display';
    final ok = await showConfirmDialog(
      context,
      title: '$action Item',
      message: 'Are you sure you want to $action "${item.name}"?',
      confirmLabel: 'Yes, $action',
      confirmColor: item.isVisible ? AppColors.warning : AppColors.success,
    );
    if (ok) {
      ref
          .read(adminItemsProvider.notifier)
          .toggleItemVisibility(item.id, !item.isVisible);
    }
  }

  Future<void> _deleteItem(BuildContext context) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Item',
      message:
          'Are you sure you want to permanently delete "${item.name}"? This cannot be undone.',
      isDanger: true,
      confirmLabel: 'Delete Permanently',
    );
    if (ok) {
      ref.read(adminItemsProvider.notifier).deleteItem(item.id);
    }
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTextStyles.labelMedium.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
