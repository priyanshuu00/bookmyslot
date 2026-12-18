import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/slot_model.dart';
import '../providers/slot_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/recommended_slot_card.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/slot_card.dart';
import '../widgets/state_views.dart';
import 'booking_confirmation_screen.dart';

class AvailableSlotsScreen extends StatefulWidget {
  const AvailableSlotsScreen({super.key});

  @override
  State<AvailableSlotsScreen> createState() => _AvailableSlotsScreenState();
}

class _AvailableSlotsScreenState extends State<AvailableSlotsScreen> {
  bool _loading = true;
  String? _error;
  List<Slot> _slots = [];
  String? _selectedDate;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSlots();
      _loadRecommendations();
    });
  }

  Future<void> _loadRecommendations() async {
    if (!mounted) return;
    try {
      await context.read<SlotProvider>().fetchRecommendations();
    } catch (_) {
      // Recommendations are supplementary; keep the slot list usable.
    }
  }

  Future<void> _loadSlots({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final slots = await context.read<SlotProvider>().fetchSlots(
        status: SlotStatus.available,
      );
      if (!mounted || requestId != _requestId) return;
      final available = slots
          .where((slot) => slot.status == SlotStatus.available)
          .toList();
      final dates = available.map((slot) => slot.date).toSet();
      setState(() {
        _slots = available;
        if (_selectedDate != null && !dates.contains(_selectedDate)) {
          _selectedDate = null;
        }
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
    await Future.wait([_loadSlots(), _loadRecommendations()]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Available Slots')),
      body: SafeArea(child: _buildBody(Theme.of(context).textTheme)),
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
                const SkeletonBox(width: 170, height: 24),
                const SizedBox(height: AppSpacing.md),
                const SkeletonBox(width: double.infinity, height: 112),
                const SizedBox(height: AppSpacing.lg),
                const SkeletonBox(width: 120, height: 16),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < 4; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  const _SlotSkeletonCard(),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    final slotProvider = context.watch<SlotProvider>();
    final recommendations = slotProvider.recommendations;
    final preferredTimeBucket = slotProvider.preferredTimeBucket;
    if (_loading) return _buildSkeleton();
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _loadSlots);
    }
    if (_slots.isEmpty) {
      return EmptyView(
        icon: Icons.event_busy_outlined,
        title: 'No slots available',
        message: 'New slots will appear here as soon as an admin adds them. Check back soon.',
        action: OutlinedButton.icon(
          onPressed: _loadSlots,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh'),
        ),
      );
    }

    final dates = _slots.map((slot) => slot.date).toSet().toList()..sort();
    final visible = _selectedDate == null
        ? _slots
        : _slots.where((slot) => slot.date == _selectedDate).toList();
    final countLabel =
        '${visible.length} available ${visible.length == 1 ? 'slot' : 'slots'}';

    return RefreshIndicator(
      onRefresh: () =>
          Future.wait([_loadSlots(showSpinner: false), _loadRecommendations()]),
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
                  if (recommendations.isNotEmpty) ...[
                    Text('Recommended for you', style: textTheme.titleLarge),
                    if (preferredTimeBucket != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Based on your ${preferredTimeBucket.toLowerCase()} bookings',
                        style: textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                              onReturn: () {
                                if (!mounted) return;
                                _loadSlots();
                                _loadRecommendations();
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('All dates'),
                          selected: _selectedDate == null,
                          onSelected: (_) =>
                              setState(() => _selectedDate = null),
                        ),
                        for (final date in dates) ...[
                          const SizedBox(width: AppSpacing.sm),
                          ChoiceChip(
                            label: Text(formatSlotDateShort(date)),
                            selected: _selectedDate == date,
                            onSelected: (_) =>
                                setState(() => _selectedDate = date),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    countLabel,
                    style: textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (visible.isEmpty)
                    EmptyView(
                      icon: Icons.event_busy_outlined,
                      title: 'No slots on this date',
                      message:
                          'Choose another date or view every available slot.',
                      action: OutlinedButton(
                        onPressed: () => setState(() => _selectedDate = null),
                        child: const Text('Show all dates'),
                      ),
                    )
                  else
                    for (final slot in visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: SlotCard(
                          slot: slot,
                          onTap: () => _openConfirmation(slot),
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

class _SlotSkeletonCard extends StatelessWidget {
  const _SlotSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Row(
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
            SkeletonBox(width: 78, height: 24, borderRadius: AppRadius.pill),
          ],
        ),
      ),
    );
  }
}
