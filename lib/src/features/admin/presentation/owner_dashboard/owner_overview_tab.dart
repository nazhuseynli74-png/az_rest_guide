import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/app_providers.dart';
import '../../../../data/profile_analytics.dart';
import '../../../../models/city.dart';
import '../../../../localization/app_localizations.dart';
import '../../../../models/payment_record.dart';
import '../../../../models/reservation_record.dart';
import '../../../../models/review.dart';
import '../../../../models/restaurant.dart';
import '../../../../models/support_ticket.dart';
import '../../../../theme/app_design_system.dart';
import '../../../discovery/presentation/city_map_page.dart';
import 'widgets/dashboard_primitives.dart';

class OwnerOverviewTab extends StatelessWidget {
  const OwnerOverviewTab({
    super.key,
    required this.restaurants,
    required this.selectedRestaurant,
    required this.metrics,
    required this.recentReservations,
    required this.reviews,
    required this.fcmToken,
    required this.userRole,
    required this.canManageSelectedRestaurant,
    required this.reservationDisplayCount,
    required this.hasMoreReservations,
    required this.paymentHistoryAsync,
    required this.supportTicketsAsync,
    required this.isUpdatingReservationStatus,
    required this.onRestaurantChanged,
    required this.onUpdateReservationStatus,
    required this.onLoadMoreReservations,
  });

  final List<Restaurant> restaurants;
  final Restaurant? selectedRestaurant;
  final ProfileMetrics metrics;
  final List<ReservationRecord> recentReservations;
  final List<Review> reviews;
  final String? fcmToken;
  final AppUserRole userRole;
  final bool canManageSelectedRestaurant;
  final int reservationDisplayCount;
  final bool hasMoreReservations;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;
  final AsyncValue<List<SupportTicket>> supportTicketsAsync;
  final bool isUpdatingReservationStatus;
  final ValueChanged<Restaurant?> onRestaurantChanged;
  final Future<void> Function(ReservationRecord, String) onUpdateReservationStatus;
  final VoidCallback onLoadMoreReservations;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final snapshot = _overviewSnapshot();
    final restaurant = snapshot.restaurant;
    final reservations = snapshot.reservations;
    final access = snapshot.access;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _OwnerOverviewLayout.fromWidth(constraints.maxWidth);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _HeroCard(
              restaurants: restaurants,
              restaurant: restaurant,
              todayReservations: snapshot.todayReservations,
              activeReservations: snapshot.activeReservations,
              onRestaurantChanged: onRestaurantChanged,
            ),
            const SizedBox(height: 24),
            _OverviewDashboardSection(
              restaurant: restaurant,
              metrics: metrics,
              todayReservations: snapshot.todayReservations,
              activeReservations: snapshot.activeReservations,
              paymentHistoryAsync: paymentHistoryAsync,
              supportTicketsAsync: supportTicketsAsync,
              metricWidth: layout.metricWidth,
            ),
            const SizedBox(height: 24),
            _ExecutiveSummarySection(
              restaurant: restaurant,
              reservations: reservations,
              reviews: reviews,
              paymentHistoryAsync: paymentHistoryAsync,
              supportTicketsAsync: supportTicketsAsync,
              metricWidth: layout.metricWidth,
            ),
            const SizedBox(height: 24),
            _MonetizationSection(
              restaurant: restaurant,
              paymentHistoryAsync: paymentHistoryAsync,
              access: access,
            ),
            const SizedBox(height: 24),
            _FeatureAccessSection(access: access),
            const SizedBox(height: 24),
            if (layout.useExecutiveGrid)
              _ExecutiveDesktopGrid(
                left: [
                  _RevenueAnalyticsSection(
                    restaurant: restaurant,
                    paymentHistoryAsync: paymentHistoryAsync,
                    metricWidth: (constraints.maxWidth - 76) / 4,
                  ),
                  _OperationsGrid(
                    restaurant: restaurant,
                    paymentHistoryAsync: paymentHistoryAsync,
                    supportTicketsAsync: supportTicketsAsync,
                  ),
                  _CampaignPerformanceSection(
                    restaurant: restaurant,
                    reservations: reservations,
                    paymentHistoryAsync: paymentHistoryAsync,
                  ),
                ],
                right: [
                  _ProfileCompletenessSection(
                    restaurant: restaurant,
                    reviews: reviews,
                    metricWidth: (constraints.maxWidth - 76) / 4,
                  ),
                  _NotificationCenterSection(
                    restaurant: restaurant,
                    reservations: reservations,
                    reviews: reviews,
                    supportTicketsAsync: supportTicketsAsync,
                    fcmToken: fcmToken,
                  ),
                  _ReportsCenterSection(
                    restaurant: restaurant,
                    reservations: reservations,
                    reviews: reviews,
                    paymentHistoryAsync: paymentHistoryAsync,
                    access: access,
                  ),
                ],
              )
            else ...[
              _RevenueAnalyticsSection(
                restaurant: restaurant,
                paymentHistoryAsync: paymentHistoryAsync,
                metricWidth: layout.metricWidth,
              ),
              const SizedBox(height: 24),
              _ProfileCompletenessSection(
                restaurant: restaurant,
                reviews: reviews,
                metricWidth: layout.metricWidth,
              ),
              const SizedBox(height: 24),
            ],
            DashboardSection(
              icon: Icons.auto_awesome_mosaic_outlined,
              tone: StatusBadgeTone.accent,
              title: loc.translate('ownerTodaySnapshot'),
              subtitle: loc.translate('ownerTodaySnapshotSubtitle'),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: layout.metricWidth,
                    child: MetricTile(
                      label: loc.translate('favoritesStat'),
                      value: '${metrics.favoriteCount}',
                      icon: Icons.favorite_outline,
                    ),
                  ),
                  SizedBox(
                    width: layout.metricWidth,
                    child: MetricTile(
                      label: loc.translate('reservationsStat'),
                      value: '${metrics.reservationCount}',
                      icon: Icons.event_available,
                    ),
                  ),
                  SizedBox(
                    width: layout.metricWidth,
                    child: MetricTile(
                      label: loc.translate('reviewsStat'),
                      value: '${metrics.reviewCount}',
                      icon: Icons.reviews_outlined,
                    ),
                  ),
                  SizedBox(
                    width: layout.metricWidth,
                    child: MetricTile(
                      label: loc.translate('averageRating'),
                      value: metrics.averageRating.toStringAsFixed(1),
                      icon: Icons.star_outline,
                      delta: metrics.averageRating >= 4.5
                          ? loc.translate('ownerStrongToday')
                          : loc.translate('ownerWatchTrend'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _AnalyticsSection(
              recentReservations: reservations,
              reviews: reviews,
              chartWidth: layout.chartWidth,
            ),
            const SizedBox(height: 24),
            _ReviewBreakdownSection(reviews: reviews),
            const SizedBox(height: 24),
            _SmartSuggestionsSection(
              restaurant: restaurant,
              reservations: reservations,
              reviews: reviews,
              actionWidth: layout.actionWidth,
            ),
            const SizedBox(height: 24),
            _OwnerMapSection(
              restaurant: restaurant,
              restaurants: restaurants,
              access: access,
            ),
            const SizedBox(height: 24),
            _ReviewInbox(reviews: reviews),
            const SizedBox(height: 24),
            _ReservationsSection(
              reservations: reservations,
              visibleCount: reservationDisplayCount,
              hasMoreReservations: hasMoreReservations,
              isUpdatingReservationStatus: isUpdatingReservationStatus,
              onUpdateReservationStatus: onUpdateReservationStatus,
              onLoadMoreReservations: onLoadMoreReservations,
            ),
          ],
        );
      },
    );
  }

  _OwnerOverviewSnapshot _overviewSnapshot() {
    final restaurant = selectedRestaurant;
    final reservations = _selectedReservations();
    return _OwnerOverviewSnapshot(
      restaurant: restaurant,
      access: _OwnerFeatureAccess.resolve(
        role: userRole,
        canManageSelectedRestaurant: canManageSelectedRestaurant,
        restaurant: restaurant,
        restaurants: restaurants,
        fcmToken: fcmToken,
      ),
      reservations: reservations,
      todayReservations: _todayReservationCount(restaurant),
      activeReservations: _activeReservationCount(restaurant),
    );
  }

  List<ReservationRecord> _selectedReservations() {
    final restaurant = selectedRestaurant;
    if (restaurant == null) return recentReservations;
    return recentReservations
        .where((reservation) => reservation.restaurantId == restaurant.id)
        .toList();
  }

  int _todayReservationCount(Restaurant? restaurant) {
    if (restaurant == null) return 0;
    final now = DateTime.now();
    return recentReservations.where((reservation) {
      return reservation.restaurantId == restaurant.id &&
          reservation.scheduledAt.year == now.year &&
          reservation.scheduledAt.month == now.month &&
          reservation.scheduledAt.day == now.day;
    }).length;
  }

  int _activeReservationCount(Restaurant? restaurant) {
    if (restaurant == null) return 0;
    return recentReservations.where((reservation) {
      return reservation.restaurantId == restaurant.id &&
          _isActiveReservationStatus(reservation.status);
    }).length;
  }
}

class _OverviewDashboardSection extends StatelessWidget {
  const _OverviewDashboardSection({
    required this.restaurant,
    required this.metrics,
    required this.todayReservations,
    required this.activeReservations,
    required this.paymentHistoryAsync,
    required this.supportTicketsAsync,
    required this.metricWidth,
  });

