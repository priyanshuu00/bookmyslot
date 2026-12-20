import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/analytics_model.dart';
import '../providers/booking_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/customer_history_sheet.dart';
import '../widgets/error_banner.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({
    super.key,
    this.embedded = false,
    this.header,
    this.onRefresh,
  });

  /// Renders the analytics body without a Scaffold/AppBar for tab embedding.
  final bool embedded;

  /// Optional widget shown above the analytics content (for example the
  /// dashboard hero banner).
  final Widget? header;

  /// Overrides the pull-to-refresh action when embedded.
  final Future<void> Function()? onRefresh;

  @override
  State<AdminAnalyticsScreen> createState() => AdminAnalyticsScreenState();
}

class AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  bool _loading = true;
  String? _error;
  AdminAnalytics? _analytics;
  NoShowReport? _noShows;
  int _requestId = 0;

  double get _maxWidth => widget.embedded ? 760 : 560;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// Reloads analytics without replacing the current content with a skeleton.
  Future<void> refresh() => _load(showSpinner: false);

  Future<void> _load({bool showSpinner = true}) async {
    final requestId = ++_requestId;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final provider = context.read<BookingProvider>();
      final results = await Future.wait<Object>([
        provider.fetchAdminAnalytics(),
        provider.fetchNoShows(),
      ]);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _analytics = results[0] as AdminAnalytics;
        _noShows = results[1] as NoShowReport;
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

  @override
  Widget build(BuildContext context) {
    final body = _buildBody(context);
    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: SafeArea(child: body),
    );
  }

  Widget _buildSkeleton() {
    return ListView(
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
            constraints: BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.header != null) ...[
                  widget.header!,
                  const SizedBox(height: AppSpacing.lg),
                ],
                const _KpiSkeletonGrid(),
                const SizedBox(height: AppSpacing.md),
                const _ChartSkeletonCard(height: 160),
                const SizedBox(height: AppSpacing.md),
                const _ChartSkeletonCard(height: 150),
                const SizedBox(height: AppSpacing.md),
                const _ChartSkeletonCard(height: 120),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(String message) {
    final errorView = ErrorView(message: message, onRetry: _load);
    if (widget.header == null) return errorView;
    return ListView(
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
            constraints: BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                widget.header!,
                const SizedBox(height: AppSpacing.lg),
                errorView,
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) return _buildSkeleton();
    if (_error != null && _analytics == null) {
      return _buildErrorState(_error!);
    }
    final analytics = _analytics;
    final noShows = _noShows;
    if (analytics == null || noShows == null) {
      return _buildErrorState(_error ?? 'Analytics unavailable.');
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? refresh,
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
              constraints: BoxConstraints(maxWidth: _maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.header != null) ...[
                    widget.header!,
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  if (_error != null) ...[
                    ErrorBanner(message: _error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (analytics.totalAppointments == 0)
                    const EmptyView(
                      icon: Icons.insights_outlined,
                      title: 'No analytics yet',
                      message: 'KPIs and charts will appear once bookings start coming in.',
                    )
                  else ...[
                    _KpiGrid(analytics: analytics),
                    const SizedBox(height: AppSpacing.md),
                    _StatusBreakdownCard(analytics: analytics),
                    const SizedBox(height: AppSpacing.md),
                    _PopularTimesCard(popularTimes: analytics.popularTimes),
                    const SizedBox(height: AppSpacing.md),
                    _NoShowWatchlist(customers: noShows.customers),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.analytics});

  final AdminAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final items = <(String, String)>[
      ('Total Appointments', '${analytics.totalAppointments}'),
      ('Completed', '${analytics.completed}'),
      ('Cancelled', '${analytics.cancelled}'),
      ('No-Shows', '${analytics.noShows}'),
      ('Attendance Rate', _formatPercent(analytics.attendanceRate)),
      ('No-Show Rate', _formatPercent(analytics.noShowRate)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.sm;
        final columns = constraints.maxWidth >= 480 ? 3 : 2;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < items.length; i++)
              SizedBox(
                width: width,
                child: _KpiCard(label: items[i].$1, value: items[i].$2)
                    .animate(delay: (i * 35).ms)
                    .fadeIn(duration: 240.ms, curve: Curves.easeOut)
                    .slideY(
                      begin: 0.06,
                      end: 0,
                      duration: 240.ms,
                      curve: Curves.easeOutCubic,
                    ),
              ),
          ],
        );
      },
    );
  }
}

