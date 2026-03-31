import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../theme/app_design_system.dart';
import '../models/admin_dashboard_metrics.dart';

class AdminPerformanceDashboard extends StatelessWidget {
  const AdminPerformanceDashboard({
    super.key,
    required this.metrics,
    required this.title,
    required this.refreshTooltip,
    required this.mostViewedLabel,
    required this.mostReservedLabel,
    required this.topRatedLabel,
    required this.viewsCountLabel,
    required this.reservationsCountLabel,
    required this.onRefresh,
    required this.panelBuilder,
    required this.overviewStats,
    required this.userStats,
    required this.requestStats,
    required this.overviewTabLabel,
    required this.restaurantsTabLabel,
    required this.usersTabLabel,
    required this.requestsTabLabel,
    required this.submissionTrendTitle,
    required this.userActivityMixTitle,
    required this.chartEmptyLabel,
    required this.submissionTrend,
    required this.userActivityMix,
    required this.cityBreakdownTitle,
    required this.requestBreakdownTitle,
    required this.cityBreakdown,
    required this.requestBreakdown,
  });

  final AdminDashboardMetrics metrics;
  final String title;
  final String refreshTooltip;
  final String mostViewedLabel;
  final String mostReservedLabel;
  final String topRatedLabel;
  final String Function(int count) viewsCountLabel;
  final String Function(int count) reservationsCountLabel;
  final VoidCallback onRefresh;
  final List<AdminDashboardStat> overviewStats;
  final List<AdminDashboardStat> userStats;
  final List<AdminDashboardStat> requestStats;
  final String overviewTabLabel;
  final String restaurantsTabLabel;
  final String usersTabLabel;
  final String requestsTabLabel;
  final String submissionTrendTitle;
  final String userActivityMixTitle;
  final String chartEmptyLabel;
  final List<AdminChartPoint> submissionTrend;
  final List<AdminChartPoint> userActivityMix;
  final String cityBreakdownTitle;
  final String requestBreakdownTitle;
  final List<AdminChartPoint> cityBreakdown;
  final List<AdminChartPoint> requestBreakdown;
  final Widget Function({
    required Widget child,
    EdgeInsetsGeometry padding,
  }) panelBuilder;

  @override
  Widget build(BuildContext context) {
    final cards = [
      if (metrics.mostViewed != null)
        _AdminPerformanceCard(
          title: mostViewedLabel,
          item: metrics.mostViewed!,
          icon: Icons.visibility_outlined,
          color: Colors.indigo,
          valueLabel: viewsCountLabel(metrics.mostViewed!.value),
          panelBuilder: panelBuilder,
        ),
      if (metrics.mostReserved != null)
        _AdminPerformanceCard(
          title: mostReservedLabel,
          item: metrics.mostReserved!,
          icon: Icons.event_seat_outlined,
          color: Colors.teal,
          valueLabel: reservationsCountLabel(metrics.mostReserved!.value),
          panelBuilder: panelBuilder,
        ),
      if (metrics.topRated != null)
        _AdminPerformanceCard(
          title: topRatedLabel,
          item: metrics.topRated!,
          icon: Icons.workspace_premium_outlined,
          color: Colors.amber[800]!,
          valueLabel: metrics.topRated!.subtitle ?? '${metrics.topRated!.value}',
          panelBuilder: panelBuilder,
        ),
    ];

    if (cards.isEmpty) return const SizedBox();

    return DefaultTabController(
      length: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              IconButton(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
                tooltip: refreshTooltip,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.small),
          TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: overviewTabLabel),
              Tab(text: restaurantsTabLabel),
              Tab(text: usersTabLabel),
              Tab(text: requestsTabLabel),
            ],
          ),
          const SizedBox(height: AppSpacing.small),
          SizedBox(
            height: 420,
            child: TabBarView(
              children: [
                _AdminDashboardTab(
                  stats: overviewStats,
                  panelBuilder: panelBuilder,
                  chartTitle: submissionTrendTitle,
                  chartPoints: submissionTrend,
                  chartEmptyLabel: chartEmptyLabel,
                ),
                SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.small,
                        runSpacing: AppSpacing.small,
                        children: cards,
                      ),
                      const SizedBox(height: AppSpacing.small),
                      _AdminMiniBarChart(
                        title: cityBreakdownTitle,
                        points: cityBreakdown,
                        emptyLabel: chartEmptyLabel,
                        panelBuilder: panelBuilder,
                      ),
                    ],
                  ),
                ),
                _AdminDashboardTab(
                  stats: userStats,
                  panelBuilder: panelBuilder,
                  chartTitle: userActivityMixTitle,
                  chartPoints: userActivityMix,
                  chartEmptyLabel: chartEmptyLabel,
                ),
                _AdminDashboardTab(
                  stats: requestStats,
                  panelBuilder: panelBuilder,
                  chartTitle: requestBreakdownTitle,
                  chartPoints: requestBreakdown,
                  chartEmptyLabel: chartEmptyLabel,
                  chartStyle: _AdminChartStyle.pie,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminDashboardTab extends StatelessWidget {
  const _AdminDashboardTab({
    required this.stats,
    required this.panelBuilder,
    required this.chartTitle,
    required this.chartPoints,
    required this.chartEmptyLabel,
    this.chartStyle = _AdminChartStyle.bar,
  });

  final List<AdminDashboardStat> stats;
  final Widget Function({
    required Widget child,
    EdgeInsetsGeometry padding,
  }) panelBuilder;
  final String chartTitle;
  final List<AdminChartPoint> chartPoints;
  final String chartEmptyLabel;
  final _AdminChartStyle chartStyle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: stats
                .map(
                  (stat) => SizedBox(
                    width: 240,
                    child: panelBuilder(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: stat.color.withValues(alpha: 0.14),
                              child: Icon(stat.icon, color: stat.color),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              stat.value,
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              stat.label,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (stat.subtitle.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                stat.subtitle,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFFD1C19B),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.small),
          _AdminMiniBarChart(
            title: chartTitle,
            points: chartPoints,
            emptyLabel: chartEmptyLabel,
            panelBuilder: panelBuilder,
            chartStyle: chartStyle,
          ),
        ],
      ),
    );
  }
}

