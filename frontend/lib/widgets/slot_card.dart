import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/slot_model.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import 'session_mode_badge.dart';
import 'slot_price_pill.dart';
import 'status_badge.dart';

/// Spacious outlined card showing a slot's time range, date, and status.
class SlotCard extends StatelessWidget {
  const SlotCard({super.key, required this.slot, this.trailing, this.onTap});

  final Slot slot;

  /// Optional action area shown below the slot details (for example a Book
  /// or Edit button).
  final Widget? trailing;

  /// When set, the whole card becomes tappable and shows a chevron.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final use24Hour = context.watch<ThemeProvider>().use24HourFormat;
    final serviceName = slot.serviceName?.trim() ?? '';
    final formattedPrice = slot.formattedPrice;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_outlined,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                formatTimeRange(
                                  slot.startTime,
                                  slot.endTime,
                                  use24Hour: use24Hour,
                                ),
                                style: textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                formatSlotDate(slot.date),
                                style: textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (serviceName.isNotEmpty ||
                            formattedPrice != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (serviceName.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.sell_outlined,
                                      size: 16,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        serviceName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodyMedium,
                                      ),
                                    ),
                                  ],
                                ),
                              if (formattedPrice != null)
                                SlotPricePill(label: formattedPrice),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        SessionModeBadge(isOnline: slot.isOnline),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  StatusBadge.slot(slot.status),
                  if (onTap != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                  ],
                ],
              ),
              if (trailing != null) ...[
                const SizedBox(height: AppSpacing.md),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