class _KpiSkeletonGrid extends StatelessWidget {
  const _KpiSkeletonGrid();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.sm;
        final columns = constraints.maxWidth >= 480 ? 3 : 2;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < 6; i++)
              SizedBox(width: width, child: const _KpiSkeletonCard()),
          ],
        );
      },
    );
  }
}

class _KpiSkeletonCard extends StatelessWidget {
  const _KpiSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(width: 84, height: 14),
            SizedBox(height: AppSpacing.sm),
            SkeletonBox(width: 56, height: 24),
          ],
        ),
      ),
    );
  }
}

class _ChartSkeletonCard extends StatelessWidget {
  const _ChartSkeletonCard({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(width: 130, height: 18),
            const SizedBox(height: AppSpacing.md),
            SkeletonBox(width: double.infinity, height: height),
          ],
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(value, style: textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  const _StatusBreakdownCard({required this.analytics});

  final AdminAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final statusColors = AppStatusColors.of(context);
    final entries = [
      _StatusSlice(
        'Confirmed',
        analytics.confirmed,
        statusColors.confirmed.foreground,
      ),
      _StatusSlice(
        'Checked In',
        analytics.checkedIn,
        statusColors.checkedIn.foreground,
      ),
      _StatusSlice(
        'Completed',
        analytics.completed,
        statusColors.completed.foreground,
      ),
      _StatusSlice(
        'Cancelled',
        analytics.cancelled,
        statusColors.cancelled.foreground,
      ),
      _StatusSlice(
        'No Show',
        analytics.noShows,
        statusColors.noShow.foreground,
      ),
    ];
    final visible = entries.where((entry) => entry.count > 0).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Status breakdown', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  'No status data yet.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else ...[
              SizedBox(
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 48,
                        sectionsSpace: 2,
                        sections: [
                          for (final entry in visible)
                            PieChartSectionData(
                              value: entry.count.toDouble(),
                              color: entry.color,
                              radius: 42,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${analytics.totalAppointments}',
                          style: textTheme.titleLarge,
                        ),
                        Text(
                          'total',
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final entry in entries)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: entry.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${entry.label}: ${entry.count}',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusSlice {
  const _StatusSlice(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;
}

class _PopularTimesCard extends StatelessWidget {
  const _PopularTimesCard({required this.popularTimes});

  final List<PopularTime> popularTimes;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final maxCount = popularTimes.fold<int>(
      0,
      (max, item) => item.count > max ? item.count : max,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Popular times', style: textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Top start times by bookings',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (popularTimes.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  'No popular times yet.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              SizedBox(
                height: 190,
                child: BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxCount == 0 ? 1 : maxCount * 1.2,
                    alignment: BarChartAlignment.spaceAround,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            final index = value.toInt();
                            if (index < 0 || index >= popularTimes.length) {
                              return const SizedBox.shrink();
                            }
                            return SideTitleWidget(
                              meta: meta,
                              space: 6,
                              child: Text(
                                popularTimes[index].startTime,
                                style: textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < popularTimes.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: popularTimes[i].count.toDouble(),
                              color: scheme.primary,
                              width: 18,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                          ],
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

class _NoShowWatchlist extends StatelessWidget {
  const _NoShowWatchlist({required this.customers});

  final List<NoShowCustomer> customers;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'No-show watchlist',
                    style: textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${customers.length}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (customers.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  'No no-shows recorded.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (var i = 0; i < customers.length; i++) ...[
                if (i > 0) const Divider(),
                _NoShowCustomerTile(customer: customers[i]),
              ],
          ],
        ),
      ),
    );
  }
}

class _NoShowCustomerTile extends StatelessWidget {
  const _NoShowCustomerTile({required this.customer});

  final NoShowCustomer customer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final plural = customer.noShows == 1 ? '' : 's';
    final bookingPlural = customer.totalBookings == 1 ? '' : 's';
    return InkWell(
      onTap: () => showCustomerHistorySheet(context, userId: customer.userId),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(customer.name, style: textTheme.titleMedium),
                  if (customer.email.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      customer.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    '${customer.noShows} no-show$plural of '
                    '${customer.totalBookings} booking$bookingPlural',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            StatusBadge.attendance(customer.flagStatus),
          ],
        ),
      ),
    );
  }
}

String _formatPercent(double value) {
  final text = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '$text%';
}