enum _AdminChartStyle { bar, line, pie }

class _AdminMiniBarChart extends StatelessWidget {
  const _AdminMiniBarChart({
    required this.title,
    required this.points,
    required this.emptyLabel,
    required this.panelBuilder,
    this.chartStyle = _AdminChartStyle.bar,
  });

  final String title;
  final List<AdminChartPoint> points;
  final String emptyLabel;
  final Widget Function({
    required Widget child,
    EdgeInsetsGeometry padding,
  }) panelBuilder;
  final _AdminChartStyle chartStyle;

  @override
  Widget build(BuildContext context) {
    return panelBuilder(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            if (points.isEmpty)
              Text(
                emptyLabel,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFFD1C19B),
                ),
              )
            else
              SizedBox(
                height: 220,
                child: switch (chartStyle) {
                  _AdminChartStyle.line => _AdminLineChart(points: points),
                  _AdminChartStyle.pie => _AdminPieChart(points: points),
                  _AdminChartStyle.bar => _AdminBarPlot(points: points),
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _AdminLineChart extends StatelessWidget {
  const _AdminLineChart({required this.points});

  final List<AdminChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxY = points.map((point) => point.value).reduce((a, b) => a > b ? a : b);
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY <= 0 ? 1 : maxY + 1,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    points[index].label,
                    style: const TextStyle(color: Color(0xFFD1C19B), fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            isCurved: true,
            color: AppDesignSystem.primary,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: AppDesignSystem.primary.withValues(alpha: 0.16),
            ),
            spots: [
              for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].value),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminBarPlot extends StatelessWidget {
  const _AdminBarPlot({required this.points});

  final List<AdminChartPoint> points;

  @override
  Widget build(BuildContext context) {
    final maxY = points.map((point) => point.value).reduce((a, b) => a > b ? a : b);
    return BarChart(
      BarChartData(
        minY: 0,
        maxY: maxY <= 0 ? 1 : maxY + 1,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    points[index].label,
                    style: const TextStyle(color: Color(0xFFD1C19B), fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < points.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: points[i].value,
                  color: AppDesignSystem.primary,
                  borderRadius: BorderRadius.circular(8),
                  width: 18,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _AdminPieChart extends StatelessWidget {
  const _AdminPieChart({required this.points});

  final List<AdminChartPoint> points;

  @override
  Widget build(BuildContext context) {
    const palette = [
      Colors.amber,
      Colors.greenAccent,
      Colors.redAccent,
      Colors.lightBlueAccent,
      Colors.purpleAccent,
    ];
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 32,
              sections: [
                for (var i = 0; i < points.length; i++)
                  PieChartSectionData(
                    value: points[i].value <= 0 ? 0.01 : points[i].value,
                    title: points[i].value.toStringAsFixed(0),
                    color: palette[i % palette.length],
                    radius: 52,
                    titleStyle: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < points.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: palette[i % palette.length],
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${points[i].label} (${points[i].value.toStringAsFixed(0)})',
                          style: const TextStyle(
                            color: Color(0xFFD1C19B),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminPerformanceCard extends StatelessWidget {
  const _AdminPerformanceCard({
    required this.title,
    required this.item,
    required this.icon,
    required this.color,
    required this.valueLabel,
    required this.panelBuilder,
  });

  final String title;
  final RestaurantDashboardItem item;
  final IconData icon;
  final Color color;
  final String valueLabel;
  final Widget Function({
    required Widget child,
    EdgeInsetsGeometry padding,
  }) panelBuilder;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: panelBuilder(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.14),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                item.restaurant.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${item.restaurant.city} • ${item.restaurant.category}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFFD1C19B)),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  valueLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
