import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/widgets/app_dialogs.dart';
import 'package:healthmubarak/core/widgets/app_text_field.dart';
import 'package:healthmubarak/features/admin/delivery_boy/providers/admin_delivery_boy_provider.dart';
import 'package:healthmubarak/features/admin/presentation/admin_shell.dart';

class AdminDeliveryBoyPage extends ConsumerWidget {
  const AdminDeliveryBoyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boysAsync = ref.watch(adminDeliveryBoysProvider);

    return Scaffold(
      appBar: buildAdminAppBar(context, title: 'Delivery Boys'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppButton(
              label: 'Add Delivery Boy',
              icon: Icons.person_add_rounded,
              onPressed: () => _showAddDialog(context, ref),
            ),
          ),
          Expanded(
            child: boysAsync.when(
              data: (boys) {
                if (boys.isEmpty) {
                  return const Center(
                      child: Text('No delivery boys added yet.'));
                }
                return ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: boys.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) {
                    final boy = boys[i];
                    final date = boy.createdAt != null
                        ? DateFormat('dd MMM yyyy').format(boy.createdAt!)
                        : 'Unknown';
                    // Has active session?
                    final isOnline = boy.activeDeviceId.isNotEmpty;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.primaryContainer,
                            child: Icon(Icons.delivery_dining_rounded,
                                color: AppColors.primary),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(boy.name,
                                        style: AppTextStyles.headlineSmall),
                                    const SizedBox(width: 8),
                                    if (isOnline)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.success
                                              .withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text('ONLINE',
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                                    color: AppColors.success)),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.phone_iphone_rounded,
                                        size: 14,
                                        color: AppColors.textSecondary),
                                    const SizedBox(width: 4),
                                    Text(boy.phone,
                                        style: AppTextStyles.bodySmall.copyWith(
                                            color: AppColors.textSecondary)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text('Added: $date',
                                    style: AppTextStyles.labelSmall
                                        .copyWith(color: AppColors.textHint)),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.phonelink_erase_rounded,
                                    color: AppColors.warning),
                                tooltip: 'Force Logout Device',
                                onPressed: () => _forceLogout(
                                    context, ref, boy.id, boy.name),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_rounded,
                                    color: AppColors.error),
                                tooltip: 'Delete Delivery Boy',
                                onPressed: () =>
                                    _deleteBoy(context, ref, boy.id, boy.name),
                              ),
                            ],
                          ),
                        ],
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
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final key = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Delivery Boy'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: nameCtrl,
                label: 'Full Name',
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: phoneCtrl,
                label: 'Mobile Number',
                hint: '9XXXXXXXXX',
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  if (v.length < 10) return 'Enter 10 digits';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      await ref.read(adminDeliveryBoyNotifierProvider.notifier).addDeliveryBoy(
            name: nameCtrl.text,
            phone: phoneCtrl.text,
          );
      if (context.mounted) showSuccessSnack(context, 'Delivery boy created!');
    }
  }

  Future<void> _forceLogout(
      BuildContext context, WidgetRef ref, String id, String name) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Force Logout',
      message: 'Are you sure you want to force logout $name from all devices?',
      confirmLabel: 'Force Logout',
      confirmColor: AppColors.warning,
    );
    if (ok) {
      ref.read(adminDeliveryBoyNotifierProvider.notifier).forceLogout(id);
    }
  }

  Future<void> _deleteBoy(
      BuildContext context, WidgetRef ref, String id, String name) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete Delivery Boy',
      message:
          'Are you sure you want to delete $name? This will immediately lock them out.',
      isDanger: true,
      confirmLabel: 'Delete',
    );
    if (ok) {
      ref.read(adminDeliveryBoyNotifierProvider.notifier).deleteDeliveryBoy(id);
    }
  }
}
