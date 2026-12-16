import 'package:material_ui/material_ui.dart';

import '../models/booking_model.dart';
import '../models/slot_model.dart';
import '../theme/app_theme.dart';

enum StatusTone { available, booked, cancelled }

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
        tone: StatusTone.booked,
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

  Color get _background {
    return switch (tone) {
      StatusTone.available => AppColors.availableContainer,
      StatusTone.booked => AppColors.bookedContainer,
      StatusTone.cancelled => AppColors.cancelledContainer,
    };
  }

  Color get _foreground {
    return switch (tone) {
      StatusTone.available => AppColors.available,
      StatusTone.booked => AppColors.booked,
      StatusTone.cancelled => AppColors.cancelled,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: _foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: _foreground),
          ),
        ],
      ),
    );
  }
}
