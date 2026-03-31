import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/growth_store.dart';
import '../../../data/loyalty_store.dart';
import '../../../models/payment_record.dart';
import '../../../models/restaurant.dart';
import '../../../models/support_ticket.dart';
import '../../../theme/app_design_system.dart';
import '../../discovery/presentation/favorites_page.dart';
import '../../discovery/presentation/my_orders_page.dart';
import 'loyalty_page.dart';

class GrowthCenterPage extends ConsumerWidget {
  const GrowthCenterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final growthAsync = ref.watch(growthProfileProvider);
    final loyaltyAsync = ref.watch(loyaltyStateProvider);
    final paymentsAsync = ref.watch(paymentHistoryProvider);
    final reservationsAsync = ref.watch(reservationHistoryProvider);
    final supportTicketsAsync = ref.watch(supportTicketsProvider);
    final favoritesAsync = ref.watch(favoritesControllerProvider);
    final restaurantsAsync = ref.watch(restaurantsProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        title: const Text('Rewards & Orders'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(growthProfileProvider);
          ref.invalidate(loyaltyStateProvider);
          ref.invalidate(paymentHistoryProvider);
          ref.invalidate(reservationHistoryProvider);
          ref.invalidate(supportTicketsProvider);
          ref.invalidate(restaurantsProvider);
          await ref.read(favoritesControllerProvider.notifier).load();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            growthAsync.when(
              loading: () => const _LoadingCard(height: 156),
              error: (_, _) => const _InfoCard(
                title: 'Growth profile unavailable',
                subtitle: 'Customer growth preferences could not be loaded.',
              ),
              data: (growth) => loyaltyAsync.when(
                loading: () => const _LoadingCard(height: 156),
                error: (_, _) => const _InfoCard(
                  title: 'Rewards unavailable',
                  subtitle: 'Loyalty details could not be loaded.',
                ),
                data: (loyalty) => _GrowthHero(
                  growth: growth,
                  loyalty: loyalty,
                  activeOrders: _activeOrders(paymentsAsync.valueOrNull ?? const []),
                  activeReservations:
                      _activeReservations(reservationsAsync.valueOrNull ?? const []),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _SectionLabel(
              title: 'Quick actions',
              subtitle: 'The fastest surfaces for guests to come back and order again.',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _QuickActionTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'My orders',
                  subtitle: 'Track delivery and reorder fast.',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyOrdersPage()),
                  ),
                ),
                _QuickActionTile(
                  icon: Icons.workspace_premium_outlined,
                  title: 'Coupons',
                  subtitle: 'Claim rewards and promo perks.',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoyaltyPage()),
                  ),
                ),
                _QuickActionTile(
                  icon: Icons.favorite_outline,
                  title: 'Favorites',
                  subtitle: 'Jump back to saved restaurants.',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FavoritesPage()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            loyaltyAsync.when(
              loading: () => const _LoadingCard(height: 180),
              error: (_, _) => const SizedBox.shrink(),
              data: (loyalty) {
                final unlockedCoupons = loyalty.coupons
                    .where((coupon) => loyalty.points >= coupon.requiredPoints)
                    .toList();
                return _Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel(
                        title: 'Unlocked coupons',
                        subtitle: 'These are the reward hooks that keep guests returning.',
                      ),
                      const SizedBox(height: 12),
                      if (unlockedCoupons.isEmpty)
                        const _MutedMessage(
                          text: 'No unlocked coupons yet. Complete more orders, reservations, favorites and shares.',
                        )
                      else
                        ...unlockedCoupons.map(
                          (coupon) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _CouponTile(coupon: coupon),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            paymentsAsync.when(
              loading: () => const _LoadingCard(height: 220),
              error: (_, _) => const SizedBox.shrink(),
              data: (payments) => _OrdersSnapshot(
                orders: payments.where((entry) => entry.type == 'food_order').toList(),
              ),
            ),
            const SizedBox(height: 20),
            supportTicketsAsync.when(
              loading: () => const _LoadingCard(height: 160),
              error: (_, _) => const SizedBox.shrink(),
              data: (tickets) => reservationsAsync.when(
                loading: () => const _LoadingCard(height: 160),
                error: (_, _) => const SizedBox.shrink(),
                data: (reservations) => _ServiceHealthPanel(
                  tickets: tickets,
                  reservations: reservations,
                ),
              ),
            ),
            const SizedBox(height: 20),
            restaurantsAsync.when(
              loading: () => const _LoadingCard(height: 240),
              error: (_, _) => const SizedBox.shrink(),
              data: (restaurants) {
                final growth = growthAsync.valueOrNull ?? GrowthProfile.empty();
                final favorites = favoritesAsync.valueOrNull ?? const <String>{};
                final recommended = _recommendedRestaurants(
                  restaurants: restaurants,
                  growth: growth,
                  favoriteIds: favorites,
                );
                return _Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionLabel(
                        title: 'Retention picks',
                        subtitle: 'Restaurants that best match saved behavior and preferred city.',
                      ),
                      const SizedBox(height: 12),
                      if (recommended.isEmpty)
                        const _MutedMessage(
                          text: 'No recommendation candidates yet. Add favorites or complete onboarding to improve this feed.',
                        )
                      else
                        ...recommended.map(
                          (restaurant) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _RestaurantSuggestionTile(restaurant: restaurant),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static int _activeOrders(List<PaymentRecord> payments) {
    return payments.where((payment) {
      return payment.type == 'food_order' &&
          payment.status != 'completed' &&
          payment.status != 'canceled' &&
          payment.status != 'cancelled';
    }).length;
  }

  static int _activeReservations(List<dynamic> reservations) {
    return reservations.where((reservation) {
      final status = '${reservation.status}'.toLowerCase();
      return status == 'confirmed' || status == 'checked_in' || status == 'pending';
    }).length;
  }

  static List<Restaurant> _recommendedRestaurants({
    required List<Restaurant> restaurants,
    required GrowthProfile growth,
    required Set<String> favoriteIds,
  }) {
    final scored = restaurants.map((restaurant) {
      var score = restaurant.averageRating * 10;
      if (growth.preferredCity.isNotEmpty &&
          restaurant.city.toLowerCase() == growth.preferredCity.toLowerCase()) {
        score += 18;
      }
      if (favoriteIds.contains(restaurant.id)) {
        score += 22;
      }
      if (restaurant.campaigns.isNotEmpty) {
        score += 8;
      }
      if (restaurant.isSponsored) {
        score += 4;
      }
      for (final interest in growth.interests) {
        final normalized = interest.toLowerCase();
        if (restaurant.category.toLowerCase().contains(normalized) ||
            restaurant.description.toLowerCase().contains(normalized)) {
          score += 6;
        }
      }
      return (restaurant: restaurant, score: score);
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));
    return scored.take(4).map((entry) => entry.restaurant).toList();
  }
}

class _GrowthHero extends StatelessWidget {
  const _GrowthHero({
    required this.growth,
    required this.loyalty,
    required this.activeOrders,
    required this.activeReservations,
  });

  final GrowthProfile growth;
  final LoyaltyState loyalty;
  final int activeOrders;
  final int activeReservations;

  @override
  Widget build(BuildContext context) {
    final tier = loyalty.points >= 150
        ? 'VIP'
        : loyalty.points >= 80
            ? 'Gold'
            : loyalty.points >= 40
                ? 'Silver'
                : 'Bronze';
    final claimedCoupons = loyalty.coupons.where((coupon) => coupon.claimed).length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF17140F), Color(0xFF2C2214)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF5B4721)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Guest retention center',
            style: TextStyle(
              color: AppDesignSystem.primary,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            growth.preferredCity.isEmpty
                ? 'Keep orders, coupons, support and reservations in one place.'
                : 'Built around ${growth.preferredCity} preferences and repeat-order behavior.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeroStat(label: 'Tier', value: tier),
              _HeroStat(label: 'Points', value: '${loyalty.points}'),
              _HeroStat(label: 'Claimed', value: '$claimedCoupons'),
              _HeroStat(label: 'Live orders', value: '$activeOrders'),
              _HeroStat(label: 'Reservations', value: '$activeReservations'),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrdersSnapshot extends StatelessWidget {
  const _OrdersSnapshot({required this.orders});

  final List<PaymentRecord> orders;

  @override
  Widget build(BuildContext context) {
    final active = orders.where((order) {
      final status = order.status.toLowerCase();
      return status == 'pending' || status == 'processing' || status == 'on_the_way';
    }).length;
    final completed = orders.where((order) => order.status == 'completed').length;
    final revenue = orders.fold<double>(0, (sum, order) => sum + order.amount);
    final latest = orders.take(3).toList();

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionLabel(
            title: 'Order snapshot',
            subtitle: 'Fast repeat-order loops and visible delivery state help retention.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _CompactStatCard(label: 'All orders', value: '${orders.length}'),
              _CompactStatCard(label: 'Active', value: '$active'),
              _CompactStatCard(label: 'Delivered', value: '$completed'),
              _CompactStatCard(label: 'Spend', value: '${revenue.toStringAsFixed(0)} AZN'),
            ],
          ),
          const SizedBox(height: 14),
          if (latest.isEmpty)
            const _MutedMessage(text: 'No food orders yet.')
          else
            ...latest.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _InfoRow(
                  icon: Icons.local_shipping_outlined,
                  title: order.title,
                  subtitle:
                      '${order.amount.toStringAsFixed(2)} ${order.currency} • ${order.status}',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ServiceHealthPanel extends StatelessWidget {
  const _ServiceHealthPanel({
    required this.tickets,
    required this.reservations,
  });

  final List<SupportTicket> tickets;
  final List<dynamic> reservations;

  @override
  Widget build(BuildContext context) {
    final openTickets = tickets.where((ticket) => ticket.status != 'closed').length;
    final confirmedReservations = reservations.where((reservation) {
      final status = '${reservation.status}'.toLowerCase();
      return status == 'confirmed' || status == 'checked_in';
    }).length;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionLabel(
            title: 'Support & reservations',
            subtitle: 'Guests stick when issues are resolved and table plans stay visible.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _CompactStatCard(label: 'Open tickets', value: '$openTickets'),
              _CompactStatCard(label: 'Reservations', value: '${reservations.length}'),
              _CompactStatCard(label: 'Confirmed', value: '$confirmedReservations'),
            ],
          ),
          const SizedBox(height: 14),
          if (tickets.isNotEmpty)
            _InfoRow(
              icon: Icons.support_agent_outlined,
              title: tickets.first.orderTitle.isEmpty
                  ? 'Latest support request'
                  : tickets.first.orderTitle,
              subtitle: '${tickets.first.type} • ${tickets.first.status}',
            )
          else
            const _MutedMessage(text: 'No support tickets yet.'),
        ],
      ),
    );
  }
}

class _CouponTile extends StatelessWidget {
  const _CouponTile({required this.coupon});

  final LoyaltyCoupon coupon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_offer_outlined, color: AppDesignSystem.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  coupon.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  coupon.claimed
                      ? 'Code: ${coupon.code}'
                      : 'Claim it from Loyalty & Bonus to activate usage.',
                  style: const TextStyle(color: AppDesignSystem.textMuted),
                ),
              ],
            ),
          ),
          if (coupon.claimed)
            IconButton(
              tooltip: 'Copy code',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: coupon.code));
              },
              icon: const Icon(Icons.copy_rounded, color: AppDesignSystem.primary),
            ),
        ],
      ),
    );
  }
}

class _RestaurantSuggestionTile extends StatelessWidget {
  const _RestaurantSuggestionTile({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.storefront_outlined, color: AppDesignSystem.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  restaurant.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${restaurant.city} • ${restaurant.category} • ${restaurant.averageRating.toStringAsFixed(1)}',
                  style: const TextStyle(color: AppDesignSystem.textMuted),
                ),
                if (restaurant.campaigns.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    restaurant.campaigns.first.title,
                    style: const TextStyle(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppDesignSystem.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppDesignSystem.borderSoft),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppDesignSystem.primary),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: const TextStyle(color: AppDesignSystem.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(color: AppDesignSystem.textMuted),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: _InfoRow(
        icon: Icons.info_outline,
        title: title,
        subtitle: subtitle,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppDesignSystem.primary),
        const SizedBox(width: 12),
        Expanded(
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
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: AppDesignSystem.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MutedMessage extends StatelessWidget {
  const _MutedMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(color: AppDesignSystem.textMuted),
    );
  }
}

class _CompactStatCard extends StatelessWidget {
  const _CompactStatCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppDesignSystem.textMuted)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x33F4D28D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFFD6C7A5))),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }
}
