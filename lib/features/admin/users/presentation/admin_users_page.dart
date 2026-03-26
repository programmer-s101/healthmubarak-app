import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:healthmubarak/core/router/app_router.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/core/widgets/app_text_field.dart';
import 'package:healthmubarak/core/models/user_model.dart';
import 'package:healthmubarak/features/admin/users/providers/admin_users_provider.dart';
import 'package:healthmubarak/features/admin/presentation/admin_shell.dart';

class AdminUsersPage extends ConsumerStatefulWidget {
  const AdminUsersPage({super.key});

  @override
  ConsumerState<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends ConsumerState<AdminUsersPage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersListProvider);
    final adminState = ref.watch(adminUsersProvider);

    return Scaffold(
      appBar: buildAdminAppBar(context, title: 'Manage Users'),
      body: LoadingOverlay(
        isLoading: adminState.isLoading,
        message: 'Sending reminders...',
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.all(16),
              child: AppTextField(
                controller: _searchCtrl,
                label: 'Search Users',
                hint: 'Search by Name or +91 Phone',
                prefixIcon: Icons.search_rounded,
                onChanged: (val) =>
                    setState(() => _searchQuery = val.trim().toLowerCase()),
                suffix: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),

            // List
            Expanded(
              child: usersAsync.when(
                data: (users) {
                  final filtered = users.where((u) {
                    return u.name.toLowerCase().contains(_searchQuery) ||
                        u.phone.contains(_searchQuery);
                  }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        'No users found.',
                        style: AppTextStyles.bodyLarge
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (ctx, i) => _UserCard(user: filtered[i]),
                  );
                },
                loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary)),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showBulkReminderDialog(context, ref),
        label: const Text('Bulk Reminder'),
        icon: const Icon(Icons.message_rounded),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _showBulkReminderDialog(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Send Bulk Reminders?',
      message:
          'This will send WhatsApp billing alerts to ALL users with a negative balance. Continue?',
    );

    if (confirmed) {
      await ref.read(adminUsersProvider.notifier).sendWeeklyReminders();
      final state = ref.read(adminUsersProvider);
      if (state.hasError) {
        if (!context.mounted) return;
        showErrorSnack(context, 'Error: ${state.error}');
      } else {
        if (!context.mounted) return;
        showSuccessSnack(context, 'Reminders sent successfully!');
      }
    }
  }
}

class _UserCard extends ConsumerWidget {
  final UserModel user;
  const _UserCard({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeStatusColor =
        user.isActive ? AppColors.success : AppColors.error;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context
              .go(AppRoutes.adminUserProfile.replaceFirst(':userId', user.id)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar + Status indicator
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.primaryContainer,
                      child: Text(
                        user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                        style: AppTextStyles.headlineMedium
                            .copyWith(color: AppColors.primary),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: activeStatusColor,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.surface, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),

                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: AppTextStyles.headlineSmall
                            .copyWith(color: AppColors.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.phone_iphone_rounded,
                              size: 14, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            user.phone,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Bal: ₹${user.balance.toStringAsFixed(0)}',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: user.balance < 0
                              ? AppColors.error
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),

                // Quick Action: Call
                IconButton(
                  icon:
                      const Icon(Icons.call_rounded, color: AppColors.primary),
                  onPressed: () {
                    // In a real app, use url_launcher to dial
                    showSuccessSnack(context, 'Dialing ${user.phone}...');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
