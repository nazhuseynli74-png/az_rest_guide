import 'package:flutter/material.dart';

import 'package:az_rest_guide/src/data/ai_recommendation_service.dart';
import 'package:az_rest_guide/src/models/restaurant.dart';
import 'package:az_rest_guide/src/theme/app_design_system.dart';
import 'package:az_rest_guide/src/widgets/app_network_image.dart';

import 'city_list_widgets.dart';

class HomeRestaurantCarouselSection extends StatelessWidget {
  const HomeRestaurantCarouselSection({
    super.key,
    required this.title,
    required this.eyebrow,
    this.subtitle,
    required this.restaurants,
    required this.onTapRestaurant,
    this.bottomSpacing = AppSpacing.medium,
  });

  final String title;
  final String eyebrow;
  final String? subtitle;
  final List<Restaurant> restaurants;
  final ValueChanged<Restaurant> onTapRestaurant;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: CityListSectionHeader(
            eyebrow: eyebrow,
            title: title,
            subtitle: subtitle,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 330,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            itemCount: restaurants.length,
            separatorBuilder: (context, _) => const SizedBox(width: AppSpacing.small),
            itemBuilder: (_, index) {
              final restaurant = restaurants[index];
              return HomeRestaurantHighlightCard(
                key: ValueKey(restaurant.id),
                restaurant: restaurant,
                showTrendBadge: index < 3,
                onTap: () => onTapRestaurant(restaurant),
              );
            },
          ),
        ),
        SizedBox(height: bottomSpacing),
      ],
    );
  }
}

class HomeRecommendationCarouselSection extends StatelessWidget {
  const HomeRecommendationCarouselSection({
    super.key,
    required this.title,
    required this.eyebrow,
    this.subtitle,
    required this.recommendations,
    required this.onTapRestaurant,
    this.bottomSpacing = AppSpacing.medium,
  });

  final String title;
  final String eyebrow;
  final String? subtitle;
  final List<RecommendedRestaurant> recommendations;
  final ValueChanged<Restaurant> onTapRestaurant;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: CityListSectionHeader(
            eyebrow: eyebrow,
            title: title,
            subtitle: subtitle,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 338,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            itemCount: recommendations.length,
            separatorBuilder: (context, _) => const SizedBox(width: AppSpacing.small),
            itemBuilder: (_, index) {
              final entry = recommendations[index];
              return HomeRestaurantHighlightCard(
                key: ValueKey(entry.restaurant.id),
                restaurant: entry.restaurant,
                whyReasons: entry.reasons,
                showTrendBadge: index < 3,
                onTap: () => onTapRestaurant(entry.restaurant),
              );
            },
          ),
        ),
        SizedBox(height: bottomSpacing),
      ],
    );
  }
}

class HomeTrendingReelsSection extends StatelessWidget {
  const HomeTrendingReelsSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.restaurants,
    required this.onTapRestaurant,
    this.bottomSpacing = AppSpacing.large,
  });

  final String title;
  final String subtitle;
  final List<Restaurant> restaurants;
  final ValueChanged<Restaurant> onTapRestaurant;
  final double bottomSpacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: CityListSectionHeader(
            eyebrow: 'Reels',
            title: title,
            subtitle: subtitle,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        SizedBox(
          height: 348,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            itemCount: restaurants.length,
            separatorBuilder: (context, _) => const SizedBox(width: AppSpacing.small),
            itemBuilder: (_, index) {
              final restaurant = restaurants[index];
              return _HomeTrendingReelCard(
                key: ValueKey('reel-${restaurant.id}'),
                restaurant: restaurant,
                onTap: () => onTapRestaurant(restaurant),
              );
            },
          ),
        ),
        SizedBox(height: bottomSpacing),
      ],
    );
  }
}

class HomeTopTenSection extends StatelessWidget {
  const HomeTopTenSection({
    super.key,
    required this.title,
    required this.emptyRatingLabel,
    required this.restaurants,
    required this.onTapRestaurant,
  });

