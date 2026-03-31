import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/app_providers.dart';
import '../../admin/admin.dart';
import '../../../data/profile_analytics.dart';
import '../../discovery/presentation/my_orders_page.dart';
import '../../../models/reservation_record.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/payment_record.dart';
import '../../../theme/app_design_system.dart';
import '../../../widgets/premium_ui.dart';
import 'growth_center_page.dart';
import 'loyalty_page.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authServiceProvider).currentUser;
    final userRole =
        ref.watch(currentUserRoleProvider).valueOrNull ?? AppUserRole.guest;
    final loc = AppLocalizations.of(context)!;
    final favorites = ref.watch(favoritesControllerProvider).valueOrNull ?? const <String>{};
    final profileMetricsAsync = ref.watch(profileMetricsProvider);
    final paymentHistoryAsync = ref.watch(paymentHistoryProvider);
    final reservationHistoryAsync = ref.watch(reservationHistoryProvider);
    final pendingSyncCountAsync = ref.watch(pendingSyncCountProvider);

    if (user == null) {
      return Scaffold(
        backgroundColor: AppDesignSystem.scaffoldDark,
        appBar: AppBar(title: Text(loc.translate('profilePageTitle'))),
        body: PremiumScaffoldBackground(
          child: Center(
            child: Text('User not found', style: TextStyle(color: Colors.white)),
          ),
        ),
      );
    }

    final userDoc = FirebaseFirestore.instance.collection('users').doc(user.uid);

    return Scaffold(
      backgroundColor: AppDesignSystem.scaffoldDark,
      appBar: AppBar(title: Text(loc.translate('profilePageTitle'))),
      body: PremiumScaffoldBackground(
        padding: const EdgeInsets.all(16),
        child: ListView(
        children: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: userDoc.snapshots(),
            builder: (context, snapshot) {
              final data = snapshot.data?.data() ?? const <String, dynamic>{};
              final displayName =
                  (data['displayName'] as String?)?.trim().isNotEmpty == true
                  ? data['displayName'] as String
                  : (user.displayName?.trim().isNotEmpty == true
                        ? user.displayName!
                        : (user.email?.split('@').first ?? 'User'));
              final email = (data['email'] as String?) ?? user.email ?? '';
              final provider = (data['provider'] as String?) ?? 'password';
              final photoUrl = data['photoUrl'] as String?;

              return PremiumPanel(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: AppDesignSystem.surfaceMuted,
                      backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl == null || photoUrl.isEmpty
                          ? Text(
                              displayName.isEmpty
                                  ? 'U'
                                  : displayName.characters.first.toUpperCase(),
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: AppDesignSystem.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            email,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFFB9BED7),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppDesignSystem.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Provider: $provider',
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: AppDesignSystem.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          PremiumPanel(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const GrowthCenterPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: Text(loc.translate('navGrowthHub')),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LoyaltyPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.workspace_premium_outlined),
                  label: Text(loc.translate('navLoyalty')),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MyOrdersPage(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(loc.translate('navMyOrders')),
                ),
                if (userRole == AppUserRole.owner || userRole == AppUserRole.admin)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const OwnerDashboardPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.storefront_outlined),
                    label: Text(loc.translate('ownerDashboardTitle')),
                  ),
                if (userRole == AppUserRole.admin)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AdminPanelPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.admin_panel_settings_outlined),
                    label: Text(loc.translate('drawerAdmin')),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          profileMetricsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => const SizedBox.shrink(),
            data: (metrics) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('profileStatsTitle'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _metricCard(
                        context,
                        loc.translate('favoritesStat'),
                        '${favorites.length}',
                        Icons.favorite_outline,
                      ),
                      _metricCard(
                        context,
                        loc.translate('reservationsStat'),
                        '${metrics.reservationCount}',
                        Icons.event_available_outlined,
                      ),
                      _metricCard(
                        context,
                        loc.translate('reviewsStat'),
                        '${metrics.reviewCount}',
                        Icons.rate_review_outlined,
                      ),
                      _metricCard(
                        context,
                        loc.translate('averageRating'),
                        metrics.averageRating.toStringAsFixed(1),
                        Icons.star_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (metrics.recentReservations.isNotEmpty) ...[
                    Text(
                      loc.translate('recentReservationsTitle'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    ...metrics.recentReservations.map(
                      (event) => _historyCard(
                        context,
                        icon: Icons.event_available_outlined,
                        title:
                            ProfileAnalytics.parseRestaurantName(event.detail) ??
                            'Restaurant',
                        subtitle:
                            ProfileAnalytics.parseReservationScheduled(event.detail) !=
                                null
                            ? ProfileAnalytics.formatDateTime(
                                ProfileAnalytics.parseReservationScheduled(
                                  event.detail,
                                )!,
                              )
                            : event.createdAt.toLocal().toString().split('.').first,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (metrics.recentReviews.isNotEmpty) ...[
                    Text(
                      loc.translate('recentReviewsTitle'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    ...metrics.recentReviews.map(
                      (event) => _historyCard(
                        context,
                        icon: Icons.rate_review_outlined,
                        title:
                            ProfileAnalytics.parseRestaurantName(event.detail) ??
                            'Restaurant',
                        subtitle:
                            'Rating ${ProfileAnalytics.parseRatingDetail(event.detail)?.toStringAsFixed(1) ?? '-'}',
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (metrics.recentFavorites.isNotEmpty) ...[
                    Text(
                      loc.translate('recentFavoritesTitle'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    ...metrics.recentFavorites.map(
                      (event) => _historyCard(
                        context,
                        icon: Icons.favorite_outline,
                        title:
                            ProfileAnalytics.parseRestaurantName(event.detail) ??
                            'Restaurant',
                        subtitle:
                            ProfileAnalytics.parseFavoriteAction(event.detail) ==
                                'removed'
                            ? 'Removed from favorites'
                            : 'Added to favorites',
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          reservationHistoryAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (reservations) {
              if (reservations.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My reservations',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  ...reservations.take(4).map(
                    (reservation) => _reservationCard(context, ref, reservation),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          paymentHistoryAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (payments) {
              if (payments.isEmpty) {
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payment history',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  ...payments.take(4).map(
                    (payment) => _historyCard(
                      context,
                      icon: Icons.credit_card_outlined,
                      title: payment.title,
                      subtitle:
                          '${payment.amount.toStringAsFixed(2)} ${payment.currency} - ${_paymentStatusLabel(payment)}',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          pendingSyncCountAsync.when(
            loading: () => _historyCard(
              context,
              icon: Icons.sync_outlined,
              title: 'Offline sync',
              subtitle: 'Loading...',
            ),
            error: (_, _) => _historyCard(
              context,
              icon: Icons.sync_outlined,
              title: 'Offline sync',
              subtitle: 'Status unavailable.',
            ),
            data: (pendingCount) => _historyCard(
              context,
              icon: Icons.sync_outlined,
              title: 'Offline sync',
              subtitle: pendingCount == 0
                  ? 'All local changes are synced.'
                  : '$pendingCount pending action(s) waiting for sync.',
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _reservationCard(
    BuildContext context,
    WidgetRef ref,
    ReservationRecord reservation,
  ) {
    final canCancel = reservation.status == 'confirmed';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PremiumPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    reservation.restaurantName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _statusChip(reservation.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${reservation.city} • ${reservation.guests} guest(s)',
              style: const TextStyle(color: AppDesignSystem.textMuted),
            ),
            const SizedBox(height: 6),
            Text(
              ProfileAnalytics.formatDateTime(reservation.scheduledAt),
              style: const TextStyle(color: AppDesignSystem.textSoft),
            ),
            if (reservation.checkedInAt != null) ...[
              const SizedBox(height: 6),
              Text(
                'Checked in: ${ProfileAnalytics.formatDateTime(reservation.checkedInAt!)}',
                style: const TextStyle(color: AppDesignSystem.primary),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: reservation.qrCodeToken.isEmpty
                        ? null
                        : () => _showReservationQr(context, reservation),
                    icon: const Icon(Icons.qr_code_2),
                    label: const Text('QR'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: canCancel
                        ? () async {
                            await ref
                                .read(restaurantRepositoryProvider)
                                .updateReservationStatus(
                                  reservation.id,
                                  'cancelled',
                                );
                            ref.invalidate(reservationHistoryProvider);
                          }
                        : null,
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final normalized = status.toLowerCase();
    final color = normalized == 'cancelled'
        ? Colors.redAccent
        : normalized == 'checked_in'
        ? AppDesignSystem.primary
        : Colors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }

  void _showReservationQr(BuildContext context, ReservationRecord reservation) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(reservation.restaurantName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(
              data:
                  'reservation:${reservation.qrCodeToken}|restaurant:${reservation.restaurantName}|scheduled:${reservation.scheduledAt.toIso8601String()}',
              version: QrVersions.auto,
              size: 180,
            ),
            const SizedBox(height: 12),
            SelectableText(reservation.qrCodeToken, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _metricCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return SizedBox(
      width: 170,
      child: PremiumPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppDesignSystem.primary),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppDesignSystem.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _historyCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return PremiumPanel(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: AppDesignSystem.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppDesignSystem.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _paymentStatusLabel(PaymentRecord payment) {
    if (payment.metadata['fallback'] == true) {
      return 'Offline sync queued';
    }
    if (payment.status == 'demo_paid') {
      return 'Cloud demo payment';
    }
    if (payment.status == 'pending') {
      return 'Cloud payment pending';
    }
    return payment.status;
  }
}
