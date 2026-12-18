import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/booking_model.dart';
import '../providers/booking_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/status_badge.dart';

class QrTicketScreen extends StatefulWidget {
  const QrTicketScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<QrTicketScreen> createState() => _QrTicketScreenState();
}

class _QrTicketScreenState extends State<QrTicketScreen> {
  bool _loading = true;
  String? _error;
  String? _qrToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadQr());
  }

  Future<void> _loadQr() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await context.read<BookingProvider>().fetchBookingQr(
        widget.booking.id,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (token == null || token.isEmpty) {
          _error = 'QR code is not available for this booking.';
        } else {
          _qrToken = token;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final booking = widget.booking;
    final slot = booking.slot;
    final ticketCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Booking reference',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusBadge.booking(booking.status),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('#${booking.id}', style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.md),
            if (slot == null)
              Text(
                'Slot details unavailable',
                style: textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              )
            else ...[
              _DetailRow(
                icon: Icons.calendar_today_outlined,
                label: formatSlotDate(slot.date),
              ),
              const SizedBox(height: AppSpacing.sm),
              _DetailRow(
                icon: Icons.schedule_outlined,
                label: formatTimeRange(slot.startTime, slot.endTime),
              ),
              if (slot.organization != null &&
                  slot.organization!.name.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                _DetailRow(
                  icon: Icons.storefront_outlined,
                  label: slot.organization!.name,
                ),
                if (slot.organization!.address != null &&
                    slot.organization!.address!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _DetailRow(
                    icon: Icons.place_outlined,
                    label: slot.organization!.address!,
                  ),
                ],
              ],
            ],
            const SizedBox(height: AppSpacing.lg),
            if (_loading)
              const SizedBox(
                height: 252,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _loadQr,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ] else
              LayoutBuilder(
                builder: (context, constraints) {
                  final qrSize = constraints.maxWidth >= 252
                      ? 220.0
                      : constraints.maxWidth - AppSpacing.md * 2;
                  return Center(
                    // Always white so camera scanners read it in dark mode.
                    child: Container(
                      key: const ValueKey('qr-code-card'),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: QrImageView(
                        data: _qrToken!,
                        version: QrVersions.auto,
                        size: qrSize,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Colors.black,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black,
                        ),
                        semanticsLabel: 'QR code for booking #${booking.id}',
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Show this QR code at the counter for check-in.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('QR Ticket')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: ticketCard
                    .animate()
                    .fadeIn(duration: 260.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: 0.05,
                      end: 0,
                      duration: 260.ms,
                      curve: Curves.easeOutCubic,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: scheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}
