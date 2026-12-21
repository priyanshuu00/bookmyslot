import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/booking_model.dart';
import '../models/slot_model.dart';
import '../providers/booking_provider.dart';
import '../providers/slot_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import 'error_banner.dart';
import 'session_mode_badge.dart';
import 'slot_price_pill.dart';

/// Opens the reschedule picker for an upcoming [booking].
Future<Booking?> showRescheduleSlotSheet(
  BuildContext context, {
  required Booking booking,
}) {
  return showModalBottomSheet<Booking>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => RescheduleSlotSheet(booking: booking),
  );
}

class RescheduleSlotSheet extends StatefulWidget {
  const RescheduleSlotSheet({super.key, required this.booking});

  final Booking booking;

  @override
  State<RescheduleSlotSheet> createState() => _RescheduleSlotSheetState();
}

class _RescheduleSlotSheetState extends State<RescheduleSlotSheet> {
  bool _loading = true;
  String? _loadError;
  String? _submitError;
  List<Slot> _slots = [];
  int? _selectedSlotId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSlots());
  }

  Future<void> _loadSlots() async {
    final slot = widget.booking.slot;
    final organizationId = slot?.organizationId ?? slot?.organization?.id;
    if (organizationId == null) {
      setState(() {
        _loading = false;
        _loadError = 'Current appointment details are unavailable.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final fetched = await context.read<SlotProvider>().fetchSlots(
        status: SlotStatus.available,
        organizationId: organizationId,
      );
      if (!mounted) return;
      setState(() {
        _slots = fetched
            .where(
              (item) =>
                  item.status == SlotStatus.available &&
                  item.id != widget.booking.slotId,
            )
            .toList();
        _selectedSlotId = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _confirm() async {
    final newSlotId = _selectedSlotId;
    if (newSlotId == null || _submitting) return;
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<BookingProvider>();
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final updated = await provider.rescheduleBooking(
        bookingId: widget.booking.id,
        newSlotId: newSlotId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Appointment rescheduled.')),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final use24Hour = context.watch<ThemeProvider>().use24HourFormat;
    final booking = widget.booking;
    final limitReached = booking.rescheduledCount >= Booking.maxReschedules;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reschedule appointment', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  _CurrentBookingSummary(
                    booking: booking,
                    use24Hour: use24Hour,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Reschedules used: ${booking.rescheduledCount}/${Booking.maxReschedules}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: limitReached
                          ? scheme.error
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(child: _buildSlotList(textTheme, scheme, use24Hour)),
            if (_submitError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  0,
                ),
                child: ErrorBanner(message: _submitError!),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: FilledButton.icon(
                key: const ValueKey('confirm-reschedule'),
                onPressed:
                    _submitting || _selectedSlotId == null || limitReached
                    ? null
                    : _confirm,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.event_repeat),
                label: Text(
                  _submitting ? 'Rescheduling…' : 'Confirm Reschedule',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlotList(
    TextTheme textTheme,
    ColorScheme scheme,
    bool use24Hour,
  ) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ErrorBanner(message: _loadError!),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: _loadSlots,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (_slots.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          'No other available slots for this business right now.',
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: _slots.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final slot = _slots[index];
        return _RescheduleSlotTile(
          slot: slot,
          selected: _selectedSlotId == slot.id,
          enabled: !_submitting,
          use24Hour: use24Hour,
          onTap: () => setState(() => _selectedSlotId = slot.id),
        );
      },
    );
  }
}

class _CurrentBookingSummary extends StatelessWidget {
  const _CurrentBookingSummary({
    required this.booking,
    required this.use24Hour,
  });

  final Booking booking;
  final bool use24Hour;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final slot = booking.slot;
    if (slot == null) {
      return Text(
        'Current appointment details are unavailable.',
        style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      );
    }
    final organizationName = slot.organization?.name;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CURRENT APPOINTMENT',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (organizationName != null && organizationName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(organizationName, style: textTheme.titleMedium),
          ],
          const SizedBox(height: 4),
          Text(
            '${formatSlotDate(slot.date)} · '
            '${formatTimeRange(slot.startTime, slot.endTime, use24Hour: use24Hour)}',
            style: textTheme.bodyMedium,
          ),
          if (slot.serviceName?.trim().isNotEmpty == true ||
              slot.formattedPrice != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (slot.serviceName?.trim().isNotEmpty == true)
                  Text(slot.serviceName!.trim(), style: textTheme.bodyMedium),
                if (slot.formattedPrice != null)
                  SlotPricePill(label: slot.formattedPrice!),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          SessionModeBadge(isOnline: slot.isOnline),
        ],
      ),
    );
  }
}

class _RescheduleSlotTile extends StatelessWidget {
  const _RescheduleSlotTile({
    required this.slot,
    required this.selected,
    required this.enabled,
    required this.use24Hour,
    required this.onTap,
  });

  final Slot slot;
  final bool selected;
  final bool enabled;
  final bool use24Hour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: ValueKey('reschedule-slot-${slot.id}'),
      color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatSlotDate(slot.date),
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatTimeRange(
                        slot.startTime,
                        slot.endTime,
                        use24Hour: use24Hour,
                      ),
                      style: textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SessionModeBadge(isOnline: slot.isOnline),
                        if (slot.serviceName?.trim().isNotEmpty == true)
                          Text(
                            slot.serviceName!.trim(),
                            style: textTheme.bodyMedium,
                          ),
                        if (slot.formattedPrice != null)
                          SlotPricePill(label: slot.formattedPrice!),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
