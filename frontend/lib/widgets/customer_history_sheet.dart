import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/analytics_model.dart';
import '../models/booking_model.dart';
import '../providers/booking_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import 'state_views.dart';
import 'status_badge.dart';

Future<void> showCustomerHistorySheet(
  BuildContext context, {
  required int userId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _CustomerHistorySheet(userId: userId),
  );
}

class _CustomerHistorySheet extends StatefulWidget {
  const _CustomerHistorySheet({required this.userId});

  final int userId;

  @override
  State<_CustomerHistorySheet> createState() => _CustomerHistorySheetState();
}

class _CustomerHistorySheetState extends State<_CustomerHistorySheet> {
  bool _loading = true;
  String? _error;
  CustomerHistory? _history;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final history = await context
          .read<BookingProvider>()
          .fetchCustomerHistory(widget.userId);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _history = history;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(heightFactor: 0.85, child: _buildBody(context));
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const LoadingView(message: 'Loading attendance history…');
    }
    if (_error != null && _history == null) {
      return ErrorView(message: _error!, onRetry: _load);
    }
    final history = _history!;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Attendance history', style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(history.name, style: textTheme.titleMedium),
                    if (history.email.isNotEmpty)
                      Text(
                        history.email,
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusBadge.attendance(history.flagStatus),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _HistoryStat(
                  label: 'Total',
                  value: history.totalBookings,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _HistoryStat(
                  label: 'Completed',
                  value: history.completed,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _HistoryStat(
                  label: 'Cancelled',
                  value: history.cancelled,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _HistoryStat(label: 'No-shows', value: history.noShows),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Recent bookings', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: history.bookings.isEmpty
                ? Text(
                    'No bookings yet.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                : ListView.separated(
                    itemCount: history.bookings.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) =>
                        _HistoryBookingTile(booking: history.bookings[index]),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryStat extends StatelessWidget {
  const _HistoryStat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text('$value', style: textTheme.titleLarge),
        ],
      ),
    );
  }
}

class _HistoryBookingTile extends StatelessWidget {
  const _HistoryBookingTile({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final slot = booking.slot;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot == null
                      ? 'Slot details unavailable'
                      : formatTimeRange(slot.startTime, slot.endTime),
                  style: textTheme.titleMedium,
                ),
                if (slot != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    formatSlotDate(slot.date),
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusBadge.booking(booking.status),
        ],
      ),
    );
  }
}
