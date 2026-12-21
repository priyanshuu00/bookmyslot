import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/organization_model.dart';
import '../models/slot_model.dart';
import '../providers/organization_provider.dart';
import '../providers/slot_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/recommended_slot_card.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/slot_card.dart';
import '../widgets/state_views.dart';
import 'booking_confirmation_screen.dart';

/// Public storefront for one business: details, recommendations, and slots.
class OrganizationDetailScreen extends StatefulWidget {
  const OrganizationDetailScreen({super.key, required this.organization});

  final OrganizationModel organization;

  @override
  State<OrganizationDetailScreen> createState() =>
      _OrganizationDetailScreenState();
}

class _OrganizationDetailScreenState extends State<OrganizationDetailScreen> {
  late OrganizationModel _organization;
  List<Slot> _slots = [];
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _organization = widget.organization;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final orgId = widget.organization.id;
    final orgProvider = context.read<OrganizationProvider>();
    final slotProvider = context.read<SlotProvider>();
    try {
      try {
        final fresh = await orgProvider.fetchOrganization(orgId);
        if (mounted && requestId == _requestId) {
          _organization = fresh;
        }
      } catch (_) {
        // Keep the summary passed from the directory if the refresh fails.
      }
      final slots = await slotProvider.fetchSlots(
        status: SlotStatus.available,
        organizationId: orgId,
      );
      try {
        await slotProvider.fetchRecommendations(
          limit: 5,
          organizationId: orgId,
        );
      } catch (_) {
        // Recommendations are supplementary; keep the slot list usable.
      }
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _slots = slots
            .where((slot) => slot.status == SlotStatus.available)
            .toList();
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

  Future<void> _openConfirmation(Slot slot) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingConfirmationScreen(slot: slot),
      ),
    );
    if (!mounted) return;
    await _load(showSpinner: false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final recommendations = context.watch<SlotProvider>().recommendations;
    final use24Hour = context.watch<ThemeProvider>().use24HourFormat;

    return Scaffold(
      appBar: AppBar(title: Text(_organization.name)),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _load(showSpinner: false),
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
                      _buildHeader(textTheme, scheme),
                      const SizedBox(height: AppSpacing.md),
                      _buildHoursPolicies(textTheme, scheme, use24Hour),
                      const SizedBox(height: AppSpacing.lg),
                      if (_loading)
                        _buildSkeleton()
                      else if (_error != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ErrorBanner(message: _error!),
                            const SizedBox(height: AppSpacing.sm),
                            OutlinedButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Try again'),
                            ),
                          ],
                        )
                      else ...[
                        if (recommendations.isNotEmpty) ...[
                          Text(
                            'Recommended for you',
                            style: textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            child: Row(
                              children: [
                                for (
                                  var i = 0;
                                  i < recommendations.length;
                                  i++
                                ) ...[
                                  if (i > 0)
                                    const SizedBox(width: AppSpacing.sm),
                                  RecommendedSlotCard(
                                    recommendation: recommendations[i],
                                    onReturn: () => _load(showSpinner: false),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Available Slots',
                                style: textTheme.titleLarge,
                              ),
                            ),
                            Text(
                              '${_slots.length} available',
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (_slots.isEmpty)
                          const EmptyView(
                            icon: Icons.event_busy_outlined,
                            title: 'No available slots right now',
                            message: 'Check back soon for new appointment times at this business.',
                          )
                        else
                          for (var i = 0; i < _slots.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child:
                                  SlotCard(
                                        slot: _slots[i],
                                        onTap: () =>
                                            _openConfirmation(_slots[i]),
                                      )
                                      .animate(delay: (i * 35).ms)
                                      .fadeIn(
                                        duration: 220.ms,
                                        curve: Curves.easeOut,
                                      )
                                      .slideY(
                                        begin: 0.04,
                                        end: 0,
                                        duration: 220.ms,
                                        curve: Curves.easeOutCubic,
                                      ),
                            ),
                      ],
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

  Widget _buildHeader(TextTheme textTheme, ColorScheme scheme) {
    final org = _organization;
    final address = org.address;
    final phone = org.phone;
    final description = org.description;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    _categoryIcon(org.category),
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(org.name, style: textTheme.titleLarge),
                      const SizedBox(height: 4),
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
                          org.category.apiValue,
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
            if (description != null && description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(description, style: textTheme.bodyMedium),
            ],
            const SizedBox(height: AppSpacing.md),
            _InfoRow(icon: Icons.location_city_outlined, text: org.city),
            if (address != null && address.isNotEmpty) ...[
              const SizedBox(height: 6),
              _InfoRow(icon: Icons.place_outlined, text: address),
            ],
            if (phone != null && phone.isNotEmpty) ...[
              const SizedBox(height: 6),
              _InfoRow(icon: Icons.phone_outlined, text: phone),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHoursPolicies(
    TextTheme textTheme,
    ColorScheme scheme,
    bool use24Hour,
  ) {
    final org = _organization;
    final hours = org.workingHours;
    final cutoffHours = org.cancellationCutoffHours;
    final note = org.cancellationPolicyNote?.trim() ?? '';
    return Card(
      key: const ValueKey('organization-hours-policies'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.schedule_outlined, size: 20, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Text('Hours & Policies', style: textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (hours != null && hours.isNotEmpty)
              for (final day in workingDayKeys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text(
                          _dayLabel(day),
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _formatWorkingDay(hours[day], use24Hour),
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            if (hours != null && hours.isNotEmpty)
              const SizedBox(height: AppSpacing.sm),
            _InfoRow(
              icon: Icons.timer_outlined,
              text: 'Typical appointment: ${org.defaultSlotDuration} min',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.event_available_outlined,
              text: 'Advance booking: up to ${org.advanceBookingDays} days',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              icon: Icons.policy_outlined,
              text: cutoffHours > 0
                  ? 'Free cancellation up to $cutoffHours hours before the appointment.'
                  : 'Cancellation allowed anytime before the appointment.',
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 6),
              _InfoRow(icon: Icons.notes_outlined, text: note),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SkeletonBox(width: 180, height: 22),
        SizedBox(height: AppSpacing.md),
        SkeletonBox(width: double.infinity, height: 120),
        SizedBox(height: AppSpacing.lg),
        SkeletonBox(width: 160, height: 22),
        SizedBox(height: AppSpacing.md),
        SkeletonBox(width: double.infinity, height: 104),
        SizedBox(height: AppSpacing.sm),
        SkeletonBox(width: double.infinity, height: 104),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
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

String _dayLabel(String key) => switch (key) {
  'mon' => 'Mon',
  'tue' => 'Tue',
  'wed' => 'Wed',
  'thu' => 'Thu',
  'fri' => 'Fri',
  'sat' => 'Sat',
  _ => 'Sun',
};

String _formatWorkingDay(WorkingDayHours? hours, bool use24Hour) {
  if (hours == null || !hours.enabled) return 'Closed';
  return formatTimeRange(hours.open, hours.close, use24Hour: use24Hour);
}
