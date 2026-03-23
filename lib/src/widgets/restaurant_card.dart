import 'package:flutter/material.dart';
import 'package:like_button/like_button.dart';

import '../localization/app_localizations.dart';
import '../models/restaurant.dart';
import '../theme/app_design_system.dart';
import 'app_network_image.dart';

class RestaurantCard extends StatelessWidget {
  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    required this.onFavoriteTapped,
    required this.isFavorite,
    this.onDoubleTap,
    this.distanceLabel,
  });

  final Restaurant restaurant;
  final VoidCallback onTap;
  final VoidCallback onFavoriteTapped;
  final bool isFavorite;
  final VoidCallback? onDoubleTap;
  final String? distanceLabel;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final cover = restaurant.images.isNotEmpty ? restaurant.images.first : null;
    final ratingText = restaurant.reviews.isEmpty
        ? loc.translate('ratingNone')
        : restaurant.averageRating.toStringAsFixed(1);

    return Semantics(
      button: true,
      label:
          '${restaurant.name}, ${restaurant.category}, ${restaurant.isOpen ? 'open now' : 'closed'}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF141A2F), AppDesignSystem.surface],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppDesignSystem.borderSoft),
          boxShadow: const [
            BoxShadow(
              color: AppDesignSystem.shadowSoft,
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          onDoubleTap: onDoubleTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        width: 108,
                        height: 122,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (cover != null)
                              AppNetworkImage(
                                imageUrl: cover,
                                fit: BoxFit.cover,
                                memCacheWidth: 432,
                                errorWidget: _imageFallback(),
                              )
                            else
                              _imageFallback(),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    AppDesignSystem.overlayStrong,
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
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
                                    if (restaurant.isSponsored)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 6),
                                        child: _miniChip(
                                          context,
                                          restaurant.sponsorshipLabel.isNotEmpty
                                              ? restaurant.sponsorshipLabel
                                              : 'Featured',
                                          highlight: true,
                                        ),
                                      ),
                                    Text(
                                      restaurant.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              _ratingBadge(ratingText),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            restaurant.category,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppDesignSystem.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            restaurant.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppDesignSystem.textMuted,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _miniChip(
                                context,
                                restaurant.isOpen ? 'Open now' : 'Closed',
                              ),
                              _miniChip(context, restaurant.environment),
                              _miniChip(context, restaurant.priceRange),
                              if (distanceLabel != null)
                                _miniChip(context, distanceLabel!),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onTap,
                        icon: const Icon(Icons.arrow_outward, size: 18),
                        label: const Text('Open'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppDesignSystem.surfaceMuted,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: AppDesignSystem.borderSoft),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    LikeButton(
                      isLiked: isFavorite,
                      size: 28,
                      circleColor: const CircleColor(
                        start: Color(0xFF7BC39A),
                        end: Color(0xFF3E9A6F),
                      ),
                      bubblesColor: const BubblesColor(
                        dotPrimaryColor: Color(0xFF4EA477),
                        dotSecondaryColor: Color(0xFFCFE9DA),
                      ),
                      likeBuilder: (liked) => Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: liked
                              ? AppDesignSystem.primary.withValues(alpha: 0.14)
                              : AppDesignSystem.surfaceMuted,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: liked
                                ? AppDesignSystem.primary
                                : AppDesignSystem.borderSoft,
                          ),
                        ),
                        child: Icon(
                          liked ? Icons.favorite : Icons.favorite_border,
                          color: liked ? AppDesignSystem.primary : Colors.white,
                        ),
                      ),
                      countBuilder: (count, isLiked, text) => const SizedBox.shrink(),
                      onTap: (liked) async {
                        onFavoriteTapped();
                        return !liked;
                      },
                    ),
                  ],
                ),
                if (restaurant.campaigns.isNotEmpty || restaurant.hasLiveMusic) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (restaurant.hasLiveMusic)
                        _pill(context, Icons.music_note, loc.translate('filterMusic')),
                      ...restaurant.campaigns.take(2).map(
                        (campaign) => _pill(
                          context,
                          Icons.local_offer_outlined,
                          campaign.title,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: AppDesignSystem.surfaceMuted,
      alignment: Alignment.center,
      child: const Icon(Icons.restaurant_menu, color: AppDesignSystem.primary),
    );
  }

  Widget _ratingBadge(String text) {
    return Container(
      width: 46,
      height: 46,
      decoration: const BoxDecoration(
        color: AppDesignSystem.primary,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(
          color: AppDesignSystem.surface,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _miniChip(BuildContext context, String text, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: highlight
            ? AppDesignSystem.primary.withValues(alpha: 0.14)
            : AppDesignSystem.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlight ? AppDesignSystem.primary : AppDesignSystem.borderSoft,
        ),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: highlight ? AppDesignSystem.primary : AppDesignSystem.textSoft,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _pill(BuildContext context, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppDesignSystem.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppDesignSystem.primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppDesignSystem.textSoft,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
