import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/booking_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/slot_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/recommended_slot_card.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/status_badge.dart';
import '../widgets/theme_mode_button.dart';
import 'available_slots_screen.dart';
import 'booking_history_screen.dart';
import 'qr_ticket_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  Booking? _nextBooking;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNextBooking(showSpinner: false);
      _loadRecommendations();
    });
  }

  Future<void> _loadRecommendations() async {
    try {
      await context.read<SlotProvider>().fetchRecommendations(limit: 3);
    } catch (_) {
      // Recommendations are supplementary; keep the home screen usable.
    }
  }

  Future<void> _loadNextBooking({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final upcoming = await context.read<BookingProvider>().fetchMyBookings(
        filter: 'upcoming',
      );
      if (!mounted || requestId != _requestId) return;
      final candidates =
          upcoming
              .where(
                (b) => b.status == BookingStatus.confirmed && b.slot != null,
              )
              .toList()
            ..sort((a, b) {
              final byDate = a.slot!.date.compareTo(b.slot!.date);
              return byDate != 0
                  ? byDate
                  : a.slot!.startTime.compareTo(b.slot!.startTime);
            });
      setState(() {
        _nextBooking = candidates.isEmpty ? null : candidates.first;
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

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (!mounted) return;
    await Future.wait([_loadNextBooking(), _loadRecommendations()]);
  }

  Future<void> _openQrTicket(Booking booking) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => QrTicketScreen(booking: booking)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final slotProvider = context.watch<SlotProvider>();
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final firstName = _firstName(user);

    return Scaffold(
      appBar: AppBar(
        title: const Text('BookMySlot'),
        actions: [
          const ThemeModeButton(),
          TextButton(
            onPressed: () => context.read<AuthProvider>().logout(),
            child: const Text('Sign out'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => Future.wait([
            _loadNextBooking(showSpinner: false),
            _loadRecommendations(),
          ]),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.lg,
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
                      Text(
                        'Hello, $firstName',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Ready to book your next appointment?',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _buildNextAppointmentCard(textTheme, scheme),
                      if (slotProvider.recommendations.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _buildRecommendedSection(
                          slotProvider,
                          textTheme,
                          scheme,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      _QuickActionCard(
                        icon: Icons.event_available_outlined,
                        title: 'Available Slots',
                        subtitle: 'Browse open times and book one',
                        onTap: () => _open(const AvailableSlotsScreen()),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _QuickActionCard(
                        icon: Icons.receipt_long_outlined,
                        title: 'My Bookings',
                        subtitle: 'View upcoming and past appointments',
                        onTap: () => _open(const BookingHistoryScreen()),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendedSection(
    SlotProvider slotProvider,
    TextTheme textTheme,
    ColorScheme scheme,
  ) {
    final recommendations = slotProvider.recommendations;
    final bucket = slotProvider.preferredTimeBucket;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Recommended for you', style: textTheme.titleLarge),
        if (bucket != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Based on your ${bucket.toLowerCase()} bookings',
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (var i = 0; i < recommendations.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                RecommendedSlotCard(
                      recommendation: recommendations[i],
                      onReturn: _loadRecommendations,
                    )
                    .animate(delay: (i * 45).ms)
                    .fadeIn(duration: 240.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: 0.08,
                      end: 0,
                      duration: 240.ms,
                      curve: Curves.easeOutCubic,
                    ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNextAppointmentCard(TextTheme textTheme, ColorScheme scheme) {
    if (_loading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 120, height: 16),
              SizedBox(height: AppSpacing.md),
              SkeletonBox(width: 190, height: 28),
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(width: 140, height: 16),
              SizedBox(height: AppSpacing.lg),
              SkeletonBox(width: double.infinity, height: 48),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorBanner(message: _error!),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _loadNextBooking,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      );
    }

    final booking = _nextBooking;
    final slot = booking?.slot;
    if (booking == null || slot == null) {
      return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No upcoming appointments',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Book an available slot and your next confirmed appointment will show up here.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
          .animate()
          .fadeIn(duration: 260.ms, curve: Curves.easeOut)
          .slideY(
            begin: 0.06,
            end: 0,
            duration: 260.ms,
            curve: Curves.easeOutCubic,
          );
    }

    return Card(
          color: scheme.primaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        'Next appointment',
                        style: textTheme.titleMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusBadge.booking(booking.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  formatTimeRange(slot.startTime, slot.endTime),
                  style: textTheme.headlineMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  formatSlotDate(slot.date),
                  style: textTheme.bodyLarge?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () => _openQrTicket(booking),
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('Show QR Ticket'),
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 260.ms, curve: Curves.easeOut)
        .slideY(
          begin: 0.06,
          end: 0,
          duration: 260.ms,
          curve: Curves.easeOutCubic,
        );
  }
}

String _firstName(User user) {
  final trimmed = user.name.trim();
  if (trimmed.isEmpty) return 'there';
  return trimmed.split(RegExp(r'\s+')).first;
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
