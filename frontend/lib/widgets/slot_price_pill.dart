import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Subtle pill showing a slot's price (`Free` or `₹500`).
class SlotPricePill extends StatelessWidget {
  const SlotPricePill({super.key, required this.label, this.onPrimary = false});

  final String label;
  final bool onPrimary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: onPrimary
            ? scheme.onPrimaryContainer.withValues(alpha: 0.12)
            : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: onPrimary
              ? scheme.onPrimaryContainer
              : scheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