  final String title;
  final String emptyRatingLabel;
  final List<Restaurant> restaurants;
  final ValueChanged<Restaurant> onTapRestaurant;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CityListSectionHeader(
            eyebrow: 'Signature',
            title: title,
          ),
          const SizedBox(height: AppSpacing.small),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: restaurants.length.clamp(0, 4),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.12,
            ),
            itemBuilder: (_, index) {
              final restaurant = restaurants[index];
              final imageUrl = restaurant.images.isNotEmpty ? restaurant.images.first : '';
              return InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => onTapRestaurant(restaurant),
                child: Ink(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFF262626)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: imageUrl.isEmpty
                                ? Container(
                                    color: const Color(0xFF242424),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.restaurant_rounded,
                                      color: Color(0xFFFFB800),
                                    ),
                                  )
                                : AppNetworkImage(
                                    imageUrl: imageUrl,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 720,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          restaurant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          restaurant.reviews.isEmpty
                              ? '$emptyRatingLabel • ${restaurant.city}'
                              : '${restaurant.averageRating.toStringAsFixed(1)} • ${restaurant.city}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFB8B8B8),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF232323),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            restaurant.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFEAEAEA),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.large),
        ],
      ),
    );
  }
}

class HomeRestaurantHighlightCard extends StatelessWidget {
  const HomeRestaurantHighlightCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    this.whyReasons = const <String>[],
    this.showTrendBadge = false,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;
  final List<String> whyReasons;
  final bool showTrendBadge;

  @override
  Widget build(BuildContext context) {
    final imageUrl = restaurant.images.isNotEmpty ? restaurant.images.first : '';
    final ratingLabel = restaurant.reviews.isEmpty
        ? 'New'
        : restaurant.averageRating.toStringAsFixed(1);
    return SizedBox(
      width: 232,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF262626)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 132,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: AppNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          memCacheWidth: 720,
                          errorWidget: Container(color: const Color(0xFF232323)),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Color(0xB8000000),
                              Color(0x33000000),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      if (showTrendBadge)
                        Positioned(
                          left: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.68),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: const Color(0xFF2B2B2B)),
                            ),
                            child: const Text(
                              'Trendde',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        right: 10,
                        top: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFF2B2B2B)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star_rounded, size: 14, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                ratingLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  restaurant.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$ratingLabel • ${restaurant.city} • ${restaurant.priceRange}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFB8B8B8),
                  ),
                ),
                const SizedBox(height: 8),
                if (whyReasons.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF232323),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      whyReasons.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFEAEAEA),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF232323),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      restaurant.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFEAEAEA),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB800),
                      foregroundColor: const Color(0xFF111111),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Book Now',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeTrendingReelCard extends StatelessWidget {
  const _HomeTrendingReelCard({
    super.key,
    required this.restaurant,
    required this.onTap,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;

  bool get _hasSocialVideo {
    final website = restaurant.website.toLowerCase();
    final instagram = restaurant.instagram.toLowerCase();
    return website.contains('video') ||
        website.contains('reel') ||
        website.contains('shorts') ||
        website.contains('youtube') ||
        instagram.contains('reel') ||
        instagram.contains('instagram') ||
        instagram.contains('tiktok');
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = restaurant.images.isNotEmpty ? restaurant.images.first : '';
    final moodLabel = _hasSocialVideo ? 'Watch vibe' : 'Photo story';
    final statLabel = restaurant.hasLiveMusic
        ? 'Live tonight'
        : restaurant.campaigns.isNotEmpty
            ? 'Offer on now'
            : '${restaurant.reviewCount} reviews';

    return SizedBox(
      width: 230,
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF171717), Color(0xFF0E0E0F)],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFF5E4B29)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 22,
                offset: Offset(0, 14),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (imageUrl.isNotEmpty)
                          AppNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 900,
                            errorWidget: Container(color: const Color(0xFF221D18)),
                          )
                        else
                          Container(
                            color: const Color(0xFF221D18),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.photo_library_outlined,
                              color: Color(0xFFE0B84F),
                              size: 40,
                            ),
                          ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.68),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0B84F),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Trending',
                              style: TextStyle(
                                color: Color(0xFF151515),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              restaurant.reviews.isEmpty
                                  ? 'New'
                                  : restaurant.averageRating.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Color(0xFF151515),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const Center(
                          child: Icon(
                            Icons.play_circle_fill_rounded,
                            color: Colors.white,
                            size: 56,
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                restaurant.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${restaurant.city} â€¢ ${restaurant.category}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFFF0E2C0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFB800),
                    foregroundColor: const Color(0xFF111111),
                    elevation: 0,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    restaurant.hasLiveMusic ? 'Watch Now' : moodLabel,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
