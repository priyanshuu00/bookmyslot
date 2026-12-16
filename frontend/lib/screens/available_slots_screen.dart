import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/slot_model.dart';
import '../providers/slot_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSlots());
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
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingConfirmationScreen(slot: slot),
      ),
    );
    if (!mounted) return;
    await _loadSlots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Available Slots')),
      body: SafeArea(child: _buildBody(Theme.of(context).textTheme)),
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    if (_loading) return const LoadingView(message: 'Loading available slots…');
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
      onRefresh: () => _loadSlots(showSpinner: false),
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
                      color: AppColors.onSurfaceVariant,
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
