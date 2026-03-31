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
          height: 292,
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
          height: 320,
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
          height: 332,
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
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF171717), Color(0xFF111111)],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFF5E4B29)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 18,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: restaurants.length,
              separatorBuilder: (context, index) => const Divider(
                height: 1,
                indent: AppSpacing.medium,
                endIndent: AppSpacing.medium,
                color: Color(0x335E4B29),
              ),
              itemBuilder: (_, index) {
                final restaurant = restaurants[index];
                final rank = index + 1;
                return ListTile(
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFFE0B84F),
                    child: Text(
                      '$rank',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF111111),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Text(
                    restaurant.name,
                    style: const TextStyle(
                      color: Color(0xFFF7EBCB),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    restaurant.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFD1C19B)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, color: Color(0xFFE0B84F), size: 18),
                      const SizedBox(width: 4),
                      Text(
                        restaurant.reviews.isEmpty
                            ? emptyRatingLabel
                            : restaurant.averageRating.toStringAsFixed(1),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFF7EBCB),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  onTap: () => onTapRestaurant(restaurant),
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

class HomeRestaurantHighlightCard extends StatelessWidget {
  const HomeRestaurantHighlightCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    this.whyReasons = const <String>[],
  });

  final Restaurant restaurant;
  final VoidCallback onTap;
  final List<String> whyReasons;

  @override
  Widget build(BuildContext context) {
    final imageUrl = restaurant.images.isNotEmpty ? restaurant.images.first : '';
    final ratingLabel = restaurant.reviews.isEmpty
        ? 'New'
        : restaurant.averageRating.toStringAsFixed(1);
    final isTrending = restaurant.reviewCount >= 8 || restaurant.campaigns.isNotEmpty;
    final caption = restaurant.isSponsored
        ? (restaurant.sponsorshipLabel.isNotEmpty
            ? restaurant.sponsorshipLabel
            : 'Sponsored pick')
        : '${restaurant.reviewCount} reviews';
    return SizedBox(
      width: 250,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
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
                blurRadius: 20,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 168,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: AppNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: Container(color: const Color(0xFF23201C)),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Color(0xEF111111),
                              Color(0x88111111),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0B84F),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              restaurant.city,
                              style: const TextStyle(
                                color: Color(0xFF151515),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isTrending) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF9E3A2A),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Trenddə',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                          ],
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, size: 14, color: Color(0xFF151515)),
                            const SizedBox(width: 4),
                            Text(
                              ratingLabel,
                              style: const TextStyle(
                                color: Color(0xFF151515),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  restaurant.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFFF7EBCB),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${restaurant.category} • ${restaurant.priceRange}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFD1C19B),
                  ),
                ),
                const Spacer(),
                if (whyReasons.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: whyReasons
                        .take(2)
                        .map(
                          (reason) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF23201C),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: const Color(0x335E4B29)),
                            ),
                            child: Text(
                              reason,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: const Color(0xFFF1E6C8),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141414),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0x335E4B29)),
                        ),
                        child: Text(
                          caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: const Color(0xFFF7EBCB),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0B84F),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.arrow_outward_rounded,
                        color: Color(0xFF151515),
                        size: 20,
                      ),
                    ),
                  ],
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
                                '${restaurant.city} • ${restaurant.category}',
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF141414),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0x335E4B29)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              moodLabel,
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: const Color(0xFFE0B84F),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              statLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: const Color(0xFFD9CBAA),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0B84F),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.arrow_outward_rounded,
                          color: Color(0xFF151515),
                          size: 18,
                        ),
                      ),
                    ],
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
