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

  Future<void> _openSettingsSheet({
    required WidgetBuilder builder,
    required String successMessage,
  }) async {
    HapticFeedback.lightImpact();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: builder,
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(successMessage)));
    await _loadDashboard(showSpinner: false);
  }

  Future<void> _openBlockedDates(OrganizationModel organization) async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _BlockedDatesSheet(organization: organization),
    );
    if (!mounted) return;
    await _loadDashboard(showSpinner: false);
  }

  Future<void> _openChangePassword() async {
    HapticFeedback.lightImpact();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Password updated.')));
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of BookMySlot?'),
        content: const Text(
          'You will need to sign in again to manage your business.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logout();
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

  Future<void> _copyBusinessCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Business code copied! Share it with customers.'),
        ),
      );
  }

  Future<void> _openSlotSheet({Slot? existing}) async {
    HapticFeedback.lightImpact();
    final saved = await showModalBottomSheet<Slot>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _SlotFormSheet(
        existing: existing,
        defaultSlotDuration: _organization?.defaultSlotDuration ?? 30,
      ),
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
                        child:
                            SlotCard(
                                  slot: filtered[i],
                                  trailing: _buildSlotActions(
                                    filtered[i],
                                    busy,
                                  ),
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
                  Text('BUSINESS', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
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
                          if (organization.businessCode != null &&
                              organization.businessCode!.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              key: const ValueKey('admin-business-code-card'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainer,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Business Code',
                                          style: textTheme.labelSmall?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          organization.businessCode!,
                                          style: textTheme.titleMedium
                                              ?.copyWith(
                                                fontFamily: 'monospace',
                                                letterSpacing: 1,
                                                fontWeight: FontWeight.w700,
                                                color: scheme.primary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  OutlinedButton.icon(
                                    key: const ValueKey('copy-business-code'),
                                    onPressed: () => _copyBusinessCode(
                                      organization.businessCode!,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 44),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.copy_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Copy Code'),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                  Text('PUBLIC BOOKING SETTINGS', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: Column(
                      children: [
                        _AdminSettingsTile(
                          key: const ValueKey('admin-working-hours'),
                          icon: Icons.schedule_outlined,
                          title: 'Working Hours',
                          subtitle: 'Manage availability',
                          onTap: () => _openSettingsSheet(
                            builder: (_) =>
                                _WorkingHoursSheet(organization: organization),
                            successMessage: 'Working hours updated.',
                          ),
                        ),
                        const Divider(
                          height: 1,
                          indent: AppSpacing.md,
                          endIndent: AppSpacing.md,
                        ),
                        _AdminSettingsTile(
                          key: const ValueKey('admin-appointment-settings'),
                          icon: Icons.timer_outlined,
                          title: 'Appointment Settings',
                          subtitle: 'Duration and booking window',
                          onTap: () => _openSettingsSheet(
                            builder: (_) => _AppointmentSettingsSheet(
                              organization: organization,
                            ),
                            successMessage: 'Appointment settings updated.',
                          ),
                        ),
                        const Divider(
                          height: 1,
                          indent: AppSpacing.md,
                          endIndent: AppSpacing.md,
                        ),
                        _AdminSettingsTile(
                          key: const ValueKey('admin-booking-policies'),
                          icon: Icons.policy_outlined,
                          title: 'Booking Policies',
                          subtitle: 'Cancellations, reschedules & rules',
                          onTap: () => _openSettingsSheet(
                            builder: (_) => _BookingPoliciesSheet(
                              organization: organization,
                            ),
                            successMessage: 'Booking policies updated.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('ORGANIZATION SETTINGS', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: Column(
                      children: [
                        _AdminSettingsTile(
                          key: const ValueKey('admin-notifications'),
                          icon: Icons.notifications_outlined,
                          title: 'Notifications',
                          subtitle: 'Manage business email alerts',
                          onTap: () => _openSettingsSheet(
                            builder: (_) =>
                                _NotificationsSheet(organization: organization),
                            successMessage: 'Notification settings updated.',
                          ),
                        ),
                        const Divider(
                          height: 1,
                          indent: AppSpacing.md,
                          endIndent: AppSpacing.md,
                        ),
                        _AdminSettingsTile(
                          key: const ValueKey('admin-blocked-dates'),
                          icon: Icons.event_busy_outlined,
                          title: 'Blocked Dates',
                          subtitle: 'Manage unavailable dates',
                          onTap: () => _openBlockedDates(organization),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('APPEARANCE', style: textTheme.titleMedium),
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
                  Text('ACCOUNT', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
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
                        ),
                        const Divider(height: 1),
                        _AdminSettingsTile(
                          key: const ValueKey('admin-change-password'),
                          icon: Icons.lock_outline,
                          title: 'Change Password',
                          subtitle: 'Update your sign-in password',
                          onTap: _openChangePassword,
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: OutlinedButton.icon(
                            onPressed: _confirmSignOut,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: scheme.error,
                              side: BorderSide(color: scheme.error, width: 1.5),
                            ),
                            icon: const Icon(Icons.logout),
                            label: const Text('Sign Out'),
                          ),
                        ),
                      ],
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
  const _SlotFormSheet({this.existing, this.defaultSlotDuration = 30});

  final Slot? existing;
  final int defaultSlotDuration;

  @override
  State<_SlotFormSheet> createState() => _SlotFormSheetState();
}

class _SlotFormSheetState extends State<_SlotFormSheet> {
  static final RegExp _timePattern = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dateController;
  late final TextEditingController _startController;
  late final TextEditingController _endController;
  late final TextEditingController _serviceNameController;
  late final TextEditingController _priceController;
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
    final startText = existing?.startTime ?? '09:00';
    _startController = TextEditingController(text: startText);
    _endController = TextEditingController(
      text:
          existing?.endTime ??
          _addMinutesToTime(startText, widget.defaultSlotDuration) ??
          '10:00',
    );
    _serviceNameController = TextEditingController(
      text: existing?.serviceName ?? '',
    );
    _priceController = TextEditingController(
      text: existing?.price?.toString() ?? '',
    );
    _mode = existing?.mode ?? 'IN_PERSON';
  }

  @override
  void dispose() {
    _dateController.dispose();
    _startController.dispose();
    _endController.dispose();
    _serviceNameController.dispose();
    _priceController.dispose();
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
      if (isStart && widget.existing == null) {
        final computed = _addMinutesToTime(
          _startController.text,
          widget.defaultSlotDuration,
        );
        if (computed != null) _endController.text = computed;
      }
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

  String? _validateServiceName(String? value) {
    if ((value?.trim().length ?? 0) > 80) {
      return 'Service name must be 80 characters or fewer';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final price = int.tryParse(trimmed);
    if (price == null || price < 0) {
      return 'Enter a whole number 0 or more';
    }
    if (price > 1000000) return 'Price must be 1,000,000 or less';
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
    final serviceName = _serviceNameController.text.trim();
    final priceText = _priceController.text.trim();
    final price = priceText.isEmpty ? null : int.tryParse(priceText);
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
          serviceName: serviceName,
          price: price,
        );
      } else {
        saved = await provider.updateSlot(
          widget.existing!.id,
          date: date,
          startTime: startTime,
          endTime: endTime,
          mode: mode,
          serviceName: serviceName,
          price: price,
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
                    const SizedBox(height: AppSpacing.md),
                    Text('Service Name (optional)', style: labelStyle),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      key: const ValueKey('slot-service-name'),
                      controller: _serviceNameController,
                      enabled: !_saving,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'e.g., Dental Checkup, Math Tutoring',
                        prefixIcon: Icon(Icons.sell_outlined),
                      ),
                      validator: _validateServiceName,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Price (₹) (optional)', style: labelStyle),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      key: const ValueKey('slot-price'),
                      controller: _priceController,
                      enabled: !_saving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: 'Leave blank or 0 for Free',
                        prefixIcon: Icon(Icons.currency_rupee),
                      ),
                      validator: _validatePrice,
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

String? _addMinutesToTime(String hhmm, int minutes) {
  final parts = hhmm.split(':');
  final hour = parts.length == 2 ? int.tryParse(parts[0]) : null;
  final minute = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return null;
  }
  final total = hour * 60 + minute + minutes;
  if (total >= 24 * 60) return null;
  final endHour = (total ~/ 60).toString().padLeft(2, '0');
  final endMinute = (total % 60).toString().padLeft(2, '0');
  return '$endHour:$endMinute';
}

TimeOfDay _parseHhmm(String value) {
  final parts = value.split(':');
  final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 9 : 9;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return TimeOfDay(hour: hour.clamp(0, 23), minute: minute.clamp(0, 59));
}

class _AdminSettingsTile extends StatelessWidget {
  const _AdminSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(icon, size: 20, color: scheme.primary),
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
      onTap: onTap,
    );
  }
}

class _SettingsSheetLayout extends StatelessWidget {
  const _SettingsSheetLayout({
    required this.title,
    required this.subtitle,
    required this.children,
    required this.error,
    required this.saving,
    required this.onSave,
    this.saveKey,
    this.showSave = true,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;
  final String? error;
  final bool saving;
  final VoidCallback onSave;
  final Key? saveKey;
  final bool showSave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (error != null) ...[
                    ErrorBanner(message: error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  ...children,
                  const SizedBox(height: AppSpacing.lg),
                  if (showSave)
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: FilledButton(
                            key: saveKey,
                            onPressed: saving ? null : onSave,
                            child: saving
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
                                          'Savingâ€¦',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  )
                                : const Text('Save changes'),
                          ),
                        ),
                      ],
                    )
                  else
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Done'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      icon: const Icon(Icons.schedule_outlined, size: 16),
      label: Text(
        '$label $value',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _WorkingHoursSheet extends StatefulWidget {
  const _WorkingHoursSheet({required this.organization});

  final OrganizationModel organization;

  @override
  State<_WorkingHoursSheet> createState() => _WorkingHoursSheetState();
}

class _WorkingHoursSheetState extends State<_WorkingHoursSheet> {
  static const List<(String, String)> _days = [
    ('mon', 'Monday'),
    ('tue', 'Tuesday'),
    ('wed', 'Wednesday'),
    ('thu', 'Thursday'),
    ('fri', 'Friday'),
    ('sat', 'Saturday'),
    ('sun', 'Sunday'),
  ];

  late final Map<String, WorkingDayHours> _hours;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.organization.workingHours;
    _hours = {
      for (final day in _days)
        day.$1: existing == null
            ? WorkingDayHours(
                enabled: day.$1 != 'sat' && day.$1 != 'sun',
                open: '09:00',
                close: '18:00',
              )
            : (existing[day.$1] ??
                  const WorkingDayHours(
                    enabled: false,
                    open: '09:00',
                    close: '18:00',
                  )),
    };
  }

  void _toggleDay(String key, bool enabled) {
    final current = _hours[key]!;
    setState(() {
      _hours[key] = WorkingDayHours(
        enabled: enabled,
        open: current.open,
        close: current.close,
      );
    });
  }

  Future<void> _pickTime(String key, {required bool isOpen}) async {
    final day = _hours[key]!;
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseHhmm(isOpen ? day.open : day.close),
      helpText: isOpen ? 'Opening time' : 'Closing time',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _hours[key] = WorkingDayHours(
        enabled: day.enabled,
        open: isOpen ? value : day.open,
        close: isOpen ? day.close : value,
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final invalid = _hours.entries.any(
      (entry) =>
          entry.value.enabled &&
          entry.value.open.compareTo(entry.value.close) >= 0,
    );
    if (invalid) {
      setState(() => _error = 'Closing time must be after opening time.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<OrganizationProvider>().updateMyOrganization(
        workingHours: Map<String, WorkingDayHours>.from(_hours),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Widget _dayRow(String key, String label, TextTheme textTheme) {
    final day = _hours[key]!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: textTheme.titleMedium)),
              Switch(
                key: ValueKey('working-day-$key'),
                value: day.enabled,
                onChanged: _saving ? null : (value) => _toggleDay(key, value),
              ),
            ],
          ),
          if (day.enabled)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: _TimeButton(
                      label: 'Opens',
                      value: day.open,
                      onTap: _saving
                          ? null
                          : () => _pickTime(key, isOpen: true),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _TimeButton(
                      label: 'Closes',
                      value: day.close,
                      onTap: _saving
                          ? null
                          : () => _pickTime(key, isOpen: false),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return _SettingsSheetLayout(
      title: 'Working Hours',
      subtitle: 'Set the days and hours customers can book appointments.',
      error: _error,
      saving: _saving,
      onSave: _save,
      saveKey: const ValueKey('working-hours-save'),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              children: [
                for (var i = 0; i < _days.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _dayRow(_days[i].$1, _days[i].$2, textTheme),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AppointmentSettingsSheet extends StatefulWidget {
  const _AppointmentSettingsSheet({required this.organization});

  final OrganizationModel organization;

  @override
  State<_AppointmentSettingsSheet> createState() =>
      _AppointmentSettingsSheetState();
}

class _AppointmentSettingsSheetState extends State<_AppointmentSettingsSheet> {
  static const List<int> _durationOptions = [15, 30, 45, 60, 90];
  static const List<int> _advanceOptions = [7, 14, 30, 60, 90];

  late int _duration;
  late int _advanceDays;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _duration = widget.organization.defaultSlotDuration;
    _advanceDays = widget.organization.advanceBookingDays;
  }

  List<int> _options(List<int> defaults, int current) =>
      ({...defaults, current}.toList()..sort());

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<OrganizationProvider>().updateMyOrganization(
        defaultSlotDuration: _duration,
        advanceBookingDays: _advanceDays,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return _SettingsSheetLayout(
      title: 'Appointment Settings',
      subtitle: 'Choose the typical slot length and how far ahead customers can book.',
      error: _error,
      saving: _saving,
      onSave: _save,
      saveKey: const ValueKey('appointment-settings-save'),
      children: [
        Text('Default Slot Duration', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final minutes in _options(_durationOptions, _duration))
              ChoiceChip(
                label: Text('$minutes min'),
                selected: _duration == minutes,
                onSelected: _saving
                    ? null
                    : (_) => setState(() => _duration = minutes),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Advance Booking Limit', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final days in _options(_advanceOptions, _advanceDays))
              ChoiceChip(
                label: Text('$days days'),
                selected: _advanceDays == days,
                onSelected: _saving
                    ? null
                    : (_) => setState(() => _advanceDays = days),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'New slots default to $_duration minutes. Customers can book up to $_advanceDays days ahead.',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _BookingPoliciesSheet extends StatefulWidget {
  const _BookingPoliciesSheet({required this.organization});

  final OrganizationModel organization;

  @override
  State<_BookingPoliciesSheet> createState() => _BookingPoliciesSheetState();
}

class _BookingPoliciesSheetState extends State<_BookingPoliciesSheet> {
  static const List<int> _cutoffOptions = [0, 2, 6, 12, 24, 48];

  late int _cutoffHours;
  late final TextEditingController _noteController;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cutoffHours = widget.organization.cancellationCutoffHours;
    _noteController = TextEditingController(
      text: widget.organization.cancellationPolicyNote ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _cutoffLabel(int hours) => hours == 0 ? 'Anytime (0h)' : '${hours}h';

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<OrganizationProvider>().updateMyOrganization(
        cancellationCutoffHours: _cutoffHours,
        cancellationPolicyNote: _noteController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return _SettingsSheetLayout(
      title: 'Booking Policies',
      subtitle: 'Applies to customer cancellations & reschedules (max 2 reschedules per booking).',
      error: _error,
      saving: _saving,
      onSave: _save,
      saveKey: const ValueKey('booking-policies-save'),
      children: [
        Text('Cancellation Cutoff', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final hours in {
              ..._cutoffOptions,
              _cutoffHours,
            }.toList()..sort())
              ChoiceChip(
                label: Text(_cutoffLabel(hours)),
                selected: _cutoffHours == hours,
                onSelected: _saving
                    ? null
                    : (_) => setState(() => _cutoffHours = hours),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        TextFormField(
          key: const ValueKey('booking-policy-note'),
          controller: _noteController,
          enabled: !_saving,
          maxLength: 300,
          minLines: 2,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Public policy note (optional)',
            hintText:
                'e.g. Free cancellation up to 24 hours before the appointment.',
            alignLabelWithHint: true,
          ),
        ),
        Text(
          _cutoffHours > 0
              ? 'Customers can cancel or reschedule free up to $_cutoffHours hours before the appointment.'
              : 'Customers can cancel or reschedule anytime before the appointment.',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _NotificationsSheet extends StatefulWidget {
  const _NotificationsSheet({required this.organization});

  final OrganizationModel organization;

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  late bool _newBooking;
  late bool _cancellation;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _newBooking = widget.organization.notifyOnNewBooking;
    _cancellation = widget.organization.notifyOnCancellation;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<OrganizationProvider>().updateMyOrganization(
        notifyOnNewBooking: _newBooking,
        notifyOnCancellation: _cancellation,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsSheetLayout(
      title: 'Notifications',
      subtitle: 'Choose which business email alerts you receive.',
      error: _error,
      saving: _saving,
      onSave: _save,
      saveKey: const ValueKey('notifications-save'),
      children: [
        Card(
          child: Column(
            children: [
              SwitchListTile(
                key: const ValueKey('notify-new-booking'),
                title: const Text('New Booking Alerts'),
                subtitle: const Text('Email when a customer books a slot'),
                value: _newBooking,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _newBooking = value),
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: const ValueKey('notify-on-cancellation'),
                title: const Text('Cancellation Alerts'),
                subtitle: const Text('Email when a customer cancels a booking'),
                value: _cancellation,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _cancellation = value),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BlockedDatesSheet extends StatefulWidget {
  const _BlockedDatesSheet({required this.organization});

  final OrganizationModel organization;

  @override
  State<_BlockedDatesSheet> createState() => _BlockedDatesSheetState();
}

class _BlockedDatesSheetState extends State<_BlockedDatesSheet> {
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      await context.read<OrganizationProvider>().fetchBlockedDates();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _add() async {
    await showDialog<bool>(
      context: context,
      builder: (_) => const _AddBlockedDateDialog(),
    );
  }

  Future<void> _remove(BlockedDateModel item) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<OrganizationProvider>().removeBlockedDate(item.id);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final blockedDates = context.watch<OrganizationProvider>().blockedDates;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return _SettingsSheetLayout(
      title: 'Blocked Dates',
      subtitle: 'Dates when customers cannot book appointments. Reasons stay private.',
      error: _error,
      saving: false,
      showSave: false,
      onSave: () {},
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          if (blockedDates.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'No blocked dates yet.',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < blockedDates.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.event_busy_outlined),
                      title: Text(formatSlotDate(blockedDates[i].date)),
                      subtitle: blockedDates[i].reason == null
                          ? const Text('Private blocked date')
                          : Text(blockedDates[i].reason!),
                      trailing: IconButton(
                        key: ValueKey(
                          'blocked-date-delete-${blockedDates[i].id}',
                        ),
                        tooltip: 'Remove blocked date',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _busy
                            ? null
                            : () => _remove(blockedDates[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const ValueKey('add-blocked-date'),
            onPressed: _loading || _busy ? null : _add,
            icon: const Icon(Icons.add),
            label: const Text('Add Blocked Date'),
          ),
        ],
      ],
    );
  }
}

class _AddBlockedDateDialog extends StatefulWidget {
  const _AddBlockedDateDialog();

  @override
  State<_AddBlockedDateDialog> createState() => _AddBlockedDateDialogState();
}

class _AddBlockedDateDialogState extends State<_AddBlockedDateDialog> {
  late DateTime _date;
  late final TextEditingController _dateController;
  final _reasonController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _date = dateOnly(DateTime.now());
    _dateController = TextEditingController(
      text: formatSlotDate(formatIsoDate(_date)),
    );
  }

  @override
  void dispose() {
    _dateController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (_saving) return;
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(today) ? today : _date,
      firstDate: today,
      lastDate: DateTime(today.year + 2, 12, 31),
      helpText: 'Select blocked date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = dateOnly(picked);
      _dateController.text = formatSlotDate(formatIsoDate(_date));
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<OrganizationProvider>().addBlockedDate(
        date: formatIsoDate(_date),
        reason: _reasonController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Blocked Date'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: AppSpacing.md),
            ],
            TextFormField(
              key: const ValueKey('blocked-date-field'),
              controller: _dateController,
              readOnly: true,
              enabled: !_saving,
              onTap: _pickDate,
              decoration: const InputDecoration(
                labelText: 'Date',
                prefixIcon: Icon(Icons.calendar_today_outlined),
                suffixIcon: Icon(Icons.arrow_drop_down),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const ValueKey('blocked-date-reason'),
              controller: _reasonController,
              enabled: !_saving,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Private reason (optional)',
                hintText: 'e.g. Team retreat',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('blocked-date-submit'),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add date'),
        ),
      ],
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AuthProvider>().changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Change Password'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                key: const ValueKey('admin-password-current'),
                controller: _currentController,
                enabled: !_saving,
                obscureText: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Current Password',
                ),
                validator: (value) => (value == null || value.isEmpty)
                    ? 'Current password is required'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const ValueKey('admin-password-new'),
                controller: _newController,
                enabled: !_saving,
                obscureText: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'New Password'),
                validator: (value) => (value ?? '').length < 6
                    ? 'New password must be at least 6 characters'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const ValueKey('admin-password-confirm'),
                controller: _confirmController,
                enabled: !_saving,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your new password';
                  }
                  if (value != _newController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('admin-password-submit'),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Update password'),
        ),
      ],
    );
  }
}
