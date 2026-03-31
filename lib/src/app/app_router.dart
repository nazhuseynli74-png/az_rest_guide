import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin.dart';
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
            authenticatedBuilder: _buildRoleHomePage,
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
        path: '/admin',
        builder: (context, state) {
          return AuthGate(
            authenticatedBuilder: (_) => const _AdminRoutePage(),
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

Widget _buildRoleHomePage(BuildContext context) => const _RoleLandingPage();

class _RoleLandingPage extends ConsumerWidget {
  const _RoleLandingPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roleAsync = ref.watch(currentUserRoleProvider);
    return roleAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => const CityListPage(),
      data: (role) {
        switch (role) {
          case AppUserRole.admin:
            return const AdminPanelPage();
          case AppUserRole.owner:
            return const OwnerDashboardPage();
          case AppUserRole.user:
          case AppUserRole.guest:
            return const CityListPage();
        }
      },
    );
  }
}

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
            body: Center(
              child: Text(
                AppLocalizations.of(context)!.translate('restaurantNotFound'),
              ),
            ),
          );
        }
        return RestaurantDetailPage(restaurant: match);
      },
    );
  }
}

class _AdminRoutePage extends ConsumerWidget {
  const _AdminRoutePage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roleAsync = ref.watch(currentUserRoleProvider);
    final loc = AppLocalizations.of(context)!;
    return roleAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            '${loc.translate('errorPrefix')} $error',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (role) {
        if (role == AppUserRole.admin) {
          return const AdminPanelPage();
        }
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: Text(
              loc.translate('adminOnlyPanel'),
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }
}
