import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth.dart';
import '../features/discovery/presentation/city_list_page.dart';
import '../features/discovery/presentation/restaurant_detail_page.dart';
import '../features/discovery/presentation/shared_saved_list_page.dart';
import '../features/discovery/presentation/shared_top_list_page.dart';
import '../localization/app_localizations.dart';
import '../models/restaurant.dart';
import 'app_providers.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) {
          return AuthGate(
            authenticatedBuilder: _buildHomePage,
          );
        },
      ),
      GoRoute(
        path: '/r/:restaurantId',
        builder: (context, state) {
          final restaurantId = state.pathParameters['restaurantId'] ?? '';
          return AuthGate(
            authenticatedBuilder: (_) =>
                _RestaurantRoutePage(restaurantId: restaurantId),
          );
        },
      ),
      GoRoute(
        path: '/top',
        builder: (context, state) {
          final city = state.uri.queryParameters['city'] ?? 'all';
          return AuthGate(
            authenticatedBuilder: (_) => SharedTopListPage(city: city),
          );
        },
      ),
      GoRoute(
        path: '/l/:listId',
        builder: (context, state) {
          final listId = state.pathParameters['listId'] ?? '';
          return AuthGate(
            authenticatedBuilder: (_) => SharedSavedListPage(listId: listId),
          );
        },
      ),
    ],
  );
});

Widget _buildHomePage(BuildContext context) => const CityListPage();

class _RestaurantRoutePage extends ConsumerWidget {
  const _RestaurantRoutePage({
    required this.restaurantId,
  });

  final String restaurantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantsAsync = ref.watch(restaurantsProvider);
    return restaurantsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            '${AppLocalizations.of(context)!.translate('errorPrefix')} $error',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (restaurants) {
        Restaurant? match;
        for (final restaurant in restaurants) {
          if (restaurant.id == restaurantId) {
            match = restaurant;
            break;
          }
        }
        if (match == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(
              child: Text('Restoran tapilmadi.'),
            ),
          );
        }
        return RestaurantDetailPage(restaurant: match);
      },
    );
  }
}
