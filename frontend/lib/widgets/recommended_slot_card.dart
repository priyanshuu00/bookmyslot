import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/slot_model.dart';
import '../providers/theme_provider.dart';
import '../screens/booking_confirmation_screen.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import 'slot_price_pill.dart';

/// Compact card for a ranked recommendation; tapping opens booking confirmation.
class RecommendedSlotCard extends StatelessWidget {
  const RecommendedSlotCard({
    super.key,
    required this.recommendation,
    this.onReturn,
  });

  final RecommendedSlot recommendation;

  /// Invoked when the pushed confirmation screen is popped.
  final VoidCallback? onReturn;

  Future<void> _open(BuildContext context) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingConfirmationScreen(slot: recommendation.slot),
      ),
    );
    onReturn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final slot = recommendation.slot;
    final use24Hour = context.watch<ThemeProvider>().use24HourFormat;
    final serviceName = slot.serviceName?.trim() ?? '';
    final formattedPrice = slot.formattedPrice;

    return SizedBox(
      width: 240,
      child: Card(
        child: InkWell(
          onTap: () => _open(context),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: scheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            recommendation.reason,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  formatTimeRange(
                    slot.startTime,
                    slot.endTime,
                    use24Hour: use24Hour,
                  ),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  formatSlotDate(slot.date),
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (serviceName.isNotEmpty || formattedPrice != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (serviceName.isNotEmpty)
                        Text(
                          serviceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium,
                        ),
                      if (formattedPrice != null)
                        SlotPricePill(label: formattedPrice),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
