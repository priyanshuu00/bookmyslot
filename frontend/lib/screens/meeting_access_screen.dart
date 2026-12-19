import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/booking_model.dart';
import '../models/meeting_access_model.dart';
import '../providers/booking_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatting.dart';
import '../widgets/error_banner.dart';
import '../widgets/session_mode_badge.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

/// Time-gated Jitsi meeting access for an online booking.
class MeetingAccessScreen extends StatefulWidget {
  const MeetingAccessScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<MeetingAccessScreen> createState() => _MeetingAccessScreenState();
}

class _MeetingAccessScreenState extends State<MeetingAccessScreen> {
  MeetingAccessModel? _access;
  bool _loading = true;
  bool _joining = false;
  String? _error;
  String? _launchError;
  int _secondsLeft = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool showSpinner = true}) async {
    _timer?.cancel();
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final access = await context.read<BookingProvider>().fetchMeetingAccess(
        widget.booking.id,
      );
      if (!mounted) return;
      setState(() {
        _access = access;
        _secondsLeft = access.unlocksInSeconds ?? 0;
        _error = null;
        _loading = false;
      });
      if (access.status == 'LOCKED') _startCountdown();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    if (_secondsLeft <= 0) {
      _load(showSpinner: false);
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
        _load(showSpinner: false);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  Future<void> _join() async {
    final url = _access?.meetingUrl;
    if (_joining || url == null || url.isEmpty) return;
    setState(() {
      _joining = true;
      _launchError = null;
    });
    try {
      final meetingUrl =
          await context.read<BookingProvider>().joinMeeting(
            widget.booking.id,
          ) ??
          url;
      if (!mounted) return;
      final launched = await launchUrl(
        Uri.parse(meetingUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) throw Exception('Could not launch the video link.');
      HapticFeedback.lightImpact();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _launchError = 'Could not open the video link. Copy it and open it in your browser.';
      });
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  Future<void> _copyLink() async {
    final url = _access?.meetingUrl;
    if (url == null || url.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Video link copied.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Online Session')),
      body: SafeArea(
        child: _loading
            ? const LoadingView(message: 'Checking your video link…')
            : _error != null
            ? ErrorView(message: _error!, onRetry: _load)
            : RefreshIndicator(
                onRefresh: () => _load(showSpinner: false),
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
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildSummary(context),
                            const SizedBox(height: AppSpacing.md),
                            if (_access?.status == 'LOCKED')
                              _buildLocked(context)
                            else if (_access?.status == 'EXPIRED')
                              _buildExpired(context)
                            else
                              _buildUnlocked(context),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final slot = widget.booking.slot;
    final organization = slot?.organization;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    organization != null && organization.name.isNotEmpty
                        ? organization.name
                        : 'Online appointment',
                    style: textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const SessionModeBadge(isOnline: true),
              ],
            ),
            if (slot != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                formatSlotDate(slot.date),
                style: textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formatTimeRange(slot.startTime, slot.endTime),
                style: textTheme.headlineSmall,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            StatusBadge.booking(widget.booking.status),
          ],
        ),
      ),
    );
  }

  Widget _buildLocked(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: scheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Icon(Icons.lock_clock_outlined, size: 32, color: scheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Your private video link unlocks 5 minutes before the session',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              _formatCountdown(_secondsLeft),
              style: textTheme.displaySmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _access?.message ?? 'Please wait for the countdown to finish.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpired(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          _access?.message ?? 'This online session window has ended.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildUnlocked(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.videocam_outlined, color: scheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Your video room is ready',
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Join from this device, or copy the private link to open it elsewhere.',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (_launchError != null) ...[
              const SizedBox(height: AppSpacing.md),
              ErrorBanner(message: _launchError!),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: _copyLink,
                icon: const Icon(Icons.copy_all_outlined),
                label: const Text('Copy video link'),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: _joining ? null : _join,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              icon: _joining
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.videocam_outlined),
              label: Text(
                _joining ? 'Opening video room…' : 'Join Video Session',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatCountdown(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final remainder = safe % 60;
  return [
    hours,
    minutes,
    remainder,
  ].map((part) => part.toString().padLeft(2, '0')).join(':');
}
