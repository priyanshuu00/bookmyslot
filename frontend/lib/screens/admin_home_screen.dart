import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/slot_model.dart';
import '../providers/auth_provider.dart';
import '../providers/slot_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/slot_card.dart';
import '../widgets/state_views.dart';
import '../widgets/theme_mode_button.dart';
import 'admin_analytics_screen.dart';
import 'admin_bookings_screen.dart';
import 'admin_qr_scanner_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  bool _loading = true;
  String? _error;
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
      await context.read<SlotProvider>().fetchSlots();
      if (!mounted || requestId != _requestId) return;
      setState(() {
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

  Future<void> _openBookings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AdminBookingsScreen()),
    );
  }

  Future<void> _openScanner() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AdminQrScannerScreen()),
    );
  }

  Future<void> _openAnalytics() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AdminAnalyticsScreen()),
    );
  }

  Future<void> _openSlotSheet({Slot? existing}) async {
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
        child: _loading
            ? const LoadingView(message: 'Loading slots…')
            : _error != null && slots.isEmpty
            ? ErrorView(message: _error!, onRetry: _loadSlots)
            : ListView(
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
                          Text('Slot manager', style: textTheme.headlineMedium),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Create, edit, or remove slots. Booked slots are locked.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          FilledButton.icon(
                            onPressed: busy ? null : () => _openSlotSheet(),
                            icon: const Icon(Icons.add),
                            label: const Text('Create slot'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton.icon(
                            onPressed: _openBookings,
                            icon: const Icon(Icons.list_alt_outlined),
                            label: const Text('View all bookings'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _openScanner,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                    ),
                                  ),
                                  icon: const Icon(Icons.qr_code_scanner),
                                  label: const Text('Scan QR'),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _openAnalytics,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                    ),
                                  ),
                                  icon: const Icon(Icons.analytics_outlined),
                                  label: const Text('Analytics'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          if (_error != null) ...[
                            ErrorBanner(message: _error!),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'All slots',
                                  style: textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                '${slots.length} total',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (slots.isEmpty)
                            const EmptyView(
                              icon: Icons.event_note_outlined,
                              title: 'No slots yet',
                              message: 'Use Create slot to add your first appointment time. It will show up here for users to book.',
                            )
                          else
                            for (final slot in slots)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: SlotCard(
                                  slot: slot,
                                  trailing: _buildSlotActions(slot, busy),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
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
        );
      } else {
        saved = await provider.updateSlot(
          widget.existing!.id,
          date: date,
          startTime: startTime,
          endTime: endTime,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(saved);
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
                    Text(
                      isEditing ? 'Edit slot' : 'Create slot',
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      isEditing
                          ? 'Update the date or 24-hour times. Booked slots cannot be edited.'
                          : 'Pick a date and 24-hour start and end times.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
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
                    Text('Start time', style: labelStyle),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _startController,
                      readOnly: true,
                      enabled: !_saving,
                      onTap: () => _pickTime(isStart: true),
                      decoration: const InputDecoration(
                        hintText: 'HH:MM',
                        prefixIcon: Icon(Icons.schedule_outlined),
                      ),
                      validator: _validateTime,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('End time', style: labelStyle),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: _endController,
                      readOnly: true,
                      enabled: !_saving,
                      onTap: () => _pickTime(isStart: false),
                      decoration: const InputDecoration(
                        hintText: 'HH:MM',
                        prefixIcon: Icon(Icons.schedule_outlined),
                      ),
                      validator: _validateEndTime,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: _saving
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Text('Saving…'),
                              ],
                            )
                          : Text(isEditing ? 'Save changes' : 'Create slot'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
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