  final Restaurant? restaurant;
  final ProfileMetrics metrics;
  final int todayReservations;
  final int activeReservations;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;
  final AsyncValue<List<SupportTicket>> supportTicketsAsync;
  final double metricWidth;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final restaurantLabel = restaurant?.name ?? loc.translate('ownerNoRestaurantSelected');
    final revenue = paymentHistoryAsync.maybeWhen(
      data: (payments) => payments.fold<double>(
        0,
        (sum, payment) => sum + payment.amount,
      ),
      orElse: () => 0,
    );
    final openTickets = supportTicketsAsync.maybeWhen(
      data: (tickets) => tickets
          .where((ticket) => ticket.status.toLowerCase() != 'resolved')
          .length,
      orElse: () => 0,
    );
    final revenueDelta = revenue >= 500
        ? loc.translate('ownerTrendUp', args: {'value': '12'})
        : revenue > 0
            ? loc.translate('ownerTrendFlat')
            : loc.translate('ownerWatchTrend');
    final revenueTone = revenue >= 500
        ? StatusBadgeTone.success
        : revenue > 0
            ? StatusBadgeTone.neutral
            : StatusBadgeTone.warning;
    final supportDelta = openTickets == 0
        ? loc.translate('ownerExecutiveAllClear')
        : openTickets <= 2
            ? '${openTickets} ${loc.translate('ownerNotifTicketsTitle').toLowerCase()}'
            : loc.translate('ownerExecutiveNeedsAttention');
    final supportTone = openTickets == 0
        ? StatusBadgeTone.success
        : openTickets <= 2
            ? StatusBadgeTone.warning
            : StatusBadgeTone.danger;
    return DashboardSection(
      icon: Icons.dashboard_customize_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerDashboardTitle'),
      subtitle: restaurantLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: metricWidth,
                child: MetricTile(
                  label: loc.translate('ownerExecutiveTodayReservations'),
                  value: '$todayReservations',
                  icon: Icons.today_outlined,
                ),
              ),
              SizedBox(
                width: metricWidth,
                child: MetricTile(
                  label: loc.translate('recentReservationsTitle'),
                  value: '$activeReservations',
                  icon: Icons.event_seat_outlined,
                ),
              ),
              SizedBox(
                width: metricWidth,
                child: MetricTile(
                  label: loc.translate('reviewsStat'),
                  value: '${metrics.reviewCount}',
                  icon: Icons.rate_review_outlined,
                ),
              ),
              SizedBox(
                width: metricWidth,
                child: MetricTile(
                  label: loc.translate('averageRating'),
                  value: metrics.averageRating.toStringAsFixed(1),
                  icon: Icons.star_outline,
                  delta: metrics.averageRating >= 4.5
                      ? loc.translate('ownerStrongToday')
                      : loc.translate('ownerWatchTrend'),
                ),
              ),
              SizedBox(
                width: metricWidth,
                child: MetricTile(
                  label: loc.translate('ownerRevenue'),
                  value: '${revenue.toStringAsFixed(0)} AZN',
                  icon: Icons.payments_outlined,
                  delta: revenueDelta,
                  deltaTone: revenueTone,
                ),
              ),
              SizedBox(
                width: metricWidth,
                child: MetricTile(
                  label: loc.translate('ownerOpenSupport'),
                  value: '$openTickets',
                  icon: Icons.support_agent_outlined,
                  delta: supportDelta,
                  deltaTone: supportTone,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppDesignSystem.borderSoft),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.translate('ownerExecutiveSummary'),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        restaurant == null
                            ? loc.translate('ownerSelectRestaurantHint')
                            : '${restaurant!.city} • ${restaurant!.category}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppDesignSystem.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: restaurant == null
                      ? loc.translate('ownerNeedsSelection')
                      : loc.translate('ownerActive'),
                  tone: restaurant == null
                      ? StatusBadgeTone.warning
                      : StatusBadgeTone.success,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OwnerOverviewSnapshot {
  const _OwnerOverviewSnapshot({
    required this.restaurant,
    required this.access,
    required this.reservations,
    required this.todayReservations,
    required this.activeReservations,
  });

  final Restaurant? restaurant;
  final _OwnerFeatureAccess access;
  final List<ReservationRecord> reservations;
  final int todayReservations;
  final int activeReservations;
}

class _OwnerOverviewLayout {
  const _OwnerOverviewLayout({
    required this.metricWidth,
    required this.chartWidth,
    required this.actionWidth,
    required this.useExecutiveGrid,
  });

  final double metricWidth;
  final double chartWidth;
  final double actionWidth;
  final bool useExecutiveGrid;

  factory _OwnerOverviewLayout.fromWidth(double width) {
    return _OwnerOverviewLayout(
      metricWidth: _metricWidth(width),
      chartWidth: _chartWidth(width),
      actionWidth: _actionWidth(width),
      useExecutiveGrid: width >= 1180,
    );
  }
}

double _metricWidth(double width) {
  if (width >= 1100) return (width - 52) / 4;
  if (width >= 760) return (width - 40) / 3;
  if (width >= 560) return (width - 28) / 2;
  return width - 32;
}

double _chartWidth(double width) {
  if (width >= 1080) return (width - 40) / 3;
  if (width >= 700) return (width - 28) / 2;
  return width - 32;
}

double _actionWidth(double width) {
  if (width >= 980) return (width - 40) / 3;
  if (width >= 640) return (width - 28) / 2;
  return width - 32;
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.restaurants,
    required this.restaurant,
    required this.todayReservations,
    required this.activeReservations,
    required this.onRestaurantChanged,
  });

