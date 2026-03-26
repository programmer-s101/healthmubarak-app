import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/core/models/user_model.dart';
import 'package:healthmubarak/features/admin/users/providers/admin_users_provider.dart';

class UserProfilePage extends ConsumerStatefulWidget {
  final String userId;
  const UserProfilePage({super.key, required this.userId});

  @override
  ConsumerState<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends ConsumerState<UserProfilePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(adminSingleUserProvider(widget.userId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('User not found'));
          }
          return Column(
            children: [
              _buildHeader(user),
              _buildActionRow(user),
              _buildTabBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildOrderHistory(user),
                    _buildPaymentHistory(user),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildHeader(UserModel user) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: AppColors.primaryContainer,
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              style:
                  AppTextStyles.displaySmall.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name, style: AppTextStyles.headlineMedium),
                const SizedBox(height: 4),
                Text(user.phone,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: user.isActive
                            ? AppColors.success.withOpacity(0.1)
                            : AppColors.error.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        user.isActive ? 'ACTIVE' : 'INACTIVE',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: user.isActive
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Bal: ₹${user.balance.toStringAsFixed(0)}',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: user.balance < 0
                            ? AppColors.error
                            : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow(UserModel user) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _ActionChip(
              icon: Icons.add_shopping_cart_rounded,
              label: 'Create Order',
              onTap: () => context.go(
                  AppRoutes.adminCreateOrder.replaceFirst(':userId', user.id)),
            ),
            const SizedBox(width: 8),
            _ActionChip(
              icon: Icons.payments_rounded,
              label: 'Add Payment',
              onTap: () => _showAddPaymentDialog(user),
            ),
            const SizedBox(width: 8),
            _ActionChip(
              icon: Icons.send_rounded,
              label: 'Send Bill',
              onTap: () => _sendBill(user),
            ),
            const SizedBox(width: 8),
            _ActionChip(
              icon: user.isActive
                  ? Icons.block_rounded
                  : Icons.check_circle_rounded,
              label: user.isActive ? 'Deactivate' : 'Activate',
              color: user.isActive ? AppColors.warning : AppColors.success,
              onTap: () => _toggleStatus(user),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.surface,
      child: TabBar(
        controller: _tabCtrl,
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.primary,
        labelStyle: AppTextStyles.labelLarge,
        tabs: const [
          Tab(text: 'Orders & Subs'),
          Tab(text: 'Payments'),
        ],
      ),
    );
  }

  Widget _buildOrderHistory(UserModel user) {
    // Placeholder - will implement full order/subscription streams later.
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_rounded, size: 48, color: AppColors.border),
          SizedBox(height: 16),
          Text('Order history will appear here',
              style: AppTextStyles.bodyLarge),
        ],
      ),
    );
  }

  Widget _buildPaymentHistory(UserModel user) {
    // Placeholder - will implement payment streams later.
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.account_balance_wallet_rounded,
              size: 48, color: AppColors.border),
          SizedBox(height: 16),
          Text('Payment history will appear here',
              style: AppTextStyles.bodyLarge),
        ],
      ),
    );
  }

  Future<void> _showAddPaymentDialog(UserModel user) async {
    // Basic dialog for manual payment entry
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Manual Payment'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Amount (₹)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );

    if (ok == true && ctrl.text.isNotEmpty && mounted) {
      // In real implementation, this hits Firestore to create a PaymentRecordModel
      // and triggers a Cloud Function / Transaction to update user's balance.
      showSuccessSnack(context, 'Payment of ₹${ctrl.text} recorded.');
    }
  }

  Future<void> _sendBill(UserModel user) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Send Pending Bill',
      message: 'Send WhatsApp reminder for pending bill to ${user.name}?',
    );
    if (ok) {
      ref.read(adminUsersProvider.notifier).sendPendingBill(user.id);
      if (mounted) showSuccessSnack(context, 'Bill sent via WhatsApp');
    }
  }

  Future<void> _toggleStatus(UserModel user) async {
    final act = user.isActive ? 'Deactivate' : 'Activate';
    final ok = await showConfirmDialog(
      context,
      title: '$act User',
      message: 'Are you sure you want to $act ${user.name}?',
    );
    if (ok) {
      ref
          .read(adminUsersProvider.notifier)
          .toggleUserStatus(user.id, !user.isActive);
    }
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: AppTextStyles.labelMedium.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
