import 'package:flutter/material.dart';

import '../../../localization/app_localizations.dart';
import '../../../models/city.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../widgets/app_network_image.dart';

import 'city_restaurants_page.dart';
import 'restaurant_detail_page.dart';

class DiscoveryHomeHero extends StatelessWidget {
  const DiscoveryHomeHero({
    super.key,
    required this.loc,
    required this.searchController,
    required this.isListeningSearch,
    required this.onToggleVoiceSearch,
  });

  final AppLocalizations loc;
  final TextEditingController searchController;
  final bool isListeningSearch;
  final VoidCallback onToggleVoiceSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppDesignSystem.surface, AppDesignSystem.secondary],
          ),
          borderRadius: BorderRadius.circular(38),
          border: Border.all(color: AppDesignSystem.borderSoft),
          boxShadow: const [
            BoxShadow(
              color: AppDesignSystem.shadowLight,
              blurRadius: 28,
              offset: Offset(0, 16),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: GridView.builder(
                      padding: const EdgeInsets.all(8),
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 6,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                      itemCount: 36,
                      itemBuilder: (context, index) => const DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppDesignSystem.dotOverlay,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Garcon',
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(
                                color: AppDesignSystem.primary,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'A fine dining experience where you feel at home',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                                height: 1.35,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                loc.translate('cityIntroBody'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppDesignSystem.textSoft,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: searchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: loc.translate('citiesSearchHint'),
                  filled: true,
                  fillColor: AppDesignSystem.surface,
                  prefixIcon: const Icon(Icons.search, color: Color(0xFFE0B84F)),
                  suffixIcon: IconButton(
                    tooltip: isListeningSearch
                        ? loc.translate('voiceSearchStopped')
                        : loc.translate('voiceSearchListening'),
                    onPressed: onToggleVoiceSearch,
                    icon: Icon(
                      isListeningSearch ? Icons.mic : Icons.mic_none,
                      color: isListeningSearch
                          ? AppDesignSystem.primary
                          : const Color(0xFFE2D7BA),
                    ),
                  ),
                  hintStyle: const TextStyle(
                    color: AppDesignSystem.textMuted,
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

class DiscoveryVoiceStatusBanner extends StatelessWidget {
  const DiscoveryVoiceStatusBanner({
    super.key,
    required this.isListeningSearch,
    required this.voiceStatusMessage,
    required this.loc,
  });

  final bool isListeningSearch;
  final String? voiceStatusMessage;
  final AppLocalizations loc;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Row(
        children: [
          Icon(
            isListeningSearch ? Icons.graphic_eq : Icons.info_outline,
            size: 18,
            color: isListeningSearch
                ? const Color(0xFFE0B84F)
                : const Color(0xFFE2D7BA),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              voiceStatusMessage ?? loc.translate('voiceSearchListening'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isListeningSearch
                    ? const Color(0xFFE0B84F)
                    : const Color(0xFFE2D7BA),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DiscoveryIntroCard extends StatelessWidget {
  const DiscoveryIntroCard({
    super.key,
    required this.loc,
    required this.onAddRestaurant,
  });

  final AppLocalizations loc;
  final VoidCallback onAddRestaurant;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppDesignSystem.surface, AppDesignSystem.surfaceMuted],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppDesignSystem.borderSoft),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppDesignSystem.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.public, color: AppDesignSystem.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('cityIntroTitle'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    loc.translate('cityIntroBody'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppDesignSystem.textSoft,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: onAddRestaurant,
              child: Text(loc.translate('ownerLabel')),
            ),
          ],
        ),
      ),
    );
  }
}

class DiscoveryNearbySection extends StatelessWidget {
  const DiscoveryNearbySection({
    super.key,
    required this.restaurants,
    required this.distanceFor,
    required this.formatDistance,
    required this.onTapRestaurant,
  });

  final List<Restaurant> restaurants;
  final double? Function(Restaurant restaurant) distanceFor;
  final String Function(double meters) formatDistance;
  final ValueChanged<Restaurant> onTapRestaurant;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (restaurants.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.small),
        child: Text(
          loc.translate('nearbyListEmpty'),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: const Color(0xFFD1C19B)),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.translate('nearbyListTitle'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.small),
          Column(
            children: restaurants.map((restaurant) {
              final distance = distanceFor(restaurant);
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(restaurant.name),
                subtitle: Text(
                  distance != null
                      ? formatDistance(distance)
                      : loc.translate('mapNoCoordinates'),
                ),
                onTap: () => onTapRestaurant(restaurant),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class DiscoveryAiSection extends StatelessWidget {
  const DiscoveryAiSection({
    super.key,
    required this.restaurants,
  });

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Text(
            loc.translate('aiRecommendationTitle'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Text(
            loc.translate('aiRecommendationSubtitle'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            itemCount: restaurants.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: AppSpacing.small),
            itemBuilder: (_, index) {
              final restaurant = restaurants[index];
              return RestaurantHighlightCardModern(
                key: ValueKey('ai-${restaurant.id}'),
                restaurant: restaurant,
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.large),
      ],
    );
  }
}

class DiscoveryTopTenSection extends StatelessWidget {
  const DiscoveryTopTenSection({
    super.key,
    required this.restaurants,
  });

  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            loc.translate('topTenTitle'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.small),
          Card(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: restaurants.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, indent: AppSpacing.medium),
              itemBuilder: (_, index) {
                final restaurant = restaurants[index];
                final rank = index + 1;
                return ListTile(
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppStatusColors.accent.withValues(
                      alpha: 0.15,
                    ),
                    child: Text(
                      '$rank',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  title: Text(restaurant.name),
                  subtitle: Text(
                    restaurant.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        restaurant.reviews.isEmpty
                            ? loc.translate('ratingNone')
                            : restaurant.averageRating.toStringAsFixed(1),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            RestaurantDetailPage(restaurant: restaurant),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.large),
        ],
      ),
    );
  }
}

class DiscoveryRestaurantSection extends StatelessWidget {
  const DiscoveryRestaurantSection({
    super.key,
    required this.titleKey,
    required this.emoji,
    required this.restaurants,
  });

  final String titleKey;
  final String emoji;
  final List<Restaurant> restaurants;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Text(
            '$emoji ${loc.translate(titleKey)}',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            itemCount: restaurants.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: AppSpacing.small),
            itemBuilder: (_, index) => RestaurantHighlightCardModern(
              key: ValueKey(restaurants[index].id),
              restaurant: restaurants[index],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
      ],
    );
  }
}

class CityCard extends StatelessWidget {
  const CityCard({
    super.key,
    required this.city,
    required this.restaurantCount,
    required this.onAddRestaurant,
  });

  final City city;
  final int restaurantCount;
  final VoidCallback onAddRestaurant;

  void _openRestaurants(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CityRestaurantsPage(city: city)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.small,
      ),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        expandedAlignment: Alignment.centerLeft,
        title: Text(
          city.name,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              loc.translate(
                'districtCount',
                args: {'count': city.districts.length.toString()},
              ),
            ),
            const SizedBox(height: 2),
            Text(
              restaurantCount > 0
                  ? loc.translate(
                      'cityRestaurantCount',
                      args: {'count': restaurantCount.toString()},
                    )
                  : loc.translate('cityNoRestaurants'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        childrenPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 12,
        ),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: city.districts
                .map(
                  (district) => Chip(
                    backgroundColor: AppDesignSystem.surfaceMuted,
                    side: BorderSide.none,
                    label: Text(district),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: AppSpacing.small,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _openRestaurants(context),
                  icon: const Icon(Icons.restaurant),
                  label: Text(loc.translate('viewRestaurants')),
                ),
                FilledButton.icon(
                  onPressed: onAddRestaurant,
                  icon: const Icon(Icons.add_business_outlined),
                  label: Text(loc.translate('ownerLabel')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RestaurantHighlightCardModern extends StatelessWidget {
  const RestaurantHighlightCardModern({
    super.key,
    required this.restaurant,
  });

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ratingLabel = restaurant.reviews.isEmpty
        ? 'New'
        : restaurant.averageRating.toStringAsFixed(1);
    final reviewLabel =
        '${restaurant.reviewCount} ${loc.translate('reviewsSection').toLowerCase()}';
    final cover = restaurant.images.isNotEmpty ? restaurant.images.first : null;

    return SizedBox(
      width: 232,
      child: SizedBox.expand(
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF171513),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFF5E4B29)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 20,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => RestaurantDetailPage(restaurant: restaurant),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      height: 98,
                      width: double.infinity,
                      child: cover != null
                          ? AppNetworkImage(
                              imageUrl: cover,
                              fit: BoxFit.cover,
                              memCacheWidth: 900,
                              errorWidget: Container(
                                color: const Color(0xFF23201C),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.restaurant_menu,
                                  color: Color(0xFFF39A17),
                                ),
                              ),
                            )
                          : Container(
                              color: const Color(0xFF23201C),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.restaurant_menu,
                                color: Color(0xFFF39A17),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (restaurant.isSponsored)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: _HighlightPill(
                                  label: restaurant.sponsorshipLabel.isNotEmpty
                                      ? restaurant.sponsorshipLabel
                                      : 'Sponsored',
                                  highlighted: true,
                                ),
                              ),
                            Text(
                              restaurant.name,
                              style: Theme.of(
                                context,
                              ).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFF7EBCB),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF39A17),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          ratingLabel,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: const Color(0xFF141A2F),
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${restaurant.city} | ${restaurant.district}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFD1C19B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HighlightPill(label: restaurant.category),
                      _HighlightPill(label: reviewLabel),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HighlightPill extends StatelessWidget {
  const _HighlightPill({required this.label, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: highlighted ? const Color(0xFF342810) : const Color(0xFF232A45),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: highlighted
              ? AppDesignSystem.primary
              : const Color(0xFFD7DBF0),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
