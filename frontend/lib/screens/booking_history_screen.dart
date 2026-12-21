import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/booking_model.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/reschedule_slot_sheet.dart';
import '../widgets/session_mode_badge.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/slot_price_pill.dart';
import '../widgets/status_badge.dart';
import '../widgets/state_views.dart';
import 'available_slots_screen.dart';
import 'meeting_access_screen.dart';
import 'qr_ticket_screen.dart';

enum _BookingTab { upcoming, history }

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  _BookingTab _tab = _BookingTab.upcoming;
  bool _loading = true;
  String? _error;
  List<Booking> _upcoming = [];
  List<Booking> _history = [];
  int? _cancellingId;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBookings());
  }

  bool _isUpcoming(Booking booking) {
    final slot = booking.slot;
    if (booking.status != BookingStatus.confirmed || slot == null) {
      return false;
    }
    return slot.date.compareTo(todayIsoDate()) >= 0;
  }

  Future<void> _loadBookings({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        context.read<BookingProvider>().fetchMyBookings(filter: 'upcoming'),
        context.read<BookingProvider>().fetchMyBookings(filter: 'history'),
      ]);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _upcoming = results[0];
        // The backend's "history" filter returns every booking; keep the tabs
        // disjoint by moving still-upcoming confirmed bookings to Upcoming.
        _history = results[1].where((b) => !_isUpcoming(b)).toList();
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

  Future<void> _browseSlots() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AvailableSlotsScreen()),
    );
    if (!mounted) return;
    await _loadBookings();
  }

  bool _canOpenBooking(Booking booking) {
    final slot = booking.slot;
    if (slot == null || slot.date.compareTo(todayIsoDate()) < 0) return false;
    if (!slot.isOnline) return booking.status == BookingStatus.confirmed;
    return booking.status == BookingStatus.confirmed ||
        booking.status == BookingStatus.checkedIn;
  }

  Future<void> _openQrTicket(Booking booking) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => QrTicketScreen(booking: booking)),
    );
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

  Future<void> _openBookingAction(Booking booking) async {
    if (booking.slot?.isOnline ?? false) {
      await _openMeeting(booking);
    } else {
      await _openQrTicket(booking);
    }
  }

  Future<void> _openReschedule(Booking booking) async {
    HapticFeedback.lightImpact();
    await showRescheduleSlotSheet(context, booking: booking);
    if (!mounted) return;
    await _loadBookings(showSpinner: false);
  }

  Future<void> _confirmCancel(Booking booking) async {
    final slot = booking.slot;
    final use24Hour = context.read<ThemeProvider>().use24HourFormat;
    final details = slot == null
        ? 'This frees the slot for someone else. This cannot be undone.'
        : '${formatSlotDate(slot.date)}, '
              '${formatTimeRange(slot.startTime, slot.endTime, use24Hour: use24Hour)}\n\n'
              'This frees the slot for someone else. This cannot be undone.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: Text(details),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep booking'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final bookingProvider = context.read<BookingProvider>();
    setState(() {
      _cancellingId = booking.id;
      _error = null;
    });
    try {
      await bookingProvider.cancelBooking(booking.id);
      if (!mounted) return;
      setState(() => _cancellingId = null);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Booking cancelled. The slot is available again.'),
          ),
        );
      await _loadBookings(showSpinner: false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cancellingId = null;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: SafeArea(child: _buildBody(textTheme)),
    );
  }

  Widget _buildSkeleton() {
    return ListView(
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
                const SkeletonBox(width: double.infinity, height: 48),
                const SizedBox(height: AppSpacing.lg),
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  const _BookingSkeletonCard(),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    if (_loading) return _buildSkeleton();
    if (_error != null && _upcoming.isEmpty && _history.isEmpty) {
      return ErrorView(message: _error!, onRetry: _loadBookings);
    }

    final visible = _tab == _BookingTab.upcoming ? _upcoming : _history;
    final isCancelling = _cancellingId != null;

    return RefreshIndicator(
      onRefresh: () => _loadBookings(showSpinner: false),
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
                  SegmentedButton<_BookingTab>(
                    segments: const [
                      ButtonSegment(
                        value: _BookingTab.upcoming,
                        label: Text('Upcoming'),
                      ),
                      ButtonSegment(
                        value: _BookingTab.history,
                        label: Text('History'),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: isCancelling
                        ? null
                        : (selection) => setState(() => _tab = selection.first),
                    expandedInsets: EdgeInsets.zero,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    ErrorBanner(message: _error!),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  if (visible.isEmpty)
                    _tab == _BookingTab.upcoming
                        ? EmptyView(
                            icon: Icons.event_available_outlined,
                            title: 'No upcoming bookings',
                            message: 'When you book an available slot, your confirmed appointment will show up here.',
                            action: FilledButton.icon(
                              onPressed: _browseSlots,
                              icon: const Icon(Icons.search),
                              label: const Text('Browse available slots'),
                            ),
                          )
                        : const EmptyView(
                            icon: Icons.history,
                            title: 'No past bookings yet',
                            message: 'Past and cancelled appointments will appear here.',
                          )
                  else
                    for (final booking in visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _BookingCard(
                          booking: booking,
                          isCancelling: _cancellingId == booking.id,
                          isBusy: isCancelling,
                          onOpenBooking: _canOpenBooking(booking)
                              ? () => _openBookingAction(booking)
                              : null,
                          onReschedule:
                              _isUpcoming(booking) &&
                                  booking.rescheduledCount <
                                      Booking.maxReschedules
                              ? () => _openReschedule(booking)
                              : null,
                          onCancel: _isUpcoming(booking)
                              ? () => _confirmCancel(booking)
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

class _BookingSkeletonCard extends StatelessWidget {
  const _BookingSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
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
                      SkeletonBox(width: 130, height: 18),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBox(width: 100, height: 14),
                    ],
                  ),
                ),
                SizedBox(width: AppSpacing.md),
                SkeletonBox(
                  width: 78,
                  height: 24,
                  borderRadius: AppRadius.pill,
                ),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            SkeletonBox(width: double.infinity, height: 48),
          ],
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.isCancelling,
    required this.isBusy,
    required this.onOpenBooking,
    required this.onReschedule,
    required this.onCancel,
  });

  final Booking booking;
  final bool isCancelling;
  final bool isBusy;
  final VoidCallback? onOpenBooking;
  final VoidCallback? onReschedule;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final slot = booking.slot;
    final use24Hour = context.watch<ThemeProvider>().use24HourFormat;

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
                  child: slot == null
                      ? Text(
                          'Slot details unavailable',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatTimeRange(
                                slot.startTime,
                                slot.endTime,
                                use24Hour: use24Hour,
                              ),
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              formatSlotDate(slot.date),
                              style: textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            if (slot.serviceName?.trim().isNotEmpty == true ||
                                slot.formattedPrice != null) ...[
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (slot.serviceName?.trim().isNotEmpty ==
                                      true)
                                    Text(
                                      slot.serviceName!.trim(),
                                      style: textTheme.bodyMedium,
                                    ),
                                  if (slot.formattedPrice != null)
                                    SlotPricePill(label: slot.formattedPrice!),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            SessionModeBadge(isOnline: slot.isOnline),
                            if (slot.organization != null &&
                                slot.organization!.name.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.storefront_outlined,
                                    size: 16,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          slot.organization!.name,
                                          style: textTheme.bodyMedium,
                                        ),
                                        if (slot.organization!.address !=
                                                null &&
                                            slot
                                                .organization!
                                                .address!
                                                .isNotEmpty)
                                          Text(
                                            slot.organization!.address!,
                                            style: textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(width: AppSpacing.md),
                StatusBadge.booking(booking.status),
              ],
            ),
            if (onOpenBooking != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: isBusy ? null : onOpenBooking,
                icon: Icon(
                  (slot?.isOnline ?? false)
                      ? Icons.videocam_outlined
                      : Icons.qr_code_2,
                ),
                label: Text(
                  (slot?.isOnline ?? false)
                      ? 'Online Session'
                      : 'Show QR Ticket',
                ),
              ),
            ],
            if (onReschedule != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                key: ValueKey('reschedule-booking-${booking.id}'),
                onPressed: isBusy ? null : onReschedule,
                icon: const Icon(Icons.event_repeat),
                label: const Text('Reschedule'),
              ),
            ],
            if (onCancel != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: isBusy ? null : onCancel,
                icon: isCancelling
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.close),
                label: Text(isCancelling ? 'Cancelling…' : 'Cancel booking'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
