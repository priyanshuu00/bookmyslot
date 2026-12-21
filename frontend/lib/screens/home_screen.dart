import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/booking_model.dart';
import '../models/organization_model.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/organization_provider.dart';
import '../providers/slot_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/recommended_slot_card.dart';
import '../widgets/reschedule_slot_sheet.dart';
import '../widgets/session_mode_badge.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/slot_price_pill.dart';
import '../widgets/status_badge.dart';
import 'available_slots_screen.dart';
import 'booking_history_screen.dart';
import 'meeting_access_screen.dart';
import 'organization_detail_screen.dart';
import 'qr_ticket_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;
  Booking? _nextBooking;
  int _requestId = 0;
  OrganizationCategory? _category;
  bool _organizationsLoading = true;
  String? _organizationsError;
  int _organizationsRequestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNextBooking(showSpinner: false);
      _loadRecommendations();
      _loadOrganizations();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecommendations() async {
    try {
      await context.read<SlotProvider>().fetchRecommendations(limit: 3);
    } catch (_) {
      // Recommendations are supplementary; keep the home screen usable.
    }
  }

  Future<void> _loadOrganizations({OrganizationCategory? category}) async {
    final requestId = ++_organizationsRequestId;
    final selected = category ?? _category;
    setState(() {
      _organizationsLoading = true;
      _organizationsError = null;
    });
    try {
      await context.read<OrganizationProvider>().fetchOrganizations(
        query: _searchController.text,
        category: selected?.apiValue,
      );
      if (!mounted || requestId != _organizationsRequestId) return;
      setState(() => _organizationsLoading = false);
    } catch (error) {
      if (!mounted || requestId != _organizationsRequestId) return;
      setState(() {
        _organizationsLoading = false;
        _organizationsError = error.toString().replaceFirst('Exception: ', '');
      });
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
    await Future.wait([
      _loadNextBooking(showSpinner: false),
      _loadRecommendations(),
      _loadOrganizations(),
    ]);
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
    await _loadNextBooking(showSpinner: false);
  }

  Future<void> _openReschedule(Booking booking) async {
    HapticFeedback.lightImpact();
    await showRescheduleSlotSheet(context, booking: booking);
    if (!mounted) return;
    await _loadNextBooking(showSpinner: false);
  }

  Future<void> _openOrganization(OrganizationModel organization) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrganizationDetailScreen(organization: organization),
      ),
    );
    if (!mounted) return;
    await Future.wait([
      _loadNextBooking(showSpinner: false),
      _loadRecommendations(),
      _loadOrganizations(),
    ]);
  }

  void _selectCategory(OrganizationCategory? category) {
    HapticFeedback.lightImpact();
    setState(() => _category = category);
    _loadOrganizations(category: category);
  }

  Future<void> _openSettings() async {
    HapticFeedback.lightImpact();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  Future<void> _openBusinessCodeDialog() async {
    HapticFeedback.lightImpact();
    final organization = await showDialog<OrganizationModel>(
      context: context,
      builder: (_) => const _EnterBusinessCodeDialog(),
    );
    if (!mounted || organization == null) return;
    await _openOrganization(organization);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final slotProvider = context.watch<SlotProvider>();
    final organizationProvider = context.watch<OrganizationProvider>();
    final organizations = organizationProvider.organizations;
    final use24Hour = context.watch<ThemeProvider>().use24HourFormat;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final firstName = _firstName(user);

    return Scaffold(
      appBar: AppBar(
        title: const Text('BookMySlot'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => Future.wait([
            _loadNextBooking(showSpinner: false),
            _loadRecommendations(),
            _loadOrganizations(),
          ]),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(user, firstName, textTheme, scheme),
                    const SizedBox(height: AppSpacing.sm),
                    _QuickLinkCard(
                      icon: Icons.event_available_outlined,
                      title: 'Available Slots',
                      subtitle: 'Browse open times from every business',
                      onTap: () => _open(const AvailableSlotsScreen()),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _buildNextAppointmentCard(
                      textTheme,
                      scheme,
                      use24Hour: use24Hour,
                      onOpenBookings: () => _open(const BookingHistoryScreen()),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Search & Discover', style: textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            onChanged: (_) => _loadOrganizations(),
                            decoration: const InputDecoration(
                              hintText: 'Search clinics, salons, cities...',
                              prefixIcon: Icon(Icons.search),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        OutlinedButton.icon(
                          key: const ValueKey('enter-business-code'),
                          onPressed: _openBusinessCodeDialog,
                          icon: const Icon(
                            Icons.confirmation_number_outlined,
                            size: 18,
                          ),
                          label: const Text('Enter Code'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 56),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All'),
                            selected: _category == null,
                            onSelected: (_) => _selectCategory(null),
                          ),
                          for (final category
                              in OrganizationCategory.values) ...[
                            const SizedBox(width: AppSpacing.sm),
                            ChoiceChip(
                              label: Text(category.apiValue),
                              selected: _category == category,
                              onSelected: (_) => _selectCategory(category),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildOrganizations(organizations, textTheme, scheme),
                    if (slotProvider.recommendations.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _buildRecommendedSection(slotProvider, textTheme, scheme),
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

  Widget _buildHeader(
    User user,
    String firstName,
    TextTheme textTheme,
    ColorScheme scheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $firstName',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ready to book your next appointment?',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Tooltip(
              message: user.name,
              child: CircleAvatar(
                radius: 20,
                backgroundColor: scheme.primaryContainer,
                child: Text(
                  _initials(user.name),
                  style: textTheme.labelLarge?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOrganizations(
    List<OrganizationModel> organizations,
    TextTheme textTheme,
    ColorScheme scheme,
  ) {
    if (_organizationsLoading && organizations.isEmpty) {
      return const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonBox(width: double.infinity, height: 112),
          SizedBox(height: AppSpacing.sm),
          SkeletonBox(width: double.infinity, height: 112),
        ],
      );
    }
    if (_organizationsError != null && organizations.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorBanner(message: _organizationsError!),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _loadOrganizations,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      );
    }
    if (organizations.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('No businesses found', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Try a different search or category.',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < organizations.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child:
                _OrganizationCard(
                      organization: organizations[i],
                      onTap: () => _openOrganization(organizations[i]),
                    )
                    .animate(delay: (i * 35).ms)
                    .fadeIn(duration: 220.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: 0.04,
                      end: 0,
                      duration: 220.ms,
                      curve: Curves.easeOutCubic,
                    ),
          ),
      ],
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

  Widget _buildNextAppointmentCard(
    TextTheme textTheme,
    ColorScheme scheme, {
    required bool use24Hour,
    required VoidCallback onOpenBookings,
  }) {
    if (_loading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 120, height: 16),
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(width: 190, height: 28),
              SizedBox(height: AppSpacing.sm),
              SkeletonBox(width: 140, height: 16),
              SizedBox(height: AppSpacing.md),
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
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: onOpenBookings,
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('My Bookings'),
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

    final organization = slot.organization;
    final address = organization?.address;
    return Card(
          color: scheme.primaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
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
                if (organization != null && organization.name.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 18,
                        color: scheme.onPrimaryContainer,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          organization.name,
                          style: textTheme.titleMedium?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (address != null && address.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 24, top: 2),
                      child: Text(
                        address,
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onPrimaryContainer.withValues(
                            alpha: 0.8,
                          ),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  formatTimeRange(
                    slot.startTime,
                    slot.endTime,
                    use24Hour: use24Hour,
                  ),
                  style: textTheme.headlineMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatSlotDate(slot.date),
                  style: textTheme.bodyLarge?.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.sell_outlined,
                              size: 16,
                              color: scheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                slot.serviceName!.trim(),
                                style: textTheme.bodyLarge?.copyWith(
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (slot.formattedPrice != null)
                        SlotPricePill(
                          label: slot.formattedPrice!,
                          onPrimary: true,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                SessionModeBadge(isOnline: slot.isOnline),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (booking.rescheduledCount < Booking.maxReschedules)
                      OutlinedButton.icon(
                        key: ValueKey('reschedule-booking-${booking.id}'),
                        onPressed: () => _openReschedule(booking),
                        icon: const Icon(Icons.event_repeat),
                        label: const Text('Reschedule'),
                      ),
                    if (slot.isOnline)
                      OutlinedButton.icon(
                        onPressed: () => _openMeeting(booking),
                        icon: const Icon(Icons.videocam_outlined),
                        label: const Text('Online Session'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => _openQrTicket(booking),
                        icon: const Icon(Icons.qr_code_2),
                        label: const Text('Show QR Ticket'),
                      ),
                    OutlinedButton.icon(
                      onPressed: onOpenBookings,
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: const Text('My Bookings'),
                    ),
                  ],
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

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'U';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

class _QuickLinkCard extends StatelessWidget {
  const _QuickLinkCard({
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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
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

class _OrganizationCard extends StatelessWidget {
  const _OrganizationCard({required this.organization, required this.onTap});

  final OrganizationModel organization;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final status = AppStatusColors.of(context);
    final address = organization.address;
    final count = organization.availableSlotsCount;
    final slotsLabel = '$count ${count == 1 ? 'slot' : 'slots'} available';

    return Card(
      key: ValueKey('organization-card-${organization.id}'),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(
                      _categoryIcon(organization.category),
                      size: 20,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      organization.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      organization.category.label,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(
                    Icons.location_city_outlined,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(organization.city, style: textTheme.bodyMedium),
                  ),
                ],
              ),
              if (address != null && address.isNotEmpty) ...[
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.only(left: 22),
                  child: Text(
                    address,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: status.available.background,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  slotsLabel,
                  style: textTheme.labelSmall?.copyWith(
                    color: status.available.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _categoryIcon(OrganizationCategory category) {
  return switch (category) {
    OrganizationCategory.clinic => Icons.medical_services_outlined,
    OrganizationCategory.salon => Icons.content_cut_outlined,
    OrganizationCategory.consulting => Icons.business_center_outlined,
    OrganizationCategory.fitness => Icons.fitness_center_outlined,
    OrganizationCategory.education => Icons.school_outlined,
    OrganizationCategory.other => Icons.storefront_outlined,
  };
}

class _EnterBusinessCodeDialog extends StatefulWidget {
  const _EnterBusinessCodeDialog();

  @override
  State<_EnterBusinessCodeDialog> createState() =>
      _EnterBusinessCodeDialogState();
}

class _EnterBusinessCodeDialogState extends State<_EnterBusinessCodeDialog> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter a business code.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final organization = await context
          .read<OrganizationProvider>()
          .findByBusinessCode(code);
      if (!mounted) return;
      Navigator.of(context).pop(organization);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter business code'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Type the code from the business profile to go straight to it.',
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('business-code-input'),
            controller: _controller,
            autofocus: true,
            enabled: !_loading,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: const [_UpperCaseTextFormatter()],
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: 'CITYCARE-4821',
              prefixIcon: const Icon(Icons.key_outlined),
              errorText: _error,
              errorMaxLines: 2,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Find Business'),
        ),
      ],
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  const _UpperCaseTextFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
