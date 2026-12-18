import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../models/booking_model.dart';
import '../providers/booking_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';

class AdminQrScannerScreen extends StatefulWidget {
  const AdminQrScannerScreen({super.key});

  @override
  State<AdminQrScannerScreen> createState() => _AdminQrScannerScreenState();
}

class _AdminQrScannerScreenState extends State<AdminQrScannerScreen> {
  late final MobileScannerController _controller;
  bool _processing = false;
  bool _confirmationOpen = false;
  bool _cameraUnavailable = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // autoStart is off so a failed camera start falls back to manual entry.
    _controller = MobileScannerController(autoStart: false);
    unawaited(_startScanner());
  }

  Future<void> _startScanner() async {
    try {
      await _controller.start();
    } catch (_) {
      if (mounted) setState(() => _cameraUnavailable = true);
    }
  }

  @override
  void dispose() {
    unawaited(_controller.dispose().catchError((_) {}));
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_processing) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        unawaited(_checkIn(raw));
        return;
      }
    }
  }

  Future<void> _checkIn(String qrToken) async {
    if (_processing) return;
    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      final booking = await context.read<BookingProvider>().checkInByQr(
        qrToken,
      );
      HapticFeedback.lightImpact();
      if (!mounted) return;
      setState(() => _confirmationOpen = true);
      await _showConfirmation(booking);
      if (!mounted) return;
      setState(() {
        _processing = false;
        _confirmationOpen = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _processing = false;
        _confirmationOpen = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _showConfirmation(Booking booking) {
    final slot = booking.slot;
    final checkedInAt = booking.checkedInAt?.toLocal();
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.check_circle_outline,
          size: 40,
          color: Theme.of(dialogContext).colorScheme.primary,
        ),
        title: const Text('Check-in successful'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ConfirmationDetail(
              label: 'Customer',
              value: booking.user?.name ?? 'Unknown customer',
            ),
            if (slot != null)
              _ConfirmationDetail(
                label: 'Slot',
                value:
                    '${formatSlotDate(slot.date)}\n'
                    '${formatTimeRange(slot.startTime, slot.endTime)}',
              ),
            _ConfirmationDetail(
              label: 'Checked in at',
              value: checkedInAt == null
                  ? 'Just now'
                  : _formatTimestamp(checkedInAt),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Scan next'),
          ),
        ],
      ),
    );
  }

  Future<void> _enterManually() async {
    if (_processing) return;
    var code = '';
    final entered = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Enter code manually'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'QR code token'),
          onChanged: (value) => code = value,
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(code.trim()),
            child: const Text('Check in'),
          ),
        ],
      ),
    );
    if (entered == null || entered.isEmpty || !mounted) return;
    await _checkIn(entered);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_cameraUnavailable)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Text(
                          'Camera unavailable. Use Enter code manually to check in.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    MobileScanner(controller: _controller, onDetect: _onDetect),
                  IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                          // White frame stays visible over any camera feed.
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                  ),
                  if (_processing && !_confirmationOpen)
                    ColoredBox(
                      color: scheme.scrim.withValues(alpha: 0.4),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ErrorBanner(message: _error!),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      "Align the customer's QR ticket inside the frame.",
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: _processing ? null : _enterManually,
                      icon: const Icon(Icons.keyboard_outlined),
                      label: const Text('Enter code manually'),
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
}

String _formatTimestamp(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${formatSlotDate(formatIsoDate(local))} $hour:$minute';
}

class _ConfirmationDetail extends StatelessWidget {
  const _ConfirmationDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(value, style: textTheme.titleMedium),
        ],
      ),
    );
  }
}