  final List<Restaurant> restaurants;
  final Restaurant? restaurant;
  final int todayReservations;
  final int activeReservations;
  final ValueChanged<Restaurant?> onRestaurantChanged;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardCard(
      padding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            colors: [Color(0xFF4C5FA7), Color(0xFF13192D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppDesignSystem.borderSoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.translate('ownerDashboardTitle'),
                        style: const TextStyle(
                          color: AppDesignSystem.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        restaurant?.name ?? loc.translate('ownerSelectRestaurant'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        restaurant == null
                            ? loc.translate('ownerHeroHint')
                            : '${restaurant!.city} - ${restaurant!.category} - ${restaurant!.priceRange}',
                        style: const TextStyle(color: AppDesignSystem.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 280,
                  child: DropdownButtonFormField<Restaurant>(
                    initialValue: restaurant,
                    style: const TextStyle(color: Colors.white),
                    dropdownColor: AppDesignSystem.surface,
                    iconEnabledColor: AppDesignSystem.primary,
                    decoration: InputDecoration(
                      labelText: loc.translate('ownerSelectRestaurant'),
                    ),
                    items: restaurants
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(
                              '${item.name} - ${item.city}',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: onRestaurantChanged,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                StatusBadge(
                  label: restaurant == null
                      ? loc.translate('ownerNeedsSelection')
                      : (restaurant!.isActive
                          ? loc.translate('ownerActive')
                          : loc.translate('ownerPaused')),
                  tone: restaurant == null
                      ? StatusBadgeTone.neutral
                      : (restaurant!.isActive
                          ? StatusBadgeTone.success
                          : StatusBadgeTone.warning),
                ),
                StatusBadge(
                  label: loc.translate(
                    'ownerTodayCount',
                    args: {'count': '$todayReservations'},
                  ),
                  tone: StatusBadgeTone.accent,
                ),
                StatusBadge(
                  label: loc.translate(
                    'ownerActiveReservationsCount',
                    args: {'count': '$activeReservations'},
                  ),
                  tone: StatusBadgeTone.warning,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExecutiveDesktopGrid extends StatelessWidget {
  const _ExecutiveDesktopGrid({
    required this.left,
    required this.right,
  });

  final List<Widget> left;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              for (var index = 0; index < left.length; index++) ...[
                left[index],
                if (index != left.length - 1) const SizedBox(height: 24),
              ],
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: [
              for (var index = 0; index < right.length; index++) ...[
                right[index],
                if (index != right.length - 1) const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ExecutiveSummarySection extends StatelessWidget {
  const _ExecutiveSummarySection({
    required this.restaurant,
    required this.reservations,
    required this.reviews,
    required this.paymentHistoryAsync,
    required this.supportTicketsAsync,
    required this.metricWidth,
  });

  final Restaurant? restaurant;
  final List<ReservationRecord> reservations;
  final List<Review> reviews;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;
  final AsyncValue<List<SupportTicket>> supportTicketsAsync;
  final double metricWidth;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final todayReservations = reservations.where((reservation) {
      return reservation.scheduledAt.year == now.year &&
          reservation.scheduledAt.month == now.month &&
          reservation.scheduledAt.day == now.day;
    }).length;
    final averageRating = reviews.isEmpty
        ? 0.0
        : reviews.fold<int>(0, (sum, review) => sum + review.rating) /
            reviews.length;

    return DashboardSection(
      icon: Icons.stacked_line_chart_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerExecutiveSummary'),
      subtitle: loc.translate('ownerExecutiveSummarySubtitle'),
      child: paymentHistoryAsync.when(
        loading: () => const DashboardSkeletonCard(height: 188),
        error: (_, _) => EmptyStateCard(
          icon: Icons.auto_graph_outlined,
          title: loc.translate('ownerExecutiveUnavailable'),
          subtitle: loc.translate('ownerExecutiveUnavailableHint'),
          tone: StatusBadgeTone.warning,
        ),
        data: (payments) {
          final orders = _restaurantOrders(payments, restaurant);
          final weeklyRevenue = _weeklyRevenue(orders);
          final activeOrders =
              orders.where((order) => _isActiveOrderStatus(order.status)).length;

          return supportTicketsAsync.when(
            loading: () => const DashboardSkeletonCard(height: 188),
            error: (_, _) => EmptyStateCard(
              icon: Icons.support_agent_outlined,
              title: loc.translate('ownerExecutiveUnavailable'),
              subtitle: loc.translate('ownerExecutiveUnavailableHint'),
              tone: StatusBadgeTone.warning,
            ),
            data: (tickets) {
              final relatedTickets = _restaurantSupportTickets(tickets, orders);
              final openTickets =
                  relatedTickets.where((ticket) => _isOpenTicket(ticket.status)).length;
              final cards = [
                _ExecutiveMetricData(
                  label: loc.translate('ownerExecutiveTodayReservations'),
                  value: '$todayReservations',
                  caption: todayReservations > 0
                      ? loc.translate('ownerExecutiveLiveFlow')
                      : loc.translate('ownerExecutiveAwaitingTraffic'),
                  icon: Icons.event_available,
                  badge: _reservationDeltaLabel(context, reservations, now),
                ),
                _ExecutiveMetricData(
                  label: loc.translate('ownerExecutiveActiveOrders'),
                  value: '$activeOrders',
                  caption: activeOrders > 0
                      ? loc.translate('ownerExecutiveKitchenBusy')
                      : loc.translate('ownerExecutiveKitchenCalm'),
                  icon: Icons.delivery_dining_outlined,
                ),
                _ExecutiveMetricData(
                  label: loc.translate('ownerExecutiveRevenueWeek'),
                  value: '${weeklyRevenue.toStringAsFixed(0)} AZN',
                  caption: loc.translate('ownerExecutiveRevenueCaption'),
                  icon: Icons.payments_outlined,
                  badge: _formatTrendDelta(
                    context,
                    weeklyRevenue,
                    _previousWeekRevenue(orders, now),
                  ),
                ),
                _ExecutiveMetricData(
                  label: loc.translate('averageRating'),
                  value: reviews.isEmpty ? '--' : averageRating.toStringAsFixed(1),
                  caption: reviews.isEmpty
                      ? loc.translate('ownerNoReviewsHint')
                      : loc.translate(
                          'ownerExecutiveReviewCount',
                          args: {'count': '${reviews.length}'},
                        ),
                  icon: Icons.star_outline,
                ),
                _ExecutiveMetricData(
                  label: loc.translate('ownerExecutiveOpenTickets'),
                  value: '$openTickets',
                  caption: openTickets > 0
                      ? loc.translate('ownerExecutiveNeedsAttention')
                      : loc.translate('ownerExecutiveAllClear'),
                  icon: Icons.support_agent_outlined,
                ),
              ];
              return DashboardCard(
                backgroundColor: const Color(0xFF11182C),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final card in cards)
                      SizedBox(
                        width: metricWidth,
                        child: _ExecutiveMetricCard(data: card),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ExecutiveMetricData {
  const _ExecutiveMetricData({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    this.badge,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final String? badge;
}

class _ExecutiveMetricCard extends StatelessWidget {
  const _ExecutiveMetricCard({required this.data});

  final _ExecutiveMetricData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (data.badge != null) ...[
            Align(
              alignment: Alignment.topLeft,
              child: StatusBadge(
                label: data.badge!,
                tone: _trendTone(data.badge!),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(data.icon, color: AppDesignSystem.primary),
          ),
          const SizedBox(height: 16),
          Text(
            data.label,
            style: const TextStyle(
              color: AppDesignSystem.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.caption,
            style: const TextStyle(color: AppDesignSystem.textMuted),
          ),
        ],
      ),
    );
  }
}

class _RevenueAnalyticsSection extends StatelessWidget {
  const _RevenueAnalyticsSection({
    required this.restaurant,
    required this.paymentHistoryAsync,
    required this.metricWidth,
  });

  final Restaurant? restaurant;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;
  final double metricWidth;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.payments_outlined,
      tone: StatusBadgeTone.success,
      title: loc.translate('ownerRevenueAnalytics'),
      subtitle: loc.translate('ownerRevenueAnalyticsSubtitle'),
      child: paymentHistoryAsync.when(
        loading: () => const DashboardSkeletonCard(height: 172),
        error: (_, _) => EmptyStateCard(
          icon: Icons.bar_chart_outlined,
          title: loc.translate('ownerOrdersUnavailable'),
          subtitle: loc.translate('ownerOrdersUnavailableHint'),
          tone: StatusBadgeTone.warning,
        ),
        data: (payments) {
          final orders = _restaurantOrders(payments, restaurant);
          final analytics = _revenueAnalytics(orders);
          return DashboardCard(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerTodayRevenue'),
                    value: '${analytics.todayRevenue.toStringAsFixed(0)} AZN',
                    icon: Icons.today_outlined,
                    delta:
                        '${loc.translate('ownerTodayOrdersCount', args: {'count': '${analytics.todayOrders}'})} • ${_formatTrendDelta(context, analytics.todayRevenue, analytics.previousDayRevenue)}',
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerExecutiveRevenueWeek'),
                    value: '${analytics.weeklyRevenue.toStringAsFixed(0)} AZN',
                    icon: Icons.calendar_view_week_outlined,
                    delta:
                        '${loc.translate('ownerWeeklyOrdersCount', args: {'count': '${analytics.weeklyOrders}'})} • ${_formatTrendDelta(context, analytics.weeklyRevenue, analytics.previousWeekRevenue)}',
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerAverageOrderValue'),
                    value: analytics.averageOrderValue == 0
                        ? '--'
                        : '${analytics.averageOrderValue.toStringAsFixed(0)} AZN',
                    icon: Icons.receipt_long_outlined,
                    delta: loc.translate('ownerAverageOrderHint'),
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerCompletionRate'),
                    value: '${analytics.completionRate.toStringAsFixed(0)}%',
                    icon: Icons.task_alt_outlined,
                    delta:
                        '${loc.translate('ownerCancelRate', args: {'count': analytics.cancelRate.toStringAsFixed(0)})} • ${_completionTrendLabel(context, analytics)}',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RevenueAnalyticsData {
  const _RevenueAnalyticsData({
    required this.todayRevenue,
    required this.previousDayRevenue,
    required this.weeklyRevenue,
    required this.previousWeekRevenue,
    required this.averageOrderValue,
    required this.completionRate,
    required this.cancelRate,
    required this.todayOrders,
    required this.weeklyOrders,
  });

  final double todayRevenue;
  final double previousDayRevenue;
  final double weeklyRevenue;
  final double previousWeekRevenue;
  final double averageOrderValue;
  final double completionRate;
  final double cancelRate;
  final int todayOrders;
  final int weeklyOrders;
}

class _ProfileCompletenessSection extends StatelessWidget {
  const _ProfileCompletenessSection({
    required this.restaurant,
    required this.reviews,
    required this.metricWidth,
  });

  final Restaurant? restaurant;
  final List<Review> reviews;
  final double metricWidth;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (restaurant == null) {
      return DashboardSection(
        icon: Icons.assignment_turned_in_outlined,
        tone: StatusBadgeTone.accent,
        title: loc.translate('ownerProfileCompleteness'),
        subtitle: loc.translate('ownerProfileCompletenessSubtitle'),
        child: EmptyStateCard(
          icon: Icons.assignment_turned_in_outlined,
          title: loc.translate('ownerNoRestaurantSelected'),
          subtitle: loc.translate('ownerSelectRestaurantHint'),
          tone: StatusBadgeTone.neutral,
        ),
      );
    }

    final score = _profileCompleteness(restaurant!, reviews);
    final gaps = _profileCompletenessGaps(context, restaurant!, reviews);
    return DashboardSection(
      icon: Icons.assignment_turned_in_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerProfileCompleteness'),
      subtitle: loc.translate('ownerProfileCompletenessSubtitle'),
      child: DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerProfileCompleteness'),
                    value: '$score%',
                    icon: Icons.assignment_turned_in_outlined,
                    delta: score >= 80
                        ? loc.translate('ownerProfileStrong')
                        : loc.translate('ownerProfileNeedsWork'),
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerCurrentImages'),
                    value: '${restaurant!.images.length}',
                    icon: Icons.photo_library_outlined,
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerCurrentMenu'),
                    value: '${restaurant!.menu.length}',
                    icon: Icons.restaurant_menu_outlined,
                  ),
                ),
                SizedBox(
                  width: metricWidth,
                  child: MetricTile(
                    label: loc.translate('ownerReviewInbox'),
                    value: '${reviews.length}',
                    icon: Icons.reviews_outlined,
                    delta: loc.translate(
                      'ownerPendingRepliesSummary',
                      args: {'count': '${_pendingReplies(reviews)}'},
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            for (final gap in gaps)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: AppDesignSystem.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        gap,
                        style: const TextStyle(color: AppDesignSystem.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MonetizationSection extends StatelessWidget {
  const _MonetizationSection({
    required this.restaurant,
    required this.paymentHistoryAsync,
    required this.access,
  });

  final Restaurant? restaurant;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;
  final _OwnerFeatureAccess access;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.workspace_premium_outlined,
      tone: StatusBadgeTone.success,
      title: loc.translate('ownerMonetizationTitle'),
      subtitle: loc.translate('ownerMonetizationSubtitle'),
      child: restaurant == null
          ? EmptyStateCard(
              icon: Icons.workspace_premium_outlined,
              title: loc.translate('ownerNoRestaurantSelected'),
              subtitle: loc.translate('ownerSelectRestaurantHint'),
              tone: StatusBadgeTone.neutral,
            )
          : !access.canUseMonetization
              ? EmptyStateCard(
                  icon: Icons.lock_outline,
                  title: loc.translate('ownerFeatureLockedTitle'),
                  subtitle: access.monetizationReason(context),
                  tone: StatusBadgeTone.warning,
                )
          : paymentHistoryAsync.when(
              loading: () => const DashboardSkeletonCard(height: 160),
              error: (_, _) => EmptyStateCard(
                icon: Icons.payments_outlined,
                title: loc.translate('ownerOrdersUnavailable'),
                subtitle: loc.translate('ownerOrdersUnavailableHint'),
                tone: StatusBadgeTone.warning,
              ),
              data: (payments) {
                final promotionCount = payments.where((payment) {
                  return payment.reference == restaurant!.id &&
                      (payment.type == 'promotion_pack' ||
                          payment.type == 'promotion_payment');
                }).length;
                return DashboardCard(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 220,
                        child: MetricTile(
                          label: loc.translate('ownerMonetizationFeatured'),
                          value: restaurant!.isSponsored
                              ? loc.translate('ownerMonetizationLive')
                              : loc.translate('ownerMonetizationInactive'),
                          icon: Icons.auto_awesome_outlined,
                          delta: restaurant!.isSponsored
                              ? restaurant!.sponsorshipTier
                              : loc.translate('ownerMonetizationUpgrade'),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: MetricTile(
                          label: loc.translate('ownerMonetizationCampaigns'),
                          value: '${restaurant!.campaigns.length}',
                          icon: Icons.campaign_outlined,
                          delta: loc.translate(
                            'ownerMonetizationBoostCount',
                            args: {'count': '$promotionCount'},
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 220,
                        child: ActionTile(
                          icon: Icons.trending_up_outlined,
                          title: loc.translate('ownerMonetizationPlan'),
                          subtitle: restaurant!.isSponsored
                              ? loc.translate('ownerMonetizationPlanLive')
                              : loc.translate('ownerMonetizationPlanHint'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _OperationsGrid extends StatelessWidget {
  const _OperationsGrid({
    required this.restaurant,
    required this.paymentHistoryAsync,
    required this.supportTicketsAsync,
  });

  final Restaurant? restaurant;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;
  final AsyncValue<List<SupportTicket>> supportTicketsAsync;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.hub_outlined,
      tone: StatusBadgeTone.warning,
      title: loc.translate('ownerOperationsSnapshot'),
      subtitle: loc.translate('ownerOperationsSnapshotSubtitle'),
      child: paymentHistoryAsync.when(
        loading: () => const DashboardCard(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
        error: (_, _) => EmptyStateCard(
          icon: Icons.receipt_long_outlined,
          title: loc.translate('ownerOrdersUnavailable'),
          subtitle: loc.translate('ownerOrdersUnavailableHint'),
          tone: StatusBadgeTone.warning,
        ),
        data: (payments) {
          final orders = _restaurantOrders(payments, restaurant);
          final revenue = orders.fold<double>(0, (total, item) => total + item.amount);
          final activeOrders =
              orders.where((order) => _isActiveOrderStatus(order.status)).length;

          return supportTicketsAsync.when(
            loading: () => const DashboardCard(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (_, _) => EmptyStateCard(
              icon: Icons.support_agent_outlined,
              title: loc.translate('ownerSupportUnavailable'),
              subtitle: loc.translate('ownerSupportUnavailableHint'),
              tone: StatusBadgeTone.warning,
            ),
            data: (tickets) {
              final relatedTickets = _restaurantSupportTickets(tickets, orders);
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 220,
                    child: MetricTile(
                      label: loc.translate('ownerOrders'),
                      value: '${orders.length}',
                      icon: Icons.receipt_long_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: MetricTile(
                      label: loc.translate('ownerActiveOrders'),
                      value: '$activeOrders',
                      icon: Icons.delivery_dining_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: MetricTile(
                      label: loc.translate('ownerRevenue'),
                      value: '${revenue.toStringAsFixed(0)} AZN',
                      icon: Icons.payments_outlined,
                    ),
                  ),
                  SizedBox(
                    width: 220,
                    child: MetricTile(
                      label: loc.translate('ownerOpenSupport'),
                      value:
                    '${relatedTickets.where((entry) => _isOpenTicket(entry.status)).length}',
                      icon: Icons.support_agent_outlined,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _AnalyticsSection extends StatelessWidget {
  const _AnalyticsSection({
    required this.recentReservations,
    required this.reviews,
    required this.chartWidth,
  });

  final List<ReservationRecord> recentReservations;
  final List<Review> reviews;
  final double chartWidth;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final popularHours = _popularHours(recentReservations);
    final reviewSummary = _reviewRatingSummary(reviews);
    final statusSummary = _reservationStatusSummary(recentReservations);
    return DashboardSection(
      icon: Icons.analytics_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerAnalytics'),
      subtitle: loc.translate('ownerAnalyticsSubtitle'),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          SizedBox(
            width: chartWidth,
            child: _ChartCard(
              title: loc.translate('ownerReservationsStatusChart'),
              child: statusSummary.isEmpty
                  ? Center(child: Text(loc.translate('ownerNoData')))
                  : PieChart(
                      PieChartData(
                        sections: _reservationStatusSections(statusSummary),
                        sectionsSpace: 2,
                        centerSpaceRadius: 42,
                      ),
                    ),
            ),
          ),
          SizedBox(
            width: chartWidth,
            child: _ChartCard(
              title: loc.translate('ownerPopularHours'),
              footer: _ChartInsight(
                icon: Icons.insights_outlined,
                text: _peakHourInsight(context, recentReservations),
              ),
              child: popularHours.isEmpty
                  ? Center(child: Text(loc.translate('ownerNoData')))
                  : BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final entries = popularHours.entries.toList()
                                  ..sort((a, b) => a.key.compareTo(b.key));
                                final index = value.toInt();
                                if (index < 0 || index >= entries.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    '${entries[index].key}:00',
                                    style: const TextStyle(
                                      color: AppDesignSystem.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: _popularHourBarGroups(popularHours),
                      ),
                    ),
            ),
          ),
          SizedBox(
            width: chartWidth,
            child: _ChartCard(
              title: loc.translate('ownerReviewDistribution'),
              footer: reviews.isEmpty
                  ? null
                  : _ChartInsight(
                      icon: Icons.mark_chat_unread_outlined,
                      text: loc.translate(
                        'ownerPendingRepliesSummary',
                        args: {'count': '${_pendingReplies(reviews)}'},
                      ),
                    ),
              child: reviewSummary.isEmpty
                  ? Center(child: Text(loc.translate('ownerNoData')))
                  : BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final entries = reviewSummary.entries.toList()
                                  ..sort((a, b) => a.key.compareTo(b.key));
                                final index = value.toInt();
                                if (index < 0 || index >= entries.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    '${entries[index].key}★',
                                    style: const TextStyle(
                                      color: AppDesignSystem.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: _reviewRatingBarGroups(reviewSummary),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartInsight extends StatelessWidget {
  const _ChartInsight({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppDesignSystem.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppDesignSystem.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: AppDesignSystem.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewBreakdownSection extends StatelessWidget {
  const _ReviewBreakdownSection({required this.reviews});

  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final summary = _normalizedReviewSummary(reviews);
    final dominant = _dominantRating(summary);
    final unresolved = _pendingReplies(reviews);
    final issue = _topComplaint(reviews);

    return DashboardSection(
      icon: Icons.rate_review_outlined,
      tone: StatusBadgeTone.warning,
      title: loc.translate('ownerReviewBreakdown'),
      subtitle: loc.translate('ownerReviewBreakdownSubtitle'),
      child: reviews.isEmpty
          ? EmptyStateCard(
              icon: Icons.analytics_outlined,
              title: loc.translate('ownerNoReviews'),
              subtitle: loc.translate('ownerReviewsEmpty'),
              tone: StatusBadgeTone.neutral,
            )
          : DashboardCard(
              child: Column(
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _InsightBadge(
                        label: loc.translate('ownerPendingRepliesLabel'),
                        value: '$unresolved',
                        tone: unresolved > 0
                            ? StatusBadgeTone.warning
                            : StatusBadgeTone.success,
                      ),
                      _InsightBadge(
                        label: loc.translate('ownerTopRatingBand'),
                        value: '${dominant ?? '--'}★',
                        tone: StatusBadgeTone.accent,
                      ),
                      _InsightBadge(
                        label: loc.translate('ownerCommonIssueLabel'),
                        value: issue ?? loc.translate('ownerNoData'),
                        tone: StatusBadgeTone.neutral,
                      ),
                      _InsightBadge(
                        label: loc.translate('ownerReviewSentimentLabel'),
                        value: _reviewSentimentLabel(context, reviews),
                        tone: _reviewSentimentTone(reviews),
                      ),
                      _InsightBadge(
                        label: loc.translate('ownerReplyPressureLabel'),
                        value: _replyPressureLabel(context, reviews),
                        tone: _replyPressureTone(reviews),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  for (final entry in summary.entries.toList().reversed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ReviewBreakdownRow(
                        rating: entry.key,
                        count: entry.value,
                        total: reviews.length,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _CampaignPerformanceSection extends StatelessWidget {
  const _CampaignPerformanceSection({
    required this.restaurant,
    required this.reservations,
    required this.paymentHistoryAsync,
  });

  final Restaurant? restaurant;
  final List<ReservationRecord> reservations;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final campaigns = restaurant?.campaigns ?? const [];
    return DashboardSection(
      icon: Icons.campaign_outlined,
      tone: StatusBadgeTone.success,
      title: loc.translate('ownerCampaignPerformance'),
      subtitle: loc.translate('ownerCampaignPerformanceSubtitle'),
      child: campaigns.isEmpty
          ? EmptyStateCard(
              icon: Icons.campaign_outlined,
              title: loc.translate('ownerCampaignNone'),
              subtitle: loc.translate('ownerCampaignEmptyHint'),
              tone: StatusBadgeTone.neutral,
            )
          : paymentHistoryAsync.when(
              loading: () => const DashboardSkeletonCard(height: 180),
              error: (_, _) => EmptyStateCard(
                icon: Icons.campaign_outlined,
                title: loc.translate('ownerCampaignPerformance'),
                subtitle: loc.translate('ownerCampaignPerformanceHint'),
                tone: StatusBadgeTone.warning,
              ),
              data: (payments) {
                final orders = _restaurantOrders(payments, restaurant);
                final pipelineReservations = reservations
                    .where((reservation) => _isActiveReservationStatus(reservation.status))
                    .length;
                final activeOrders =
                    orders.where((order) => _isActiveOrderStatus(order.status)).length;
                return Column(
                  children: campaigns.map((campaign) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DashboardCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    campaign.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                StatusBadge(
                                  label: campaign.isHappyHour
                                      ? loc.translate('ownerHappyHourToggle')
                                      : loc.translate('ownerCampaignLive'),
                                  tone: campaign.isHappyHour
                                      ? StatusBadgeTone.accent
                                      : StatusBadgeTone.success,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              campaign.description,
                              style: const TextStyle(
                                color: AppDesignSystem.textMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                StatusBadge(
                                  label: campaign.discountPercent == null
                                      ? loc.translate('ownerCampaignNoDiscount')
                                      : loc.translate(
                                          'ownerCampaignDiscountShort',
                                          args: {
                                            'value': campaign.discountPercent!
                                                .toStringAsFixed(0),
                                          },
                                        ),
                                  tone: StatusBadgeTone.warning,
                                ),
                                StatusBadge(
                                  label: loc.translate(
                                    'ownerCampaignProxyReservations',
                                    args: {'count': '$pipelineReservations'},
                                  ),
                                  tone: StatusBadgeTone.neutral,
                                ),
                                StatusBadge(
                                  label: loc.translate(
                                    'ownerCampaignProxyOrders',
                                    args: {'count': '$activeOrders'},
                                  ),
                                  tone: StatusBadgeTone.accent,
                                ),
                                StatusBadge(
                                  label: pipelineReservations + activeOrders >= 6
                                      ? loc.translate('ownerCampaignDemandStrong')
                                      : loc.translate('ownerCampaignDemandWatch'),
                                  tone: pipelineReservations + activeOrders >= 6
                                      ? StatusBadgeTone.success
                                      : StatusBadgeTone.warning,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
    );
  }
}

class _SmartSuggestionsSection extends StatelessWidget {
  const _SmartSuggestionsSection({
    required this.restaurant,
    required this.reservations,
    required this.reviews,
    required this.actionWidth,
  });

  final Restaurant? restaurant;
  final List<ReservationRecord> reservations;
  final List<Review> reviews;
  final double actionWidth;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final suggestions = _buildSuggestions(context, restaurant, reservations, reviews);
    return DashboardSection(
      icon: Icons.auto_awesome_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerSmartSuggestions'),
      subtitle: loc.translate('ownerSmartSuggestionsSubtitle'),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final suggestion in suggestions)
            SizedBox(
              width: actionWidth,
              child: ActionTile(
                icon: suggestion.icon,
                title: suggestion.title,
                subtitle: suggestion.subtitle,
              ),
            ),
        ],
      ),
    );
  }
}

class _SuggestionData {
  const _SuggestionData({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

class _OwnerMapSection extends StatelessWidget {
  const _OwnerMapSection({
    required this.restaurant,
    required this.restaurants,
    required this.access,
  });

  final Restaurant? restaurant;
  final List<Restaurant> restaurants;
  final _OwnerFeatureAccess access;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.map_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerMapTitle'),
      subtitle: loc.translate('ownerMapSubtitle'),
      child: restaurant == null
          ? EmptyStateCard(
              icon: Icons.map_outlined,
              title: loc.translate('ownerNoRestaurantSelected'),
              subtitle: loc.translate('ownerSelectRestaurantHint'),
              tone: StatusBadgeTone.neutral,
            )
          : DashboardCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppDesignSystem.primary.withValues(alpha: 0.24),
                          AppDesignSystem.primary.withValues(alpha: 0.06),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.location_on_outlined,
                      color: AppDesignSystem.primary,
                      size: 34,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          restaurant!.address,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          restaurant!.latitude != null && restaurant!.longitude != null
                              ? loc.translate('ownerMapCoordsReady')
                              : loc.translate('ownerMapCoordsMissing'),
                          style: const TextStyle(color: AppDesignSystem.textMuted),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            FilledButton.icon(
                              onPressed: !access.canOpenMap
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => CityMapPage(
                                            city: City(
                                              name: restaurant!.city,
                                              districts: const [],
                                            ),
                                            restaurants: restaurants
                                                .where((entry) =>
                                                    entry.city == restaurant!.city)
                                                .toList(),
                                          ),
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.map_outlined),
                              label: Text(loc.translate('ownerMapOpen')),
                            ),
                            OutlinedButton.icon(
                              onPressed: !access.canOpenNearbyMap
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => CityMapPage(
                                            city: City(
                                              name: restaurant!.city,
                                              districts: const [],
                                            ),
                                            restaurants: restaurants
                                                .where((entry) =>
                                                    entry.city == restaurant!.city &&
                                                    entry.latitude != null &&
                                                    entry.longitude != null)
                                                .toList(),
                                          ),
                                        ),
                                      );
                                    },
                              icon: const Icon(Icons.near_me_outlined),
                              label: Text(loc.translate('ownerMapNearbyLabel')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge(
                              label: access.canOpenMap
                                  ? loc.translate('ownerFeatureMapReady')
                                  : loc.translate('ownerFeatureMapMissing'),
                              tone: access.canOpenMap
                                  ? StatusBadgeTone.success
                                  : StatusBadgeTone.warning,
                            ),
                            StatusBadge(
                              label: access.canOpenNearbyMap
                                  ? loc.translate('ownerFeatureNearbyReady')
                                  : loc.translate('ownerFeatureNearbyMissing'),
                              tone: access.canOpenNearbyMap
                                  ? StatusBadgeTone.accent
                                  : StatusBadgeTone.neutral,
                            ),
                            StatusBadge(
                              label: access.canUseMonetization
                                  ? loc.translate('ownerFeatureMonetizationReady')
                                  : loc.translate('ownerFeatureMonetizationLocked'),
                              tone: access.canUseMonetization
                                  ? StatusBadgeTone.success
                                  : StatusBadgeTone.warning,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _NotificationCenterSection extends StatelessWidget {
  const _NotificationCenterSection({
    required this.restaurant,
    required this.reservations,
    required this.reviews,
    required this.supportTicketsAsync,
    required this.fcmToken,
  });

  final Restaurant? restaurant;
  final List<ReservationRecord> reservations;
  final List<Review> reviews;
  final AsyncValue<List<SupportTicket>> supportTicketsAsync;
  final String? fcmToken;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.notifications_active_outlined,
      tone: StatusBadgeTone.warning,
      title: loc.translate('ownerNotificationCenter'),
      subtitle: loc.translate('ownerNotificationCenterSubtitle'),
      child: supportTicketsAsync.when(
        loading: () => const DashboardSkeletonCard(height: 170),
        error: (_, _) => EmptyStateCard(
          icon: Icons.notifications_active_outlined,
          title: loc.translate('ownerNotificationCenter'),
          subtitle: loc.translate('ownerSupportUnavailableHint'),
          tone: StatusBadgeTone.warning,
        ),
        data: (tickets) {
          final relatedTickets = tickets
              .where((ticket) =>
                  restaurant == null || ticket.restaurantId == restaurant!.id)
              .toList();
          final notifications = _notificationItems(
            context,
            restaurant: restaurant,
            reservations: reservations,
            reviews: reviews,
            tickets: relatedTickets,
            fcmToken: fcmToken,
          );
          final activity = _latestActivityTimeline(
            context,
            reservations: reservations,
            reviews: reviews,
            tickets: relatedTickets,
          );
          return notifications.isEmpty
              ? EmptyStateCard(
                  icon: Icons.notifications_none_outlined,
                  title: loc.translate('ownerNotificationsEmpty'),
                  subtitle: loc.translate('ownerNotificationsEmptyHint'),
                  tone: StatusBadgeTone.neutral,
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: StatusBadge(
                          label: loc.translate(
                            'ownerUnreadCount',
                            args: {'count': '${notifications.length}'},
                          ),
                          tone: StatusBadgeTone.warning,
                        ),
                      ),
                    ),
                    ...notifications.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DashboardCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppDesignSystem.primary.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                item.icon,
                                color: AppDesignSystem.primary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.subtitle,
                                    style: const TextStyle(
                                      color: AppDesignSystem.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            StatusBadge(label: item.badge, tone: item.tone),
                          ],
                        ),
                      ),
                    );
                  }),
                    if (activity.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      DashboardCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.translate('ownerActivityTimelineTitle'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              loc.translate('ownerActivityTimelineSubtitle'),
                              style: const TextStyle(
                                color: AppDesignSystem.textMuted,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ...activity.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: AppDesignSystem.primary.withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        entry.icon,
                                        color: AppDesignSystem.primary,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            entry.title,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            entry.subtitle,
                                            style: const TextStyle(
                                              color: AppDesignSystem.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    StatusBadge(
                                      label: _relativeTimeLabel(context, entry.time),
                                      tone: StatusBadgeTone.neutral,
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
        },
      ),
    );
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.tone,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final StatusBadgeTone tone;
}

class _ActivityTimelineItem {
  const _ActivityTimelineItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.time,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final DateTime time;
}

class _ReportsCenterSection extends StatefulWidget {
  const _ReportsCenterSection({
    required this.restaurant,
    required this.reservations,
    required this.reviews,
    required this.paymentHistoryAsync,
    required this.access,
  });

  final Restaurant? restaurant;
  final List<ReservationRecord> reservations;
  final List<Review> reviews;
  final AsyncValue<List<PaymentRecord>> paymentHistoryAsync;
  final _OwnerFeatureAccess access;

  @override
  State<_ReportsCenterSection> createState() => _ReportsCenterSectionState();
}

class _ReportsCenterSectionState extends State<_ReportsCenterSection> {
  Future<void> _copyReport(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.summarize_outlined,
      tone: StatusBadgeTone.success,
      title: loc.translate('ownerReportsCenter'),
      subtitle: loc.translate('ownerReportsCenterSubtitle'),
      child: !widget.access.canUseReports
          ? EmptyStateCard(
              icon: Icons.lock_outline,
              title: loc.translate('ownerFeatureLockedTitle'),
              subtitle: widget.access.reportsReason(context),
              tone: StatusBadgeTone.warning,
            )
          : widget.paymentHistoryAsync.when(
        loading: () => const DashboardSkeletonCard(height: 180),
        error: (_, _) => EmptyStateCard(
          icon: Icons.summarize_outlined,
          title: loc.translate('ownerReportsCenter'),
          subtitle: loc.translate('ownerOrdersUnavailableHint'),
          tone: StatusBadgeTone.warning,
        ),
        data: (payments) {
          final orders = _restaurantOrders(payments, widget.restaurant);
          final weekly = _buildWeeklyReport(
            context,
            widget.restaurant,
            widget.reservations,
            widget.reviews,
            orders,
          );
          final monthly = _buildMonthlyReport(
            context,
            widget.restaurant,
            widget.reservations,
            widget.reviews,
            orders,
          );
          return DashboardCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _copyReport(
                        weekly,
                        loc.translate('ownerWeeklyReportCopied'),
                      ),
                      icon: const Icon(Icons.copy_outlined),
                      label: Text(loc.translate('ownerCopyWeeklyReport')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyReport(
                        monthly,
                        loc.translate('ownerMonthlyReportCopied'),
                      ),
                      icon: const Icon(Icons.description_outlined),
                      label: Text(loc.translate('ownerCopyMonthlyReport')),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  loc.translate('ownerReportPreview'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  weekly,
                  style: const TextStyle(color: AppDesignSystem.textMuted),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FeatureAccessSection extends StatelessWidget {
  const _FeatureAccessSection({required this.access});

  final _OwnerFeatureAccess access;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.admin_panel_settings_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerFeatureCenterTitle'),
      subtitle: loc.translate('ownerFeatureCenterSubtitle'),
      child: DashboardCard(
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 220,
              child: MetricTile(
                label: loc.translate('ownerMonetizationTitle'),
                value: access.canUseMonetization
                    ? loc.translate('ownerFeatureEnabled')
                    : loc.translate('ownerFeatureLockedShort'),
                icon: Icons.workspace_premium_outlined,
                delta: access.canUseMonetization
                    ? loc.translate('ownerFeatureMonetizationReady')
                    : loc.translate('ownerFeatureMonetizationHint'),
              ),
            ),
            SizedBox(
              width: 220,
              child: MetricTile(
                label: loc.translate('ownerReportsCenter'),
                value: access.canUseReports
                    ? loc.translate('ownerFeatureEnabled')
                    : loc.translate('ownerFeatureLockedShort'),
                icon: Icons.summarize_outlined,
                delta: access.canUseReports
                    ? loc.translate('ownerFeatureReportsReady')
                    : loc.translate('ownerFeatureReportsHint'),
              ),
            ),
            SizedBox(
              width: 220,
              child: MetricTile(
                label: loc.translate('ownerMapTitle'),
                value: access.canOpenMap
                    ? loc.translate('ownerFeatureEnabled')
                    : loc.translate('ownerFeatureNeedsData'),
                icon: Icons.map_outlined,
                delta: access.canOpenNearbyMap
                    ? loc.translate('ownerFeatureNearbyReady')
                    : loc.translate('ownerFeatureMapMissing'),
              ),
            ),
            SizedBox(
              width: 220,
              child: MetricTile(
                label: loc.translate('ownerNotificationCenter'),
                value: access.hasPushToken
                    ? loc.translate('ownerFeatureEnabled')
                    : loc.translate('ownerFeatureNeedsAttention'),
                icon: Icons.notifications_active_outlined,
                delta: access.hasPushToken
                    ? loc.translate('ownerFeatureNotificationsReady')
                    : loc.translate('ownerFeatureNotificationsHint'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerFeatureAccess {
  const _OwnerFeatureAccess({
    required this.canUseMonetization,
    required this.canUseReports,
    required this.canOpenMap,
    required this.canOpenNearbyMap,
    required this.hasPushToken,
  });

  final bool canUseMonetization;
  final bool canUseReports;
  final bool canOpenMap;
  final bool canOpenNearbyMap;
  final bool hasPushToken;

  factory _OwnerFeatureAccess.resolve({
    required AppUserRole role,
    required bool canManageSelectedRestaurant,
    required Restaurant? restaurant,
    required List<Restaurant> restaurants,
    required String? fcmToken,
  }) {
    final hasCoords = restaurant?.latitude != null && restaurant?.longitude != null;
    final cityGeoCount = restaurant == null
        ? 0
        : restaurants
            .where((entry) =>
                entry.city == restaurant.city &&
                entry.latitude != null &&
                entry.longitude != null)
            .length;
    return _OwnerFeatureAccess(
      canUseMonetization: canManageSelectedRestaurant,
      canUseReports: role == AppUserRole.admin || role == AppUserRole.owner,
      canOpenMap: hasCoords,
      canOpenNearbyMap: hasCoords && cityGeoCount > 1,
      hasPushToken: (fcmToken ?? '').trim().isNotEmpty,
    );
  }

  String monetizationReason(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return loc.translate('ownerFeatureMonetizationHint');
  }

  String reportsReason(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return loc.translate('ownerFeatureReportsHint');
  }
}

class _InsightBadge extends StatelessWidget {
  const _InsightBadge({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final StatusBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 180),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppDesignSystem.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          StatusBadge(label: value, tone: tone),
        ],
      ),
    );
  }
}

class _ReviewBreakdownRow extends StatelessWidget {
  const _ReviewBreakdownRow({
    required this.rating,
    required this.count,
    required this.total,
  });

  final int rating;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: Text(
            '$rating★',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation<Color>(
                rating >= 4 ? Colors.amber : AppDesignSystem.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 52,
          child: Text(
            '$count',
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: AppDesignSystem.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReviewInbox extends StatelessWidget {
  const _ReviewInbox({required this.reviews});

  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardSection(
      icon: Icons.mark_chat_unread_outlined,
      tone: StatusBadgeTone.warning,
      title: loc.translate('ownerReviewInbox'),
      subtitle: loc.translate('ownerReviewInboxSubtitle'),
      child: reviews.isEmpty
          ? EmptyStateCard(
              icon: Icons.mark_chat_unread_outlined,
              title: loc.translate('ownerNoReviews'),
              subtitle: loc.translate('ownerReviewsEmpty'),
              tone: StatusBadgeTone.neutral,
            )
          : Column(
              children: reviews.take(4).map((review) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DashboardCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor:
                            AppDesignSystem.primary.withValues(alpha: 0.14),
                        child: const Icon(
                          Icons.person_outline,
                          color: AppDesignSystem.primary,
                        ),
                      ),
                      title: Text(
                        review.reviewer,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        review.comment,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppDesignSystem.textMuted),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${review.rating}/5',
                            style: const TextStyle(
                              color: AppDesignSystem.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          StatusBadge(
                            label: review.ownerReply.trim().isEmpty
                                ? loc.translate('ownerReplyNeeded')
                                : loc.translate('ownerReplyDone'),
                            tone: review.ownerReply.trim().isEmpty
                                ? StatusBadgeTone.warning
                                : StatusBadgeTone.success,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _ReservationsSection extends StatefulWidget {
  const _ReservationsSection({
    required this.reservations,
    required this.visibleCount,
    required this.hasMoreReservations,
    required this.isUpdatingReservationStatus,
    required this.onUpdateReservationStatus,
    required this.onLoadMoreReservations,
  });

  final List<ReservationRecord> reservations;
  final int visibleCount;
  final bool hasMoreReservations;
  final bool isUpdatingReservationStatus;
  final Future<void> Function(ReservationRecord, String) onUpdateReservationStatus;
  final VoidCallback onLoadMoreReservations;

  @override
  State<_ReservationsSection> createState() => _ReservationsSectionState();
}

class _ReservationsSectionState extends State<_ReservationsSection> {
  final _searchController = TextEditingController();
  _ReservationFilterState _filters = const _ReservationFilterState();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final data = _reservationPanelData(widget.reservations);
    return DashboardSection(
      icon: Icons.event_note_outlined,
      tone: StatusBadgeTone.accent,
      title: loc.translate('ownerRecentReservations'),
      subtitle: loc.translate('ownerReservationsSectionSubtitle'),
      action: Wrap(
        spacing: 8,
        children: [
          if (data.hasActiveFilters)
            TextButton(
              onPressed: _resetFilters,
              child: Text(loc.translate('ownerResetFilters')),
            ),
          if (widget.hasMoreReservations)
            TextButton(
              onPressed: widget.onLoadMoreReservations,
              child: Text(loc.translate('ownerLoadMore')),
            ),
        ],
      ),
      child: Column(
        children: [
          DashboardCard(
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _filters = _filters.copyWith(
                        searchQuery: value.trim().toLowerCase(),
                      );
                    });
                  },
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: loc.translate('ownerReservationSearchHint'),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in _reservationStatusFilterOptions(context))
                      ChoiceChip(
                        label: Text(option.label),
                        selected: _filters.status == option.value,
                        onSelected: (_) {
                          setState(() {
                            _filters = _filters.copyWith(status: option.value);
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in _reservationDateFilterOptions(context))
                      FilterChip(
                        label: Text(option.label),
                        selected: _filters.date == option.value,
                        onSelected: (_) {
                          setState(() {
                            _filters = _filters.copyWith(date: option.value);
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        label: loc.translate(
                          'ownerFilterStatusSummary',
                          args: {
                            'value': _filterLabel(
                              context,
                              _filters.status,
                              isStatus: true,
                            ),
                          },
                        ),
                        tone: _filters.status == 'all'
                            ? StatusBadgeTone.neutral
                            : StatusBadgeTone.accent,
                      ),
                      StatusBadge(
                        label: loc.translate(
                          'ownerFilterDateSummary',
                          args: {
                            'value': _filterLabel(
                              context,
                              _filters.date,
                              isStatus: false,
                            ),
                          },
                        ),
                        tone: _filters.date == 'all'
                            ? StatusBadgeTone.neutral
                            : StatusBadgeTone.accent,
                      ),
                      if (_filters.searchQuery.isNotEmpty)
                        StatusBadge(
                          label: loc.translate(
                            'ownerFilterSearchSummary',
                            args: {'value': _filters.searchQuery},
                          ),
                          tone: StatusBadgeTone.warning,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusBadge(
                      label: loc.translate(
                        'ownerReservationResultsCount',
                        args: {'count': '${data.filteredReservations.length}'},
                      ),
                      tone: StatusBadgeTone.accent,
                    ),
                    StatusBadge(
                      label: loc.translate(
                        'ownerReservationVisibleCount',
                        args: {'count': '${data.visibleReservations.length}'},
                      ),
                      tone: StatusBadgeTone.neutral,
                    ),
                    StatusBadge(
                      label: loc.translate(
                        'ownerReservationPendingCount',
                        args: {'count': '${data.pendingCount}'},
                      ),
                      tone: data.pendingCount > 0
                          ? StatusBadgeTone.warning
                          : StatusBadgeTone.success,
                    ),
                    StatusBadge(
                      label: loc.translate(
                        'ownerReservationCheckedInCount',
                        args: {'count': '${data.checkedInCount}'},
                      ),
                      tone: data.checkedInCount > 0
                          ? StatusBadgeTone.success
                          : StatusBadgeTone.neutral,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (data.filteredReservations.isEmpty)
            EmptyStateCard(
              icon: Icons.event_busy_outlined,
              title: loc.translate('ownerReservationsEmpty'),
              subtitle: loc.translate('ownerReservationsFilterEmpty'),
              tone: StatusBadgeTone.neutral,
            )
          else
            Column(
              children: data.visibleReservations.map((reservation) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DashboardCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    reservation.guestName.isEmpty
                                        ? reservation.restaurantName
                                        : reservation.guestName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    reservation.contact,
                                    style: const TextStyle(
                                      color: AppDesignSystem.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _ReservationStatusBadge(status: reservation.status),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _formatReservationDetails(reservation),
                          style: const TextStyle(color: AppDesignSystem.textMuted),
                        ),
                        if (reservation.note.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            reservation.note,
                            style: const TextStyle(
                              color: AppDesignSystem.textMuted,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: widget.isUpdatingReservationStatus
                                  ? null
                                  : () => widget.onUpdateReservationStatus(
                                        reservation,
                                        'confirmed',
                                      ),
                              child: Text(loc.translate('ownerActionConfirm')),
                            ),
                            OutlinedButton(
                              onPressed: widget.isUpdatingReservationStatus
                                  ? null
                                  : () => widget.onUpdateReservationStatus(
                                        reservation,
                                        'checked_in',
                                      ),
                              child: Text(loc.translate('ownerActionCheckIn')),
                            ),
                            OutlinedButton(
                              onPressed: widget.isUpdatingReservationStatus
                                  ? null
                                  : () => widget.onUpdateReservationStatus(
                                        reservation,
                                        'cancelled',
                                      ),
                              child: Text(loc.translate('ownerActionCancel')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  List<_FilterOption> _reservationStatusFilterOptions(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return [
      _FilterOption('all', loc.translate('ownerFilterAll')),
      _FilterOption('pending', loc.translate('ownerFilterPending')),
      _FilterOption('confirmed', loc.translate('ownerFilterConfirmed')),
      _FilterOption('cancelled', loc.translate('ownerFilterCancelled')),
      _FilterOption('checked_in', loc.translate('ownerFilterCheckedIn')),
    ];
  }

  List<_FilterOption> _reservationDateFilterOptions(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return [
      _FilterOption('all', loc.translate('ownerFilterAllDates')),
      _FilterOption('today', loc.translate('ownerFilterToday')),
      _FilterOption('upcoming', loc.translate('ownerFilterUpcoming')),
    ];
  }

  _ReservationPanelData _reservationPanelData(List<ReservationRecord> input) {
    final now = DateTime.now();
    final filtered = input.where((reservation) {
      final matchesStatus =
          _filters.status == 'all' ||
          _normalizeStatus(reservation.status) == _filters.status;
      bool matchesDate;
      if (_filters.date == 'today') {
        matchesDate = reservation.scheduledAt.year == now.year &&
            reservation.scheduledAt.month == now.month &&
            reservation.scheduledAt.day == now.day;
      } else if (_filters.date == 'upcoming') {
        matchesDate = reservation.scheduledAt.isAfter(now);
      } else {
        matchesDate = true;
      }
      final haystack =
          '${reservation.guestName} ${reservation.contact} ${reservation.restaurantName}'
              .toLowerCase();
      final matchesSearch =
          _filters.searchQuery.isEmpty || haystack.contains(_filters.searchQuery);
      return matchesStatus && matchesDate && matchesSearch;
    }).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final visibleReservations = filtered.take(widget.visibleCount).toList();
    final pendingCount = filtered
        .where((reservation) => _normalizeStatus(reservation.status) == 'pending')
        .length;
    final checkedInCount = filtered
        .where((reservation) => _normalizeStatus(reservation.status) == 'checked_in')
        .length;
    return _ReservationPanelData(
      filteredReservations: filtered,
      visibleReservations: visibleReservations,
      pendingCount: pendingCount,
      checkedInCount: checkedInCount,
      hasActiveFilters: _filters.hasActiveFilters,
    );
  }

  String _filterLabel(
    BuildContext context,
    String value, {
    required bool isStatus,
  }) {
    final options = isStatus
        ? _reservationStatusFilterOptions(context)
        : _reservationDateFilterOptions(context);
    return options.firstWhere((option) => option.value == value).label;
  }

  static String _formatReservationDetails(ReservationRecord reservation) {
    final scheduledAt = reservation.scheduledAt;
    final day = scheduledAt.day.toString().padLeft(2, '0');
    final month = scheduledAt.month.toString().padLeft(2, '0');
    final hour = scheduledAt.hour.toString().padLeft(2, '0');
    final minute = scheduledAt.minute.toString().padLeft(2, '0');
    return '${reservation.guests} nefer - $day.$month.${scheduledAt.year} - $hour:$minute';
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _filters = const _ReservationFilterState();
    });
  }
}

class _ReservationFilterState {
  const _ReservationFilterState({
    this.status = 'all',
    this.date = 'all',
    this.searchQuery = '',
  });

  final String status;
  final String date;
  final String searchQuery;

  bool get hasActiveFilters =>
      status != 'all' || date != 'all' || searchQuery.isNotEmpty;

  _ReservationFilterState copyWith({
    String? status,
    String? date,
    String? searchQuery,
  }) {
    return _ReservationFilterState(
      status: status ?? this.status,
      date: date ?? this.date,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class _ReservationPanelData {
  const _ReservationPanelData({
    required this.filteredReservations,
    required this.visibleReservations,
    required this.pendingCount,
    required this.checkedInCount,
    required this.hasActiveFilters,
  });

  final List<ReservationRecord> filteredReservations;
  final List<ReservationRecord> visibleReservations;
  final int pendingCount;
  final int checkedInCount;
  final bool hasActiveFilters;
}

class _FilterOption {
  const _FilterOption(this.value, this.label);

  final String value;
  final String label;
}

class _ReservationStatusBadge extends StatelessWidget {
  const _ReservationStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = _normalizeStatus(status);
    final tone = normalized == 'confirmed'
        ? StatusBadgeTone.success
        : normalized == 'cancelled'
            ? StatusBadgeTone.danger
            : normalized == 'checked_in'
                ? StatusBadgeTone.accent
                : StatusBadgeTone.warning;
    return StatusBadge(label: status, tone: tone);
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.child,
    this.footer,
  });

  final String title;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(height: 220, child: child),
          if (footer != null) ...[
            const SizedBox(height: 12),
            footer!,
          ],
        ],
      ),
    );
  }
}

List<PaymentRecord> _restaurantOrders(
  List<PaymentRecord> payments,
  Restaurant? restaurant,
) {
  if (restaurant == null) return const [];
  return payments.where((payment) {
    return payment.type == 'food_order' && payment.reference == restaurant.id;
  }).toList();
}

List<SupportTicket> _restaurantSupportTickets(
  List<SupportTicket> tickets,
  List<PaymentRecord> orders,
) {
  final orderIds = orders.map((order) => order.id).toSet();
  return tickets.where((ticket) => orderIds.contains(ticket.orderId)).toList();
}

double _weeklyRevenue(List<PaymentRecord> orders) {
  final now = DateTime.now();
  final weekStart = now.subtract(Duration(days: now.weekday - 1));
  return orders.where((order) {
    return order.createdAt.isAfter(weekStart.subtract(const Duration(seconds: 1)));
  }).fold<double>(0, (total, item) => total + item.amount);
}

_RevenueAnalyticsData _revenueAnalytics(List<PaymentRecord> orders) {
  final now = DateTime.now();
  final todayOrders = orders.where((order) {
    return order.createdAt.year == now.year &&
        order.createdAt.month == now.month &&
        order.createdAt.day == now.day;
  }).toList();
  final previousDay = now.subtract(const Duration(days: 1));
  final previousDayOrders = orders.where((order) {
    return order.createdAt.year == previousDay.year &&
        order.createdAt.month == previousDay.month &&
        order.createdAt.day == previousDay.day;
  }).toList();
  final weekStart = now.subtract(Duration(days: now.weekday - 1));
  final weeklyOrders = orders.where((order) {
    return order.createdAt.isAfter(weekStart.subtract(const Duration(seconds: 1)));
  }).toList();
  final previousWeekStart = weekStart.subtract(const Duration(days: 7));
  final previousWeekEnd = weekStart;
  final previousWeekOrders = orders.where((order) {
    return order.createdAt.isAfter(previousWeekStart.subtract(const Duration(seconds: 1))) &&
        order.createdAt.isBefore(previousWeekEnd);
  }).toList();
  final completedCount =
      orders.where((order) => _isCompletedOrderStatus(order.status)).length;
  final canceledCount =
      orders.where((order) => _isCanceledOrderStatus(order.status)).length;
  final totalRevenue = orders.fold<double>(0, (sum, order) => sum + order.amount);
  return _RevenueAnalyticsData(
    todayRevenue:
        todayOrders.fold<double>(0, (sum, order) => sum + order.amount),
    previousDayRevenue:
        previousDayOrders.fold<double>(0, (sum, order) => sum + order.amount),
    weeklyRevenue:
        weeklyOrders.fold<double>(0, (sum, order) => sum + order.amount),
    previousWeekRevenue:
        previousWeekOrders.fold<double>(0, (sum, order) => sum + order.amount),
    averageOrderValue: orders.isEmpty ? 0 : totalRevenue / orders.length,
    completionRate: orders.isEmpty ? 0 : (completedCount / orders.length) * 100,
    cancelRate: orders.isEmpty ? 0 : (canceledCount / orders.length) * 100,
    todayOrders: todayOrders.length,
    weeklyOrders: weeklyOrders.length,
  );
}

Map<String, int> _reservationStatusSummary(List<ReservationRecord> reservations) {
  final summary = <String, int>{};
  for (final reservation in reservations) {
    summary.update(reservation.status, (value) => value + 1, ifAbsent: () => 1);
  }
  return summary;
}

Map<int, int> _popularHours(List<ReservationRecord> reservations) {
  final summary = <int, int>{};
  for (final reservation in reservations) {
    summary.update(
      reservation.scheduledAt.hour,
      (value) => value + 1,
      ifAbsent: () => 1,
    );
  }
  return summary;
}

Map<int, int> _reviewRatingSummary(List<Review> reviews) {
  final summary = <int, int>{};
  for (final review in reviews) {
    summary.update(review.rating.round(), (value) => value + 1, ifAbsent: () => 1);
  }
  return summary;
}

Map<int, int> _normalizedReviewSummary(List<Review> reviews) {
  final summary = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
  for (final review in reviews) {
    final key = review.rating < 1
        ? 1
        : review.rating > 5
            ? 5
            : review.rating;
    summary.update(key, (value) => value + 1);
  }
  return summary;
}

double _previousWeekRevenue(List<PaymentRecord> orders, DateTime now) {
  final weekStart = now.subtract(Duration(days: now.weekday - 1));
  final previousWeekStart = weekStart.subtract(const Duration(days: 7));
  return orders
      .where((order) {
        return order.createdAt.isAfter(
              previousWeekStart.subtract(const Duration(seconds: 1)),
            ) &&
            order.createdAt.isBefore(weekStart);
      })
      .fold<double>(0, (sum, order) => sum + order.amount);
}

String _formatTrendDelta(BuildContext context, double current, double previous) {
  final loc = AppLocalizations.of(context)!;
  if (previous <= 0 && current <= 0) {
    return loc.translate('ownerTrendFlat');
  }
  if (previous <= 0 && current > 0) {
    return loc.translate('ownerTrendUp', args: {'value': '100'});
  }
  final percent = ((current - previous) / previous) * 100;
  if (percent.abs() < 1) {
    return loc.translate('ownerTrendFlat');
  }
  if (percent > 0) {
    return loc.translate(
      'ownerTrendUp',
      args: {'value': percent.abs().toStringAsFixed(0)},
    );
  }
  return loc.translate(
    'ownerTrendDown',
    args: {'value': percent.abs().toStringAsFixed(0)},
  );
}

String _reservationDeltaLabel(
  BuildContext context,
  List<ReservationRecord> reservations,
  DateTime now,
) {
  final today = reservations.where((reservation) {
    return reservation.scheduledAt.year == now.year &&
        reservation.scheduledAt.month == now.month &&
        reservation.scheduledAt.day == now.day;
  }).length;
  final yesterdayDate = now.subtract(const Duration(days: 1));
  final yesterday = reservations.where((reservation) {
    return reservation.scheduledAt.year == yesterdayDate.year &&
        reservation.scheduledAt.month == yesterdayDate.month &&
        reservation.scheduledAt.day == yesterdayDate.day;
  }).length;
  return _formatTrendDelta(context, today.toDouble(), yesterday.toDouble());
}

StatusBadgeTone _trendTone(String text) {
  final normalized = text.toLowerCase();
  if (normalized.contains('+') || normalized.contains('up')) {
    return StatusBadgeTone.success;
  }
  if (normalized.contains('-') || normalized.contains('down')) {
    return StatusBadgeTone.warning;
  }
  return StatusBadgeTone.neutral;
}

String _completionTrendLabel(BuildContext context, _RevenueAnalyticsData analytics) {
  final loc = AppLocalizations.of(context)!;
  if (analytics.completionRate >= 80) {
    return loc.translate('ownerCompletionStrong');
  }
  if (analytics.completionRate >= 55) {
    return loc.translate('ownerCompletionStable');
  }
  return loc.translate('ownerCompletionRisk');
}

int _pendingReplies(List<Review> reviews) {
  return reviews.where((review) => review.ownerReply.trim().isEmpty).length;
}

String _reviewSentimentLabel(BuildContext context, List<Review> reviews) {
  final loc = AppLocalizations.of(context)!;
  if (reviews.isEmpty) return loc.translate('ownerTrendFlat');
  final now = DateTime.now();
  final currentWindow = reviews.where((review) {
    return review.createdAt.isAfter(now.subtract(const Duration(days: 7)));
  }).toList();
  final previousWindow = reviews.where((review) {
    return review.createdAt.isAfter(now.subtract(const Duration(days: 14))) &&
        review.createdAt.isBefore(now.subtract(const Duration(days: 7)));
  }).toList();
  final currentAverage = currentWindow.isEmpty
      ? 0.0
      : currentWindow.fold<int>(0, (sum, review) => sum + review.rating) /
          currentWindow.length;
  final previousAverage = previousWindow.isEmpty
      ? 0.0
      : previousWindow.fold<int>(0, (sum, review) => sum + review.rating) /
          previousWindow.length;
  if (currentAverage == 0 && previousAverage == 0) {
    return loc.translate('ownerTrendFlat');
  }
  final diff = currentAverage - previousAverage;
  if (diff.abs() < 0.2) {
    return loc.translate('ownerReviewSentimentStable');
  }
  if (diff > 0) {
    return loc.translate('ownerReviewSentimentUp');
  }
  return loc.translate('ownerReviewSentimentDown');
}

StatusBadgeTone _reviewSentimentTone(List<Review> reviews) {
  final now = DateTime.now();
  final currentWindow = reviews.where((review) {
    return review.createdAt.isAfter(now.subtract(const Duration(days: 7)));
  }).toList();
  if (currentWindow.isEmpty) return StatusBadgeTone.neutral;
  final average = currentWindow.fold<int>(0, (sum, review) => sum + review.rating) /
      currentWindow.length;
  if (average >= 4.0) return StatusBadgeTone.success;
  if (average >= 3.0) return StatusBadgeTone.accent;
  return StatusBadgeTone.warning;
}

String _replyPressureLabel(BuildContext context, List<Review> reviews) {
  final loc = AppLocalizations.of(context)!;
  final now = DateTime.now();
  final pendingAged = reviews.where((review) {
    return review.ownerReply.trim().isEmpty &&
        now.difference(review.createdAt).inDays >= 2;
  }).length;
  if (pendingAged == 0) {
    return loc.translate('ownerReplyPressureClear');
  }
  if (pendingAged <= 2) {
    return loc.translate(
      'ownerReplyPressureWarm',
      args: {'count': '$pendingAged'},
    );
  }
  return loc.translate(
    'ownerReplyPressureHigh',
    args: {'count': '$pendingAged'},
  );
}

StatusBadgeTone _replyPressureTone(List<Review> reviews) {
  final now = DateTime.now();
  final pendingAged = reviews.where((review) {
    return review.ownerReply.trim().isEmpty &&
        now.difference(review.createdAt).inDays >= 2;
  }).length;
  if (pendingAged == 0) return StatusBadgeTone.success;
  if (pendingAged <= 2) return StatusBadgeTone.accent;
  return StatusBadgeTone.warning;
}

int? _dominantRating(Map<int, int> summary) {
  int? result;
  var max = -1;
  for (final entry in summary.entries) {
    if (entry.value > max) {
      max = entry.value;
      result = entry.key;
    }
  }
  return max <= 0 ? null : result;
}

String? _topComplaint(List<Review> reviews) {
  const patterns = {
    'service': ['service', 'servis', 'gec', 'wait', 'slow'],
    'food': ['food', 'yemek', 'dad', 'taste', 'cold'],
    'music': ['music', 'musiqi', 'ses', 'noise', 'loud'],
    'cleanliness': ['clean', 'temiz', 'dirty', 'kirli'],
    'staff': ['staff', 'heyet', 'garson', 'rude'],
  };
  final scores = <String, int>{};
  for (final review in reviews) {
    final comment = review.comment.toLowerCase();
    for (final entry in patterns.entries) {
      for (final token in entry.value) {
        if (comment.contains(token)) {
          scores.update(entry.key, (value) => value + 1, ifAbsent: () => 1);
          break;
        }
      }
    }
  }
  if (scores.isEmpty) return null;
  final top = scores.entries.reduce((best, current) {
    return current.value > best.value ? current : best;
  });
  return top.key;
}

String _peakHourInsight(BuildContext context, List<ReservationRecord> reservations) {
  final loc = AppLocalizations.of(context)!;
  final popularHours = _popularHours(reservations);
  if (popularHours.isEmpty) {
    return loc.translate('ownerLowHoursEmpty');
  }
  final sorted = popularHours.entries.toList()
    ..sort((a, b) => a.value.compareTo(b.value));
  final weakest = sorted.first.key;
  final strongest = sorted.last.key;
  return loc.translate(
    'ownerPeakHourInsight',
    args: {
      'best': '${strongest.toString().padLeft(2, '0')}:00-${(strongest + 2).toString().padLeft(2, '0')}:00',
      'weak': '${weakest.toString().padLeft(2, '0')}:00-${(weakest + 2).toString().padLeft(2, '0')}:00',
    },
  );
}

List<_SuggestionData> _buildSuggestions(
  BuildContext context,
  Restaurant? restaurant,
  List<ReservationRecord> reservations,
  List<Review> reviews,
) {
  final loc = AppLocalizations.of(context)!;
  final suggestions = <_SuggestionData>[];
  final pendingReplies = _pendingReplies(reviews);
  if (pendingReplies > 0) {
    suggestions.add(
      _SuggestionData(
        icon: Icons.reply_all_outlined,
        title: loc.translate('ownerSuggestionReplyTitle'),
        subtitle: loc.translate(
          'ownerSuggestionReplySubtitle',
          args: {'count': '$pendingReplies'},
        ),
      ),
    );
  }

  if (restaurant != null && restaurant.campaigns.isEmpty) {
    suggestions.add(
      _SuggestionData(
        icon: Icons.campaign_outlined,
        title: loc.translate('ownerSuggestionCampaignTitle'),
        subtitle: loc.translate('ownerCampaignGrowthHint'),
      ),
    );
  }

  if (restaurant != null && restaurant.images.length < 3) {
    suggestions.add(
      _SuggestionData(
        icon: Icons.photo_library_outlined,
        title: loc.translate('ownerSuggestionMediaTitle'),
        subtitle: loc.translate('ownerSuggestionMediaSubtitle'),
      ),
    );
  }

  if (reservations.isNotEmpty) {
    suggestions.add(
      _SuggestionData(
        icon: Icons.schedule_outlined,
        title: loc.translate('ownerSuggestionQuietHoursTitle'),
        subtitle: _peakHourInsight(context, reservations),
      ),
    );
  }

  if (restaurant != null && restaurant.menu.length < 5) {
    suggestions.add(
      _SuggestionData(
        icon: Icons.restaurant_menu_outlined,
        title: loc.translate('ownerSuggestionMenuTitle'),
        subtitle: loc.translate('ownerSuggestionMenuSubtitle'),
      ),
    );
  }

  if (suggestions.isEmpty) {
    suggestions.add(
      _SuggestionData(
        icon: Icons.verified_outlined,
        title: loc.translate('ownerSuggestionHealthyTitle'),
        subtitle: loc.translate('ownerSuggestionHealthySubtitle'),
      ),
    );
  }

  return suggestions.take(4).toList();
}

int _profileCompleteness(Restaurant restaurant, List<Review> reviews) {
  var score = 20;
  if (restaurant.images.length >= 3) score += 15;
  if (restaurant.menu.length >= 5) score += 15;
  if (restaurant.campaigns.isNotEmpty) score += 10;
  if (restaurant.availability.isNotEmpty) score += 10;
  if (restaurant.description.trim().isNotEmpty) score += 10;
  if (restaurant.phone.trim().isNotEmpty) score += 5;
  if (restaurant.website.trim().isNotEmpty || restaurant.instagram.trim().isNotEmpty) {
    score += 5;
  }
  if (reviews.isNotEmpty) score += 5;
  if (reviews.isNotEmpty && _pendingReplies(reviews) == 0) score += 5;
  if (score < 0) return 0;
  if (score > 100) return 100;
  return score;
}

List<String> _profileCompletenessGaps(
  BuildContext context,
  Restaurant restaurant,
  List<Review> reviews,
) {
  final loc = AppLocalizations.of(context)!;
  final gaps = <String>[];
  if (restaurant.images.length < 3) {
    gaps.add(loc.translate('ownerGapImages'));
  }
  if (restaurant.menu.length < 5) {
    gaps.add(loc.translate('ownerGapMenu'));
  }
  if (restaurant.campaigns.isEmpty) {
    gaps.add(loc.translate('ownerGapCampaign'));
  }
  if (restaurant.availability.isEmpty) {
    gaps.add(loc.translate('ownerGapAvailability'));
  }
  if (_pendingReplies(reviews) > 0) {
    gaps.add(
      loc.translate(
        'ownerGapReplies',
        args: {'count': '${_pendingReplies(reviews)}'},
      ),
    );
  }
  if (gaps.isEmpty) {
    gaps.add(loc.translate('ownerProfileHealthyHint'));
  }
  return gaps;
}

List<_NotificationItem> _notificationItems(
  BuildContext context, {
  required Restaurant? restaurant,
  required List<ReservationRecord> reservations,
  required List<Review> reviews,
  required List<SupportTicket> tickets,
  required String? fcmToken,
}) {
  final loc = AppLocalizations.of(context)!;
  final items = <_NotificationItem>[];
  final now = DateTime.now();
  final upcoming = reservations.where((reservation) {
    return reservation.scheduledAt.isAfter(now) &&
        reservation.scheduledAt.isBefore(now.add(const Duration(days: 1)));
  }).length;
  if (upcoming > 0) {
    items.add(
      _NotificationItem(
        icon: Icons.upcoming_outlined,
        title: loc.translate('ownerNotifReservationsTitle'),
        subtitle: loc.translate(
          'ownerNotifReservationsSubtitle',
          args: {'count': '$upcoming'},
        ),
        badge: '$upcoming',
        tone: StatusBadgeTone.accent,
      ),
    );
  }
  final pendingReplies = _pendingReplies(reviews);
  if (pendingReplies > 0) {
    items.add(
      _NotificationItem(
        icon: Icons.reviews_outlined,
        title: loc.translate('ownerNotifReviewsTitle'),
        subtitle: loc.translate(
          'ownerNotifReviewsSubtitle',
          args: {'count': '$pendingReplies'},
        ),
        badge: '$pendingReplies',
        tone: StatusBadgeTone.warning,
      ),
    );
  }
  final openTickets = tickets.where((ticket) => _isOpenTicket(ticket.status)).length;
  if (openTickets > 0) {
    items.add(
      _NotificationItem(
        icon: Icons.support_agent_outlined,
        title: loc.translate('ownerNotifTicketsTitle'),
        subtitle: loc.translate(
          'ownerNotifTicketsSubtitle',
          args: {'count': '$openTickets'},
        ),
        badge: '$openTickets',
        tone: StatusBadgeTone.danger,
      ),
    );
  }
  if (restaurant != null && restaurant.campaigns.isNotEmpty) {
    items.add(
      _NotificationItem(
        icon: Icons.campaign_outlined,
        title: loc.translate('ownerNotifCampaignTitle'),
        subtitle: loc.translate(
          'ownerNotifCampaignSubtitle',
          args: {'count': '${restaurant.campaigns.length}'},
        ),
        badge: '${restaurant.campaigns.length}',
        tone: StatusBadgeTone.success,
      ),
    );
  }
  items.add(
    _NotificationItem(
      icon: Icons.notifications_active_outlined,
      title: loc.translate('ownerNotifPushTitle'),
      subtitle: fcmToken == null
          ? loc.translate('ownerNotifPushInactive')
          : loc.translate('ownerNotifPushActive'),
      badge: fcmToken == null
          ? loc.translate('ownerNotifOff')
          : loc.translate('ownerNotifOn'),
      tone: fcmToken == null
          ? StatusBadgeTone.neutral
          : StatusBadgeTone.success,
    ),
  );
  return items.take(5).toList();
}

List<_ActivityTimelineItem> _latestActivityTimeline(
  BuildContext context, {
  required List<ReservationRecord> reservations,
  required List<Review> reviews,
  required List<SupportTicket> tickets,
}) {
  final loc = AppLocalizations.of(context)!;
  final items = <_ActivityTimelineItem>[
    ...reservations.map(
      (reservation) => _ActivityTimelineItem(
        icon: Icons.event_available_outlined,
        title: loc.translate('ownerActivityReservationTitle'),
        subtitle: '${reservation.contact} • ${reservation.status}',
        time: reservation.createdAt,
      ),
    ),
    ...reviews.map(
      (review) => _ActivityTimelineItem(
        icon: Icons.rate_review_outlined,
        title: loc.translate('ownerActivityReviewTitle'),
        subtitle: review.comment.trim().isEmpty ? review.reviewer : review.comment,
        time: review.createdAt,
      ),
    ),
    ...tickets.map(
      (ticket) => _ActivityTimelineItem(
        icon: Icons.support_agent_outlined,
        title: loc.translate('ownerActivityTicketTitle'),
        subtitle: ticket.orderTitle.isEmpty ? ticket.type : ticket.orderTitle,
        time: ticket.lastUpdatedAt ?? ticket.createdAt,
      ),
    ),
  ];
  items.sort((a, b) => b.time.compareTo(a.time));
  return items.take(4).toList();
}

String _relativeTimeLabel(BuildContext context, DateTime time) {
  final loc = AppLocalizations.of(context)!;
  final diff = DateTime.now().difference(time);
  if (diff.inMinutes < 1) {
    return loc.translate('ownerActivityNow');
  }
  if (diff.inHours < 1) {
    return loc.translate('ownerActivityMinutesAgo', args: {'count': '${diff.inMinutes}'});
  }
  if (diff.inDays < 1) {
    return loc.translate('ownerActivityHoursAgo', args: {'count': '${diff.inHours}'});
  }
  return loc.translate('ownerActivityDaysAgo', args: {'count': '${diff.inDays}'});
}

String _buildWeeklyReport(
  BuildContext context,
  Restaurant? restaurant,
  List<ReservationRecord> reservations,
  List<Review> reviews,
  List<PaymentRecord> orders,
) {
  final loc = AppLocalizations.of(context)!;
  final analytics = _revenueAnalytics(orders);
  final activeReservations = reservations.where((reservation) {
    return _isActiveReservationStatus(reservation.status);
  }).length;
  return [
    '${loc.translate('ownerDashboardTitle')} - ${restaurant?.name ?? loc.translate('ownerNoRestaurantSelected')}',
    loc.translate('ownerWeeklyReportTitle'),
    '${loc.translate('ownerExecutiveRevenueWeek')}: ${analytics.weeklyRevenue.toStringAsFixed(0)} AZN',
    loc.translate('ownerWeeklyOrdersCount', args: {'count': '${analytics.weeklyOrders}'}),
    loc.translate('ownerPendingRepliesSummary', args: {'count': '${_pendingReplies(reviews)}'}),
    loc.translate('ownerActiveReservationsCount', args: {'count': '$activeReservations'}),
  ].join('\n');
}

String _normalizeStatus(String value) => value.trim().toLowerCase();

bool _isActiveReservationStatus(String status) {
  final normalized = _normalizeStatus(status);
  return normalized == 'confirmed' || normalized == 'pending';
}

bool _isActiveOrderStatus(String status) {
  final normalized = _normalizeStatus(status);
  return normalized == 'pending' ||
      normalized == 'processing' ||
      normalized == 'on_the_way';
}

bool _isCompletedOrderStatus(String status) {
  final normalized = _normalizeStatus(status);
  return normalized == 'completed' ||
      normalized == 'paid' ||
      normalized == 'delivered';
}

bool _isCanceledOrderStatus(String status) {
  final normalized = _normalizeStatus(status);
  return normalized == 'cancelled' || normalized == 'canceled';
}

bool _isOpenTicket(String status) => _normalizeStatus(status) != 'closed';

String _buildMonthlyReport(
  BuildContext context,
  Restaurant? restaurant,
  List<ReservationRecord> reservations,
  List<Review> reviews,
  List<PaymentRecord> orders,
) {
  final loc = AppLocalizations.of(context)!;
  final monthOrders = _monthlyOrders(orders);
  final revenue = monthOrders.fold<double>(0, (sum, order) => sum + order.amount);
  return [
    '${loc.translate('ownerDashboardTitle')} - ${restaurant?.name ?? loc.translate('ownerNoRestaurantSelected')}',
    loc.translate('ownerMonthlyReportTitle'),
    '${loc.translate('ownerRevenue')}: ${revenue.toStringAsFixed(0)} AZN',
    loc.translate('ownerMonthlyOrdersCount', args: {'count': '${monthOrders.length}'}),
    '${loc.translate('reviewsStat')}: ${reviews.length}',
    '${loc.translate('reservationsStat')}: ${reservations.length}',
  ].join('\n');
}

List<PaymentRecord> _monthlyOrders(List<PaymentRecord> orders) {
  final now = DateTime.now();
  return orders.where((order) {
    return order.createdAt.year == now.year && order.createdAt.month == now.month;
  }).toList();
}

List<PieChartSectionData> _reservationStatusSections(Map<String, int> summary) {
  const palette = [
    Colors.green,
    Colors.redAccent,
    AppDesignSystem.primary,
    Colors.orangeAccent,
  ];
  final entries = summary.entries.toList();
  return [
    for (var i = 0; i < entries.length; i++)
      PieChartSectionData(
        value: entries[i].value.toDouble(),
        title: '${entries[i].value}',
        radius: 54,
        color: palette[i % palette.length],
        titleStyle: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
  ];
}

List<BarChartGroupData> _popularHourBarGroups(Map<int, int> popularHours) {
  final entries = popularHours.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return [
    for (var i = 0; i < entries.length; i++)
      BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: entries[i].value.toDouble(),
            color: AppDesignSystem.primary,
            width: 16,
            borderRadius: BorderRadius.circular(8),
          ),
        ],
      ),
  ];
}

List<BarChartGroupData> _reviewRatingBarGroups(Map<int, int> reviewSummary) {
  final entries = reviewSummary.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return [
    for (var i = 0; i < entries.length; i++)
      BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: entries[i].value.toDouble(),
            color: Colors.amber,
            width: 18,
            borderRadius: BorderRadius.circular(8),
          ),
        ],
      ),
  ];
}
