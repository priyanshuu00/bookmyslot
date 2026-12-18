import 'package:material_ui/material_ui.dart';

import '../models/booking_model.dart';
import '../models/slot_model.dart';
import '../theme/app_theme.dart';

enum StatusTone {
  available,
  booked,
  confirmed,
  cancelled,
  checkedIn,
  completed,
  noShow,
}

/// Pill badge that pairs a semantic color with its text label.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  factory StatusBadge.slot(SlotStatus status) {
    return switch (status) {
      SlotStatus.available => const StatusBadge(
        label: 'Available',
        tone: StatusTone.available,
        icon: Icons.check_circle_outline,
      ),
      SlotStatus.booked => const StatusBadge(
        label: 'Booked',
        tone: StatusTone.booked,
        icon: Icons.event_busy_outlined,
      ),
    };
  }

  factory StatusBadge.booking(BookingStatus status) {
    return switch (status) {
      BookingStatus.confirmed => const StatusBadge(
        label: 'Confirmed',
        tone: StatusTone.confirmed,
        icon: Icons.check_circle_outline,
      ),
      BookingStatus.cancelled => const StatusBadge(
        label: 'Cancelled',
        tone: StatusTone.cancelled,
        icon: Icons.cancel_outlined,
      ),
    };
  }

  final String label;
  final StatusTone tone;
  final IconData? icon;

  StatusColors _colors(AppStatusColors status) {
    return switch (tone) {
      StatusTone.available => status.available,
      StatusTone.booked => status.booked,
      StatusTone.confirmed => status.confirmed,
      StatusTone.cancelled => status.cancelled,
      StatusTone.checkedIn => status.checkedIn,
      StatusTone.completed => status.completed,
      StatusTone.noShow => status.noShow,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors(AppStatusColors.of(context));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: colors.foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: colors.foreground),
          ),
        ],
      ),
    );
  }
}
