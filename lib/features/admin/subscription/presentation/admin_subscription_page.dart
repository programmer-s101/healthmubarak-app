import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_text_field.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/features/admin/subscription/providers/admin_subscription_provider.dart';
import 'package:healthmubarak/features/admin/presentation/admin_shell.dart';

class AdminSubscriptionPage extends ConsumerStatefulWidget {
  const AdminSubscriptionPage({super.key});

  @override
  ConsumerState<AdminSubscriptionPage> createState() =>
      _AdminSubscriptionPageState();
}

class _AdminSubscriptionPageState extends ConsumerState<AdminSubscriptionPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAdminAppBar(context, title: 'Subscriptions'),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            child: TabBar(
              controller: _tabCtrl,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelPadding: const EdgeInsets.symmetric(vertical: 12),
              tabs: const [
                Tab(text: 'Profiles'),
                Tab(text: 'Routes'),
                Tab(text: 'Bulk Bill'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildProfilesTab(),
                _buildRoutesTab(),
                _buildBulkBillTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilesTab() {
    final subsAsync = ref.watch(adminSubscriptionsProvider);

    return subsAsync.when(
      data: (subs) {
        if (subs.isEmpty) {
          return const Center(child: Text('No active subscriptions.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: subs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (ctx, i) {
            final sub = subs[i];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(sub.userName, style: AppTextStyles.titleMedium),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(sub.route,
                            style: AppTextStyles.labelMedium
                                .copyWith(color: AppColors.primary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('${sub.itemName} - ${sub.quantity} ${sub.unit}',
                      style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.cancel_rounded,
                            color: AppColors.error, size: 18),
                        label: Text('Stop',
                            style: AppTextStyles.labelMedium
                                .copyWith(color: AppColors.error)),
                        onPressed: () => _stopSub(sub.id, sub.userName),
                      ),
                    ],
                  )
                ],
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Future<void> _stopSub(String id, String name) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Stop Subscription',
      message: 'Are you sure you want to stop the subscription for $name?',
      isDanger: true,
      confirmLabel: 'Stop Subscription',
    );
    if (ok) {
      ref.read(adminSubscriptionNotifierProvider.notifier).stopSubscription(id);
    }
  }

  Widget _buildRoutesTab() {
    final routesAsync = ref.watch(adminRoutesProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: AppButton(
            label: 'Add New Route',
            icon: Icons.add_rounded,
            onPressed: () => _showAddRouteDialog(context),
          ),
        ),
        Expanded(
          child: routesAsync.when(
            data: (routes) {
              if (routes.isEmpty) {
                return const Center(child: Text('No routes created yet.'));
              }
              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: routes.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (ctx, i) {
                  final route = routes[i];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(route.name, style: AppTextStyles.bodyLarge),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.error),
                      onPressed: () => _deleteRoute(route.id, route.name),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
        ),
      ],
    );
  }

  Future<void> _showAddRouteDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Route'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'e.g. Kondapur Phase 1'),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add')),
        ],
      ),
    );
    if (ok == true && ctrl.text.isNotEmpty && mounted) {
      ref.read(adminSubscriptionNotifierProvider.notifier).addRoute(ctrl.text);
    }
  }

  Future<void> _deleteRoute(String id, String name) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Route',
      message: 'Are you sure you want to delete "$name"?',
      isDanger: true,
    );
    if (ok) {
      ref.read(adminSubscriptionNotifierProvider.notifier).deleteRoute(id);
    }
  }

  Widget _buildBulkBillTab() {
    final ctrl = TextEditingController(
      text:
          'Hello [Customer Name],\nYour total pending amount is ₹[Balance]. Please clear the payment at the earliest.\n\nUPI: [UPI ID]\nPhone: [Phone Number]',
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Send Bill to All (Pending Balances)',
              style: AppTextStyles.headlineSmall),
          const SizedBox(height: 12),
          Text(
            'This action will automatically gather all users with a negative balance (pending dues), append their current active subscription and pending orders total, and send a WhatsApp message to each.',
            style: AppTextStyles.bodyMedium
                .copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          AppTextField(
            controller: ctrl,
            label: 'Message Template',
            maxLines: 6,
          ),
          const SizedBox(height: 8),
          Text(
            'Variables like [Customer Name] and [Balance] will be replaced automatically.',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 32),
          AppButton(
            label: 'Send WhatsApp Bills to All',
            icon: Icons.send_rounded,
            backgroundColor: AppColors.success,
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Send Bulk Bills',
                message:
                    'Are you sure you want to send WhatsApp bills to ALL users with pending balances? This cannot be undone.',
                confirmLabel: 'Send Bills',
              );
              if (ok && mounted) {
                ref
                    .read(adminSubscriptionNotifierProvider.notifier)
                    .sendBillToAll(ctrl.text);
                showSuccessSnack(context, 'Bulk bill generation queued!');
              }
            },
          ),
        ],
      ),
    );
  }
}
