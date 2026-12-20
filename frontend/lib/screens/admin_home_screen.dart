import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/organization_model.dart';
import '../models/slot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/organization_provider.dart';
import '../providers/slot_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/slot_card.dart';
import '../widgets/state_views.dart';
import '../widgets/theme_mode_button.dart';
import 'admin_analytics_screen.dart';
import 'admin_bookings_screen.dart';
import 'admin_qr_scanner_screen.dart';
import 'register_business_screen.dart';

enum _SlotFilter { all, available, booked }

enum _ModeFilter { all, inPerson, online }

const _adminTabs = <({IconData icon, IconData selectedIcon, String label})>[
  (
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
    label: 'Dashboard',
  ),
  (
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month,
    label: 'Slots',
  ),
  (
    icon: Icons.event_note_outlined,
    selectedIcon: Icons.event_note,
    label: 'Bookings',
  ),
  (
    icon: Icons.storefront_outlined,
    selectedIcon: Icons.storefront,
    label: 'Business',
  ),
];

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _analyticsKey = GlobalKey<AdminAnalyticsScreenState>();
  final _bookingsKey = GlobalKey<AdminBookingsScreenState>();
  bool _loading = true;
  String? _error;
  int _requestId = 0;
  int _tab = 0;
  _SlotFilter _filter = _SlotFilter.all;
  _ModeFilter _modeFilter = _ModeFilter.all;
  OrganizationModel? _organization;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDashboard());
  }

  Future<void> _loadDashboard({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    OrganizationModel? organization;
    try {
      final orgProvider = context.read<OrganizationProvider>();
      final slotProvider = context.read<SlotProvider>();
      organization = await orgProvider.fetchMyOrganization();
      if (organization != null) {
        await slotProvider.fetchSlots(mine: true);
      }
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _organization = organization;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _organization = organization ?? _organization;
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait<void>([
      _loadDashboard(showSpinner: false),
      _analyticsKey.currentState?.refresh() ?? Future<void>.value(),
      _bookingsKey.currentState?.refresh() ?? Future<void>.value(),
    ]);
  }

  void _selectTab(int index) {
    if (_tab == index) return;
    HapticFeedback.lightImpact();
    setState(() => _tab = index);
    if (index == 0) {
      _analyticsKey.currentState?.refresh();
      _loadDashboard(showSpinner: false);
    }
  }

  Future<void> _openBusinessProfile() async {
    HapticFeedback.lightImpact();
    final saved = await Navigator.of(context).push(
      MaterialPageRoute<OrganizationModel>(
        builder: (_) => RegisterBusinessScreen(existing: _organization),
      ),
    );
    if (!mounted) return;
    if (saved != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Business profile updated.')),
        );
    }
    await _loadDashboard(showSpinner: false);
  }

  Future<void> _openCreateBusiness() async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<OrganizationModel>(
        builder: (_) => const RegisterBusinessScreen(),
      ),
    );
    if (!mounted) return;
    await _loadDashboard(showSpinner: false);
  }

  Future<void> _openScanner() async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AdminQrScannerScreen()),
    );
    if (!mounted) return;
    await _refreshAll();
  }

  Future<void> _openSlotSheet({Slot? existing}) async {
    HapticFeedback.lightImpact();
    final saved = await showModalBottomSheet<Slot>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _SlotFormSheet(existing: existing),
    );
    if (!mounted || saved == null) return;
    setState(() => _error = null);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(existing == null ? 'Slot created.' : 'Slot updated.'),
        ),
      );
  }

  Future<void> _confirmDelete(Slot slot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this slot?'),
        content: Text(
          '${formatSlotDate(slot.date)}, '
          '${formatTimeRange(slot.startTime, slot.endTime)}\n\n'
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep slot'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete slot'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final slotProvider = context.read<SlotProvider>();
    setState(() => _error = null);
    try {
      await slotProvider.deleteSlot(slot.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Slot deleted.')));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final slots = context.watch<SlotProvider>().slots;
    final busy = context.watch<SlotProvider>().isLoading;
    final user = context.watch<AuthProvider>().user;
    final userName = user?.name ?? 'Admin';
    final userEmail = user?.email ?? '';
    final organization = _organization;

    if (_loading) {
      return Scaffold(body: SafeArea(child: _buildSkeleton()));
    }
    if (_error != null && organization == null) {
      return Scaffold(
        body: SafeArea(
          child: ErrorView(message: _error!, onRetry: _loadDashboard),
        ),
      );
    }
    if (organization == null) {
      return Scaffold(
        body: SafeArea(child: _buildOnboarding(textTheme, scheme, userName)),
      );
    }

    final wide = MediaQuery.sizeOf(context).width >= 840;
    final content = IndexedStack(
      index: _tab,
      children: [
        _buildDashboardTab(
          userName: userName,
          organization: organization,
          busy: busy,
        ),
        _buildSlotsTab(slots, busy),
        AdminBookingsScreen(
          key: _bookingsKey,
          embedded: true,
          onRefresh: _refreshAll,
        ),
        _buildBusinessTab(organization, userEmail),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(_adminTabs[_tab].label)),
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _tab,
                    onDestinationSelected: _selectTab,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final tab in _adminTabs)
                        NavigationRailDestination(
                          icon: Icon(tab.icon),
                          selectedIcon: Icon(tab.selectedIcon),
                          label: Text(tab.label),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: _selectTab,
              destinations: [
                for (final tab in _adminTabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.selectedIcon),
                    label: tab.label,
                  ),
              ],
            ),
    );
  }

  Widget _buildDashboardTab({
    required String userName,
    required OrganizationModel organization,
    required bool busy,
  }) {
    return AdminAnalyticsScreen(
      key: _analyticsKey,
      embedded: true,
      onRefresh: _refreshAll,
      header: _HeroBanner(
        name: userName,
        organization: organization,
        busy: busy,
        onCreate: () => _openSlotSheet(),
        onScan: _openScanner,
      ),
    );
  }

  Widget _buildSlotsTab(List<Slot> slots, bool busy) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final filtered = slots.where((slot) {
      final matchesStatus = switch (_filter) {
        _SlotFilter.all => true,
        _SlotFilter.available => slot.status == SlotStatus.available,
        _SlotFilter.booked => slot.status == SlotStatus.booked,
      };
      final matchesMode = switch (_modeFilter) {
        _ModeFilter.all => true,
        _ModeFilter.inPerson => !slot.isOnline,
        _ModeFilter.online => slot.isOnline,
      };
      return matchesStatus && matchesMode;
    }).toList();
    final hasOnline = slots.any((slot) => slot.isOnline);

    return RefreshIndicator(
      onRefresh: _refreshAll,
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
              constraints: const BoxConstraints(maxWidth: 1080),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Slot manager',
                          style: textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton.icon(
                        onPressed: busy ? null : () => _openSlotSheet(),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text('Create Slot'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_error != null) ...[
                    ErrorBanner(message: _error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _StatsGrid(slots: slots),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Slot management',
                          style: textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '${filtered.length} of ${slots.length}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _SlotFilterChips(
                    filter: _filter,
                    onChanged: (filter) => setState(() => _filter = filter),
                  ),
                  if (hasOnline) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _ModeFilterChips(
                      filter: _modeFilter,
                      onChanged: (filter) =>
                          setState(() => _modeFilter = filter),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (filtered.isEmpty)
                    _emptyForFilter()
                  else
                    for (var i = 0; i < filtered.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: SlotCard(
                              slot: filtered[i],
                              trailing: _buildSlotActions(filtered[i], busy),
                            )
                            .animate(delay: (i * 30).ms)
                            .fadeIn(duration: 220.ms, curve: Curves.easeOut)
                            .slideY(
                              begin: 0.04,
                              end: 0,
                              duration: 220.ms,
                              curve: Curves.easeOutCubic,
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

  Widget _buildBusinessTab(OrganizationModel organization, String email) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final themeProvider = context.watch<ThemeProvider>();

    return RefreshIndicator(
      onRefresh: _refreshAll,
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
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: scheme.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.md,
                                  ),
                                ),
                                child: Icon(
                                  Icons.storefront_outlined,
                                  color: scheme.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      organization.name,
                                      style: textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scheme.secondaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                      ),
                                      child: Text(
                                        organization.category.apiValue,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: scheme.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const Divider(),
                          const SizedBox(height: AppSpacing.sm),
                          _BusinessDetailRow(
                            icon: Icons.location_city_outlined,
                            label: 'City',
                            value: organization.city,
                          ),
                          _BusinessDetailRow(
                            icon: Icons.place_outlined,
                            label: 'Address',
                            value: _orFallback(organization.address),
                          ),
                          _BusinessDetailRow(
                            icon: Icons.phone_outlined,
                            label: 'Phone',
                            value: _orFallback(organization.phone),
                          ),
                          _BusinessDetailRow(
                            icon: Icons.description_outlined,
                            label: 'Description',
                            value: _orFallback(organization.description),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: _openBusinessProfile,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit Business Profile'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Appearance', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Theme',
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text('Light'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text('Dark'),
                              ),
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text('System'),
                              ),
                            ],
                            selected: {themeProvider.mode},
                            onSelectionChanged: (selection) =>
                                themeProvider.setMode(selection.first),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Account', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.person_outline,
                                color: scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Signed in as',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          OutlinedButton.icon(
                            onPressed: () =>
                                context.read<AuthProvider>().logout(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: scheme.error,
                              side: BorderSide(color: scheme.error, width: 1.5),
                            ),
                            icon: const Icon(Icons.logout),
                            label: const Text('Sign Out'),
                          ),
                        ],
                      ),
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

  Widget _buildOnboarding(
    TextTheme textTheme,
    ColorScheme scheme,
    String userName,
  ) {
    return ListView(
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
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Icon(
                        Icons.event_available,
                        color: scheme.onPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text('BookMySlot', style: textTheme.titleLarge),
                    ),
                    const ThemeModeButton(),
                    const SizedBox(width: AppSpacing.sm),
                    Tooltip(
                      message: userName,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: scheme.primaryContainer,
                        child: Text(
                          _initials(userName),
                          style: textTheme.labelLarge?.copyWith(
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Icon(
                            Icons.storefront_outlined,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Set up your business',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Create your business profile to start publishing appointment slots and managing bookings.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        FilledButton(
                          onPressed: _openCreateBusiness,
                          child: const Text(
                            'List Your Business',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyForFilter() {
    if (_modeFilter == _ModeFilter.online) {
      return const EmptyView(
        icon: Icons.event_note_outlined,
        title: 'No online slots',
        message: 'Create an online slot or switch the session filter to see other slots.',
      );
    }
    if (_modeFilter == _ModeFilter.inPerson && _filter == _SlotFilter.all) {
      return const EmptyView(
        icon: Icons.event_note_outlined,
        title: 'No in-person slots',
        message: 'Create an in-person slot or switch the session filter to see online slots.',
      );
    }
    return switch (_filter) {
      _SlotFilter.all => const EmptyView(
        icon: Icons.event_note_outlined,
        title: 'No slots yet',
        message: 'Use Create Slot to add your first appointment time. It will show up here for users to book.',
      ),
      _SlotFilter.available => const EmptyView(
        icon: Icons.check_circle_outline,
        title: 'No available slots',
        message: 'Every slot is booked. Create a new time or check back later.',
      ),
      _SlotFilter.booked => const EmptyView(
        icon: Icons.event_busy_outlined,
        title: 'No booked slots',
        message:
            'Booked appointments will appear here once users reserve a slot.',
      ),
    };
  }

  Widget _buildSkeleton() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xl,
      ),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    SkeletonBox(
                      width: 40,
                      height: 40,
                      borderRadius: AppRadius.md,
                    ),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 120, height: 18),
                          SizedBox(height: AppSpacing.sm),
                          SkeletonBox(width: 90, height: 14),
                        ],
                      ),
                    ),
                    SkeletonBox(
                      width: 40,
                      height: 40,
                      borderRadius: AppRadius.pill,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const SkeletonBox(
                  width: double.infinity,
                  height: 200,
                  borderRadius: AppRadius.lg,
                ),
                const SizedBox(height: AppSpacing.lg),
                const _StatsSkeleton(),
                const SizedBox(height: AppSpacing.lg),
                const SkeletonBox(width: 120, height: 18),
                const SizedBox(height: AppSpacing.sm),
                const SkeletonBox(width: double.infinity, height: 124),
                const SizedBox(height: AppSpacing.lg),
                const SkeletonBox(width: 160, height: 22),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < 3; i++) ...[
                  const SkeletonBox(width: double.infinity, height: 132),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSlotActions(Slot slot, bool busy) {
    final isBooked = slot.status == SlotStatus.booked;
    final canEdit = !isBooked;
    final canDelete = !isBooked && !slot.hasBookings;
    final lockedReason = isBooked
        ? 'Booked slots cannot be edited or deleted.'
        : slot.hasBookings
        ? 'Slots with booking history cannot be deleted.'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: canEdit
                    ? 'Edit this slot'
                    : 'Booked slots cannot be edited',
                child: OutlinedButton.icon(
                  onPressed: (canEdit && !busy)
                      ? () => _openSlotSheet(existing: slot)
                      : null,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Tooltip(
                message: canDelete
                    ? 'Delete this slot'
                    : lockedReason ?? 'This slot cannot be deleted',
                child: OutlinedButton.icon(
                  onPressed: (canDelete && !busy)
                      ? () => _confirmDelete(slot)
                      : null,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
              ),
            ),
          ],
        ),
        if (lockedReason != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            lockedReason,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({
    required this.name,
    required this.organization,
    required this.busy,
    required this.onCreate,
    required this.onScan,
  });

  final String name;
  final OrganizationModel organization;
  final bool busy;
  final VoidCallback onCreate;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final whiteMuted = Colors.white.withValues(alpha: 0.86);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2165E8), Color(0xFF4C8DFF)],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  organization.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  organization.category.apiValue,
                  style: textTheme.labelSmall?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Hello, ${_firstName(name)}',
            style: textTheme.bodyMedium?.copyWith(color: whiteMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.icon(
                onPressed: busy ? null : onCreate,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: scheme.primary,
                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.7),
                  disabledForegroundColor: scheme.primary.withValues(
                    alpha: 0.6,
                  ),
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Create Slot'),
              ),
              OutlinedButton.icon(
                onPressed: onScan,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.72),
                    width: 1.5,
                  ),
                ),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan QR'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.slots});

  final List<Slot> slots;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = AppStatusColors.of(context);
    final today = todayIsoDate();
    final items = [
      (
        icon: Icons.event_note_outlined,
        label: 'Total',
        value: '${slots.length}',
        color: scheme.primary,
        background: scheme.primaryContainer,
      ),
      (
        icon: Icons.check_circle_outline,
        label: 'Available',
        value:
            '${slots.where((slot) => slot.status == SlotStatus.available).length}',
        color: status.available.foreground,
        background: status.available.background,
      ),
      (
        icon: Icons.event_busy_outlined,
        label: 'Booked',
        value:
            '${slots.where((slot) => slot.status == SlotStatus.booked).length}',
        color: status.booked.foreground,
        background: status.booked.background,
      ),
      (
        icon: Icons.upcoming_outlined,
        label: 'Upcoming',
        value:
            '${slots.where((slot) => slot.status == SlotStatus.booked && slot.date.compareTo(today) >= 0).length}',
        color: scheme.tertiary,
        background: scheme.tertiaryContainer,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.sm;
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < items.length; i++)
              SizedBox(
                width: width,
                height: 96,
                child:
                    _StatCard(
                          icon: items[i].icon,
                          label: items[i].label,
                          value: items[i].value,
                          color: items[i].color,
                          background: items[i].background,
                        )
                        .animate(delay: (i * 40).ms)
                        .fadeIn(duration: 240.ms, curve: Curves.easeOut)
                        .slideY(
                          begin: 0.06,
                          end: 0,
                          duration: 240.ms,
                          curve: Curves.easeOutCubic,
                        ),
              ),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const Spacer(),
                Text(
                  value,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotFilterChips extends StatelessWidget {
  const _SlotFilterChips({required this.filter, required this.onChanged});

  final _SlotFilter filter;
  final ValueChanged<_SlotFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final item in const [
          (_SlotFilter.all, 'All'),
          (_SlotFilter.available, 'Available'),
          (_SlotFilter.booked, 'Booked'),
        ])
          ChoiceChip(
            label: Text(item.$2),
            selected: filter == item.$1,
            onSelected: (_) => onChanged(item.$1),
          ),
      ],
    );
  }
}

class _ModeFilterChips extends StatelessWidget {
  const _ModeFilterChips({required this.filter, required this.onChanged});

  final _ModeFilter filter;
  final ValueChanged<_ModeFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final item in const [
          (_ModeFilter.all, 'All modes'),
          (_ModeFilter.inPerson, 'In-Person'),
          (_ModeFilter.online, 'Online'),
        ])
          ChoiceChip(
            label: Text(item.$2),
            selected: filter == item.$1,
            onSelected: (_) => onChanged(item.$1),
          ),
      ],
    );
  }
}

