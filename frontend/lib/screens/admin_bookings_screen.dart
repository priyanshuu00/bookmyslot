import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/booking_model.dart';
import '../providers/booking_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/customer_history_sheet.dart';
import '../widgets/error_banner.dart';
import '../widgets/session_mode_badge.dart';
import '../widgets/status_badge.dart';
import '../widgets/state_views.dart';
import 'meeting_access_screen.dart';

class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key, this.embedded = false, this.onRefresh});

  /// Renders the bookings body without a Scaffold/AppBar for tab embedding.
  final bool embedded;

  /// Overrides the pull-to-refresh action when embedded.
  final Future<void> Function()? onRefresh;

  @override
  State<AdminBookingsScreen> createState() => AdminBookingsScreenState();
}

class AdminBookingsScreenState extends State<AdminBookingsScreen> {
  bool _loading = true;
  String? _error;
  List<Booking> _bookings = [];
  final Set<int> _updatingIds = {};
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBookings());
  }

  /// Reloads bookings without replacing the current content with a spinner.
  Future<void> refresh() => _loadBookings(showSpinner: false);

  Future<void> _loadBookings({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final bookings = await context.read<BookingProvider>().fetchAllBookings();
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _bookings = bookings;
        _error = null;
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

  Future<void> _updateStatus(Booking booking, BookingStatus status) async {
    final isComplete = status == BookingStatus.completed;
    final customer = booking.user?.name ?? 'this customer';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isComplete ? 'Mark as completed?' : 'Mark as no-show?'),
        content: Text(
          isComplete
              ? 'Mark the appointment for $customer as completed?'
              : 'Record a no-show for $customer? This will appear in their attendance history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isComplete ? 'Mark Completed' : 'Mark No-Show'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _updatingIds.add(booking.id);
      _error = null;
    });
    try {
      final updated = await context.read<BookingProvider>().updateBookingStatus(
        booking.id,
        status.apiValue,
      );
      HapticFeedback.lightImpact();
      if (!mounted) return;
      setState(() {
        _updatingIds.remove(booking.id);
        final index = _bookings.indexWhere((item) => item.id == updated.id);
        if (index != -1) _bookings[index] = updated;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isComplete
                  ? 'Booking marked completed.'
                  : 'Booking marked no-show.',
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _updatingIds.remove(booking.id);
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _openCustomerHistory(Booking booking) {
    return showCustomerHistorySheet(context, userId: booking.userId);
  }

  Future<void> _openMeeting(Booking booking) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MeetingAccessScreen(booking: booking),
      ),
    );
    if (!mounted) return;
    await _loadBookings(showSpinner: false);
  }

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(Theme.of(context).textTheme);
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('All bookings')),
      body: SafeArea(child: body),
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    if (_loading) return const LoadingView(message: 'Loading all bookings…');
    if (_error != null && _bookings.isEmpty) {
      return ErrorView(message: _error!, onRetry: _loadBookings);
    }
    if (_bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: widget.onRefresh ?? refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'No bookings yet',
              message: 'Bookings made by users will appear here with their contact details and slot time.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    ErrorBanner(message: _error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Text(
                    '${_bookings.length} '
                    '${_bookings.length == 1 ? 'booking' : 'bookings'}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final booking in _bookings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _AdminBookingCard(
                        booking: booking,
                        busy: _updatingIds.contains(booking.id),
                        onMarkCompleted: () =>
                            _updateStatus(booking, BookingStatus.completed),
                        onMarkNoShow: () =>
                            _updateStatus(booking, BookingStatus.noShow),
                        onOpenCustomer: booking.user == null
                            ? null
                            : () => _openCustomerHistory(booking),
                        onJoinMeeting:
                            booking.slot?.isOnline == true &&
                                (booking.status == BookingStatus.confirmed ||
                                    booking.status == BookingStatus.checkedIn)
                            ? () => _openMeeting(booking)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminBookingCard extends StatelessWidget {
  const _AdminBookingCard({
    required this.booking,
    required this.busy,
    required this.onMarkCompleted,
    required this.onMarkNoShow,
    this.onOpenCustomer,
    this.onJoinMeeting,
  });

  final Booking booking;
  final bool busy;
  final VoidCallback onMarkCompleted;
  final VoidCallback onMarkNoShow;
  final VoidCallback? onOpenCustomer;
  final VoidCallback? onJoinMeeting;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final slot = booking.slot;
    final user = booking.user;
    final userName = user?.name ?? 'Unknown user';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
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
                      if (onOpenCustomer == null)
                        Text(
                          userName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium,
                        )
                      else
                        InkWell(
                          onTap: busy ? null : onOpenCustomer,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    userName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.history,
                                  size: 16,
                                  color: scheme.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (user != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          user.email,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                StatusBadge.booking(booking.status),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            if (slot == null)
              Text(
                'Slot details unavailable',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              Text(
                formatTimeRange(slot.startTime, slot.endTime),
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                formatSlotDate(slot.date),
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SessionModeBadge(isOnline: slot.isOnline),
            ],
            if (onJoinMeeting != null) ...[
              const SizedBox(height: AppSpacing.md),
              FilledButton.tonalIcon(
                onPressed: busy ? null : onJoinMeeting,
                icon: const Icon(Icons.videocam_outlined),
                label: const Text('Join Online Session'),
              ),
            ],
            if (booking.status == BookingStatus.checkedIn) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: busy ? null : onMarkCompleted,
                icon: const Icon(Icons.task_alt),
                label: const Text('Mark Completed'),
              ),
            ] else if (booking.status == BookingStatus.confirmed) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: busy ? null : onMarkNoShow,
                icon: const Icon(Icons.person_off_outlined),
                label: const Text('Mark No-Show'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: busy ? null : onMarkCompleted,
                icon: const Icon(Icons.task_alt),
                label: const Text('Mark Completed'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
