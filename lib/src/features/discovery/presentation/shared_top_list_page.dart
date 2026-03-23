import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../widgets/premium_ui.dart';
import 'restaurant_detail_page.dart';

class SharedTopListPage extends ConsumerWidget {
  const SharedTopListPage({
    super.key,
    required this.city,
  });

  final String city;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantsAsync = ref.watch(restaurantsProvider);
    return Scaffold(
      backgroundColor: AppDesignSystem.scaffoldDark,
      appBar: AppBar(
        title: Text(
          city == 'all' ? 'Garcon Top List' : '$city üçün top list',
        ),
      ),
      body: PremiumScaffoldBackground(
        padding: const EdgeInsets.all(16),
        child: restaurantsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Text(
              error.toString(),
              style: const TextStyle(color: Colors.white),
            ),
          ),
          data: (restaurants) {
            final list = _topRestaurants(restaurants, city: city);
            if (list.isEmpty) {
              return const Center(
                child: Text(
                  'Bu siyahı üçün restoran tapılmadı.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }
            return ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final restaurant = list[index];
                return PremiumPanel(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppDesignSystem.primary,
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: AppDesignSystem.surface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      restaurant.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${restaurant.city} • ${restaurant.category}',
                      style: const TextStyle(color: AppDesignSystem.textMuted),
                    ),
                    trailing: Text(
                      restaurant.averageRating.toStringAsFixed(1),
                      style: const TextStyle(
                        color: AppDesignSystem.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RestaurantDetailPage(
                            restaurant: restaurant,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

List<Restaurant> _topRestaurants(
  List<Restaurant> restaurants, {
  required String city,
}) {
  final filtered = city == 'all'
      ? restaurants
      : restaurants.where((restaurant) => restaurant.city == city).toList();
  final copy = List<Restaurant>.from(filtered);
  copy.sort((a, b) {
    final ratingCompare = b.averageRating.compareTo(a.averageRating);
    if (ratingCompare != 0) return ratingCompare;
    return b.reviewCount.compareTo(a.reviewCount);
  });
  return copy.take(10).toList();
}