class _BusinessDetailRow extends StatelessWidget {
  const _BusinessDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.sm;
        final columns = constraints.maxWidth >= 720 ? 4 : 2;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < 4; i++)
              SizedBox(
                width: width,
                height: 96,
                child: const SkeletonBox(width: double.infinity, height: 96),
              ),
          ],
        );
      },
    );
  }
}

String _firstName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'Admin';
  return trimmed.split(RegExp(r'\s+')).first;
}

String _orFallback(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? 'Not provided' : trimmed;
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'A';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
      .toUpperCase();
}

class _SlotFormSheet extends StatefulWidget {
  const _SlotFormSheet({this.existing});

  final Slot? existing;

  @override
  State<_SlotFormSheet> createState() => _SlotFormSheetState();
}

class _SlotFormSheetState extends State<_SlotFormSheet> {
  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dateController;
  late final TextEditingController _startController;
  late final TextEditingController _endController;
  late DateTime _selectedDate;
  late String _mode;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final now = DateTime.now();
    _selectedDate = existing == null
        ? dateOnly(now)
        : dateOnly(DateTime.tryParse(existing.date) ?? now);
    _dateController = TextEditingController(
      text: formatSlotDate(formatIsoDate(_selectedDate)),
    );
    _startController = TextEditingController(
      text: existing?.startTime ?? '09:00',
    );
    _endController = TextEditingController(text: existing?.endTime ?? '10:00');
    _mode = existing?.mode ?? 'IN_PERSON';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (_saving) return;
    final today = dateOnly(DateTime.now());
    final firstDate = _selectedDate.isBefore(today) ? _selectedDate : today;
    var lastDate = DateTime(today.year + 2, 12, 31);
    if (_selectedDate.isAfter(lastDate)) lastDate = _selectedDate;
    final initialDate = _selectedDate.isBefore(firstDate)
        ? firstDate
        : _selectedDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Select slot date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = dateOnly(picked);
      _dateController.text = formatSlotDate(formatIsoDate(_selectedDate));
    });
    _formKey.currentState?.validate();
  }

  Future<void> _pickTime({required bool isStart}) async {
    if (_saving) return;
    final controller = isStart ? _startController : _endController;
    final initialTime =
        _parseTime(controller.text) ??
        (isStart
            ? const TimeOfDay(hour: 9, minute: 0)
            : const TimeOfDay(hour: 10, minute: 0));
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: isStart ? 'Select start time' : 'Select end time',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      controller.text = _formatTime(picked);
    });
    _formKey.currentState?.validate();
  }

  TimeOfDay? _parseTime(String value) {
    final match = _timePattern.firstMatch(value);
    if (match == null) return null;
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String? _validateTime(String? value) {
    if (value == null || value.isEmpty) return 'Pick a time';
    if (!_timePattern.hasMatch(value)) return 'Use 24-hour HH:MM';
    return null;
  }

  String? _validateEndTime(String? value) {
    final formatError = _validateTime(value);
    if (formatError != null) return formatError;
    final start = _startController.text;
    if (_timePattern.hasMatch(start) && value!.compareTo(start) <= 0) {
      return 'End time must be after start time';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final provider = context.read<SlotProvider>();
    final date = formatIsoDate(_selectedDate);
    final startTime = _startController.text;
    final endTime = _endController.text;
    final mode = _mode;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final Slot saved;
      if (widget.existing == null) {
        saved = await provider.createSlot(
          date: date,
          startTime: startTime,
          endTime: endTime,
          mode: mode,
        );
      } else {
        saved = await provider.updateSlot(
          widget.existing!.id,
          date: date,
          startTime: startTime,
          endTime: endTime,
          mode: mode,
        );
      }
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pop(saved);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _timeField({required bool isStart}) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final controller = isStart ? _startController : _endController;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isStart ? 'Start time' : 'End time',
          style: textTheme.titleMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: controller,
          readOnly: true,
          enabled: !_saving,
          onTap: () => _pickTime(isStart: isStart),
          decoration: const InputDecoration(
            hintText: 'HH:MM',
            prefixIcon: Icon(Icons.schedule_outlined),
            suffixIcon: Icon(Icons.arrow_drop_down),
          ),
          validator: isStart ? _validateTime : _validateEndTime,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isEditing = widget.existing != null;
    final labelStyle = textTheme.titleMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Icon(
                            isEditing ? Icons.edit_outlined : Icons.add,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing ? 'Edit slot' : 'Create slot',
                                style: textTheme.titleLarge,
                              ),
                              Text(
                                isEditing
                                    ? 'Update the date or 24-hour times. Booked slots cannot be edited.'
                                    : 'Pick a date and 24-hour start and end times.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_error != null) ...[
                      ErrorBanner(message: _error!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    Text('Date', style: labelStyle),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _dateController,
                      readOnly: true,
                      enabled: !_saving,
                      onTap: _pickDate,
                      decoration: const InputDecoration(
                        hintText: 'Pick a date',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                        suffixIcon: Icon(Icons.arrow_drop_down),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Pick a date';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final start = _timeField(isStart: true);
                        final end = _timeField(isStart: false);
                        if (constraints.maxWidth < 420) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              start,
                              const SizedBox(height: AppSpacing.md),
                              end,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: start),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: end),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Session Mode', style: labelStyle),
                    const SizedBox(height: AppSpacing.sm),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: 'IN_PERSON',
                          icon: Icon(Icons.location_on_outlined),
                          label: Text('In-Person'),
                        ),
                        ButtonSegment(
                          value: 'ONLINE',
                          icon: Icon(Icons.videocam_outlined),
                          label: Text('Online (Video)'),
                        ),
                      ],
                      selected: {_mode},
                      onSelectionChanged: _saving
                          ? null
                          : (selection) =>
                                setState(() => _mode = selection.first),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: FilledButton(
                            onPressed: _saving ? null : _submit,
                            child: _saving
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: scheme.onPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      const Flexible(
                                        child: Text(
                                          'Saving…',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    isEditing ? 'Save changes' : 'Create slot',
                                  ),
                          ),
                        ),
                      ],
                    ),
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
