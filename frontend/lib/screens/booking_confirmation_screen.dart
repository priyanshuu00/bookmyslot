import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/organization_model.dart';
import '../models/slot_model.dart';
import '../providers/booking_provider.dart';
import '../providers/organization_provider.dart';
import '../providers/slot_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/session_mode_badge.dart';
import '../widgets/slot_price_pill.dart';
import '../widgets/status_badge.dart';
import 'booking_history_screen.dart';

class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({super.key, required this.slot});

  final Slot slot;

  @override
  State<BookingConfirmationScreen> createState() =>
      _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  bool _submitting = false;
  String? _error;
  OrganizationModel? _organization;

  @override
  void initState() {
    super.initState();
    _organization = widget.slot.organization;
    final orgId = widget.slot.organizationId ?? widget.slot.organization?.id;
    if (orgId != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _loadOrganization(orgId),
      );
    }
  }

  Future<void> _loadOrganization(int orgId) async {
    try {
      final organization = await context
          .read<OrganizationProvider>()
          .fetchOrganization(orgId);
      if (mounted) setState(() => _organization = organization);
    } catch (_) {
      // Keep the embedded organization summary if the refresh fails.
    }
  }

  Future<void> _confirm() async {
    if (_submitting) return;
    final bookingProvider = context.read<BookingProvider>();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await bookingProvider.createBooking(slotId: widget.slot.id);
      HapticFeedback.lightImpact();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Booking confirmed. Find it under My Bookings.'),
          ),
        );
      navigator.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const BookingHistoryScreen()),
        (route) => route.isFirst,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final slot =
        context.watch<SlotProvider>().findById(widget.slot.id) ?? widget.slot;
    final isAvailable = slot.status == SlotStatus.available;
    final bannerMessage = !isAvailable
        ? 'This slot is no longer available. Please choose another slot.'
        : _error;
    final cutoffHours = _organization?.cancellationCutoffHours ?? 0;
    final policyNote = _organization?.cancellationPolicyNote?.trim() ?? '';
    final hasPolicy = cutoffHours > 0 || policyNote.isNotEmpty;
    final policyText = [
      if (cutoffHours > 0)
        'Free cancellation up to $cutoffHours hours before the appointment.',
      if (policyNote.isNotEmpty) policyNote,
    ].join('\n');
    final serviceName = slot.serviceName?.trim() ?? '';
    final formattedPrice = slot.formattedPrice;

    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Confirm booking')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 20,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Selected slot',
                                    style: textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              formatSlotDate(slot.date),
                              style: textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              formatTimeRange(slot.startTime, slot.endTime),
                              style: textTheme.titleLarge,
                            ),
                            if (serviceName.isNotEmpty ||
                                formattedPrice != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (serviceName.isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.sell_outlined,
                                          size: 18,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            serviceName,
                                            style: textTheme.bodyLarge,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (formattedPrice != null)
                                    SlotPricePill(label: formattedPrice),
                                ],
                              ),
                            ],
                            if (slot.organization != null &&
                                slot.organization!.name.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: [
                                  Icon(
                                    Icons.storefront_outlined,
                                    size: 18,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      slot.organization!.name,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                ],
                              ),
                              if (slot.organization!.address != null &&
                                  slot.organization!.address!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(left: 26),
                                  child: Text(
                                    slot.organization!.address!,
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                            ],
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                StatusBadge.slot(slot.status),
                                SessionModeBadge(isOnline: slot.isOnline),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Slots are first-come, first-served. Your booking is confirmed only after you tap Confirm booking and the request succeeds.',
                              style: textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasPolicy) ...[
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        key: const ValueKey('booking-policy-callout'),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer.withValues(
                            alpha: 0.55,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: scheme.primary.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.policy_outlined,
                              size: 20,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                policyText,
                                style: textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (bannerMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      ErrorBanner(message: bannerMessage),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: (_submitting || !isAvailable)
                          ? null
                          : _confirm,
                      child: _submitting
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Text('Confirming…'),
                              ],
                            )
                          : const Text('Confirm booking'),
                    ),
                    if (!isAvailable) ...[
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Choose another slot'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
