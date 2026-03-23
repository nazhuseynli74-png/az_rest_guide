import 'package:flutter/material.dart';

import '../models/restaurant.dart';
import '../theme/app_design_system.dart';
import 'app_network_image.dart';

class RecommendationCard extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;

  const RecommendationCard({
    super.key,
    required this.restaurant,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = restaurant.images.isNotEmpty
        ? restaurant.images.first
        : null;
    return SizedBox(
      width: 210,
      child: SizedBox.expand(
        child: Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imageUrl != null)
                  SizedBox(
                    height: 120,
                    width: double.infinity,
                    child: AppNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 840,
                      errorWidget: Container(
                        color: AppDesignSystem.background,
                        child: const Icon(Icons.broken_image, size: 40),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 120,
                    color: AppDesignSystem.surface,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.restaurant_menu,
                      size: 40,
                      color: AppStatusColors.neutral,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        restaurant.name,
                        style: Theme.of(context).textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        restaurant.category,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppStatusColors.neutral,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 16, color: Colors.amber),
                          const SizedBox(width: 4),
                          Text(
                            restaurant.reviews.isEmpty
                                ? 'Reytinq yoxdur'
                                : restaurant.averageRating.toStringAsFixed(1),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '(${restaurant.reviewCount})',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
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
