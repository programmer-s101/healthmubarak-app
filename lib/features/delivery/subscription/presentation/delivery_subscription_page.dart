import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:healthmubarak/core/theme/theme.dart';
import 'package:healthmubarak/core/widgets/app_button.dart';
import 'package:healthmubarak/core/models/subscription_model.dart';
// Using RouteModel here
import 'package:healthmubarak/features/admin/subscription/providers/admin_subscription_provider.dart'; // to fetch routes list
import 'package:healthmubarak/features/delivery/subscription/providers/delivery_provider.dart';

class DeliverySubscriptionPage extends ConsumerStatefulWidget {
  const DeliverySubscriptionPage({super.key});

  @override
  ConsumerState<DeliverySubscriptionPage> createState() =>
      _DeliverySubscriptionPageState();
}

class _DeliverySubscriptionPageState
    extends ConsumerState<DeliverySubscriptionPage> {
  DateTime _selectedDate = DateTime.now();
  String? _selectedRouteId;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Filter Header ──
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            children: [
              _buildRouteSelector(),
              const SizedBox(height: 16),
              _buildDateSelector(),
            ],
          ),
        ),

        // ── Subscriptions List ──
        Expanded(
          child: _selectedRouteId == null
              ? Center(
                  child: Text(
                    'Please select a route to view subscriptions',
                    style: AppTextStyles.bodyLarge
                        .copyWith(color: AppColors.textSecondary),
                  ),
                )
              : _buildList(),
        ),
      ],
    );
  }

  Widget _buildRouteSelector() {
    final routesAsync =
        ref.watch(adminRoutesProvider); // Reuse admin routes stream for now

    return routesAsync.when(
      data: (routes) {
        if (routes.isEmpty)
          return const Text('No routes available. Admin must create them.');
        return DropdownButtonFormField<String>(
          initialValue: _selectedRouteId,
          hint: const Text('Select Route'),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceVariant,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
          ),
          items: routes
              .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
              .toList(),
          onChanged: (val) => setState(() => _selectedRouteId = val),
        );
      },
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Error loading routes: $e'),
    );
  }

  Widget _buildDateSelector() {
    final dateFormat = DateFormat('EEEE, dd MMM yyyy').format(_selectedDate);
    final isToday = DateTime.now().difference(_selectedDate).inDays == 0 &&
        DateTime.now().day == _selectedDate.day;

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isToday ? 'Today' : 'Selected Date',
                          style: AppTextStyles.labelSmall
                              .copyWith(color: AppColors.textSecondary)),
                      Text(dateFormat, style: AppTextStyles.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        AppButton(
          label: 'Change',
          icon: Icons.edit_calendar_rounded,
          isOutlined: true,
          width: 100,
          onPressed: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _selectedDate,
              firstDate: DateTime.now().subtract(const Duration(
                  days: 30)), // Allow backdated entries up to 30 days
              lastDate: DateTime.now(), // Max date is today
            );
            if (date != null) {
              setState(() => _selectedDate = date);
            }
          },
        ),
      ],
    );
  }

  Widget _buildList() {
    // 1. Fetch active subscriptions for this route
    final subsAsync =
        ref.watch(deliverySubscriptionsByRouteProvider(_selectedRouteId!));
    // 2. Fetch today's confirmed entries for this route+date
    final entriesAsync =
        ref.watch(deliveryEntriesProvider((_selectedRouteId!, _selectedDate)));

    return subsAsync.when(
      data: (subscriptions) {
        if (subscriptions.isEmpty) {
          return const Center(
            child: Text('No active subscriptions found for this route.',
                style: AppTextStyles.bodyLarge),
          );
        }

        return entriesAsync.when(
          data: (entries) {
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: subscriptions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, i) {
                final sub = subscriptions[i];
                // Check if an entry already exists for this subscription today
                final existingEntry = entries
                    .where((e) => e.subscriptionId == sub.id)
                    .firstOrNull;

                return _DeliveryTaskCard(
                  subscription: sub,
                  targetDate: _selectedDate,
                  existingEntry: existingEntry,
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error loading entries: $e')),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading subs: $e')),
    );
  }
}

class _DeliveryTaskCard extends ConsumerStatefulWidget {
  final SubscriptionModel subscription;
  final DateTime targetDate;
  final SubscriptionEntryModel? existingEntry;

  const _DeliveryTaskCard({
    required this.subscription,
    required this.targetDate,
    required this.existingEntry,
  });

  @override
  ConsumerState<_DeliveryTaskCard> createState() => _DeliveryTaskCardState();
}

class _DeliveryTaskCardState extends ConsumerState<_DeliveryTaskCard> {
  late double _qty;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _qty = widget.existingEntry?.quantity ?? widget.subscription.quantity;
  }

  @override
  void didUpdateWidget(covariant _DeliveryTaskCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.existingEntry != oldWidget.existingEntry ||
        widget.subscription != oldWidget.subscription) {
      _qty = widget.existingEntry?.quantity ?? widget.subscription.quantity;
    }
  }

  Future<void> _submitEntry() async {
    setState(() => _isSaving = true);
    await ref.read(deliveryNotifierProvider.notifier).saveEntry(
          subscription: widget.subscription,
          targetDate: widget.targetDate,
          adjustedQty: _qty,
          existingEntryId: widget.existingEntry?.id,
        );
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final sub = widget.subscription;
    final isDone = widget.existingEntry != null;

    return Container(
      decoration: BoxDecoration(
        color: isDone ? AppColors.success.withOpacity(0.05) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDone ? AppColors.success : AppColors.border,
          width: isDone ? 2 : 1,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(sub.userName, style: AppTextStyles.headlineSmall),
              if (isDone)
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.success),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.phone_iphone_rounded,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(sub.userPhone,
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Text('${sub.itemName} (Default: ${sub.quantity} ${sub.unit})',
              style: AppTextStyles.bodyMedium),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Delivered Qty:'),
              const SizedBox(width: 8),

              // Qty Adjuster
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_rounded,
                          size: 20, color: AppColors.primary),
                      onPressed: () {
                        if (_qty > 0)
                          setState(() => _qty -=
                              1); // Mock 1 step for now. Real implementation depends on Item settings (hard to fetch quickly inside list).
                      },
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        _qty.toStringAsFixed(1),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.titleMedium,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_rounded,
                          size: 20, color: AppColors.primary),
                      onPressed: () {
                        setState(() => _qty += 1);
                      },
                    ),
                  ],
                ),
              ),
              const Spacer(),

              // Save button
              if (_isSaving)
                const Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else
                AppButton(
                  label: isDone ? 'Update' : 'Confirm',
                  width: 100,
                  height: 40,
                  backgroundColor: isDone ? AppColors.info : AppColors.success,
                  onPressed: _submitEntry,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
