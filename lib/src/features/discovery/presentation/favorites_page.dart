import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:like_button/like_button.dart';

import '../../../app/app_providers.dart';
import '../../../data/saved_lists_store.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/analytics_event.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/share_links.dart';
import 'restaurant_detail_page.dart';
import 'shared_saved_list_page.dart';

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});

  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  Future<void> _createSavedList() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final created = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yeni siyahi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Siyahi adi',
                hintText: 'Top 5 pizza places I tried in Baku',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Qisa tesvir',
                hintText: 'Niye bu mekanlari secdiyini yaz, paylasimda gorunsun.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Bagla'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(
              context,
            ).pop((nameController.text, descriptionController.text)),
            child: const Text('Yarat'),
          ),
        ],
      ),
    );
    nameController.dispose();
    descriptionController.dispose();
    if (created == null || created.$1.trim().isEmpty) return;
    await ref.read(
      savedListsStoreProvider,
    ).createList(created.$1, description: created.$2);
    ref.invalidate(savedRestaurantListsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${created.$1.trim()}" siyahisi yaradildi.')),
    );
  }

  Future<void> _toggleFavorite(Restaurant restaurant) async {
    final favorites = ref.read(favoritesControllerProvider).valueOrNull ?? {};
    final wasFavorite = favorites.contains(restaurant.id);
    await ref.read(favoritesControllerProvider.notifier).toggle(restaurant.id);
    if (!wasFavorite) {
      await ref.read(loyaltyStoreProvider).award(
        action: 'Favorit elave edildi',
        points: 5,
      );
    }
    if (mounted) {
      final loc = AppLocalizations.of(context)!;
      final messageKey =
          wasFavorite ? 'favoriteActionRemoved' : 'favoriteActionAdded';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            loc.translate(messageKey, args: {'name': restaurant.name}),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
    await ref.read(analyticsStoreProvider).log(
      AnalyticsEvent(
        type: 'favorite',
        detail:
            'restaurant:${restaurant.id} name:${Uri.encodeComponent(restaurant.name)} action:toggle',
        createdAt: DateTime.now(),
      ),
    );
  }

  void _openRestaurant(Restaurant restaurant) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RestaurantDetailPage(restaurant: restaurant),
      ),
    );
  }

  Future<void> _addRestaurantToList({
    required Restaurant restaurant,
    required String listId,
    required List<SavedRestaurantList> lists,
  }) async {
    await ref.read(savedListsStoreProvider).toggleRestaurant(
          listId: listId,
          restaurantId: restaurant.id,
        );
    ref.invalidate(savedRestaurantListsProvider);
    if (!mounted) return;
    final selectedList = lists.firstWhere((item) => item.id == listId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${restaurant.name} "${selectedList.name}" siyahisina elave olundu.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final restaurantsAsync = ref.watch(restaurantsProvider);
    final favoritesAsync = ref.watch(favoritesControllerProvider);
    final savedListsAsync = ref.watch(savedRestaurantListsProvider);
    final favoritesSet = favoritesAsync.valueOrNull ?? const <String>{};

    return Scaffold(
      backgroundColor: const Color(0xFF12110F),
      appBar: AppBar(
        title: Text(loc.translate('favoritesPageTitle')),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppDesignSystem.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppDesignSystem.primary.withValues(alpha: 0.28),
                  ),
                ),
                child: Text(
                  '${favoritesSet.length}',
                  style: const TextStyle(
                    color: AppDesignSystem.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: restaurantsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Xeta: $error')),
        data: (restaurants) {
          final favorites = restaurants
              .where((restaurant) => favoritesSet.contains(restaurant.id))
              .toList();
          if (favorites.isEmpty) {
            return Center(
              child: Text(
                loc.translate('favoritesEmpty'),
                style: const TextStyle(color: Colors.white),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: favorites.length + 1,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == 0) {
                return savedListsAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (lists) => _SavedListsPanel(
                    lists: lists,
                    restaurants: favorites,
                    onCreateList: _createSavedList,
                  ),
                );
              }

              final restaurant = favorites[index - 1];
              return Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF171513),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFF5E4B29)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 22,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  title: Text(
                    restaurant.name,
                    style: const TextStyle(
                      color: Color(0xFFF7EBCB),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 6),
                      Text(
                        restaurant.category,
                        style: const TextStyle(color: Color(0xFFD1C19B)),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppDesignSystem.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Saved',
                          style: TextStyle(
                            color: AppDesignSystem.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  trailing: savedListsAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (lists) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PopupMenuButton<String>(
                          color: const Color(0xFF171513),
                          icon: const Icon(
                            Icons.playlist_add_outlined,
                            color: AppDesignSystem.primary,
                          ),
                          onSelected: (value) async {
                            if (value == 'create') {
                              await _createSavedList();
                              return;
                            }
                            await _addRestaurantToList(
                              restaurant: restaurant,
                              listId: value,
                              lists: lists,
                            );
                          },
                          itemBuilder: (context) => [
                            ...lists.map(
                              (list) => PopupMenuItem<String>(
                                value: list.id,
                                child: Text(list.name),
                              ),
                            ),
                            const PopupMenuDivider(),
                            const PopupMenuItem<String>(
                              value: 'create',
                              child: Text('Yeni siyahi yarat'),
                            ),
                          ],
                        ),
                        LikeButton(
                          isLiked: true,
                          size: 28,
                          circleColor: CircleColor(
                            start: const Color(0xFFFFC15B),
                            end: AppDesignSystem.primary,
                          ),
                          bubblesColor: BubblesColor(
                            dotPrimaryColor: AppDesignSystem.primary,
                            dotSecondaryColor: const Color(0xFFFFD89A),
                          ),
                          likeBuilder: (liked) => Icon(
                            liked ? Icons.favorite : Icons.favorite_border,
                            color: liked
                                ? AppDesignSystem.primary
                                : Colors.white54,
                          ),
                          countBuilder: (count, liked, text) => Text(
                            liked ? '1' : '0',
                            style: TextStyle(
                              color: liked
                                  ? AppDesignSystem.primary
                                  : Colors.white54,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: (_) async {
                            await _toggleFavorite(restaurant);
                            return false;
                          },
                        ),
                      ],
                    ),
                  ),
                  onTap: () => _openRestaurant(restaurant),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SavedListsPanel extends ConsumerWidget {
  const _SavedListsPanel({
    required this.lists,
    required this.restaurants,
    required this.onCreateList,
  });

  final List<SavedRestaurantList> lists;
  final List<Restaurant> restaurants;
  final VoidCallback onCreateList;

  List<Restaurant> _restaurantsForList(SavedRestaurantList list) {
    return restaurants
        .where((restaurant) => list.restaurantIds.contains(restaurant.id))
        .toList();
  }

  Future<void> _copyListShare(
    BuildContext context,
    WidgetRef ref,
    SavedRestaurantList list,
  ) async {
    final items = _restaurantsForList(list);
    final picks = items.take(5).toList();
    final lines = <String>[
      list.name,
      if (list.description.isNotEmpty) list.description,
      ShareLinks.savedList(list.id),
      if (picks.isNotEmpty) '',
      ...picks.asMap().entries.map(
            (entry) =>
                '${entry.key + 1}. ${entry.value.name} | ${entry.value.city} | ${entry.value.category}',
          ),
    ];
    await Clipboard.setData(
      ClipboardData(text: lines.join('\n')),
    );
    await ref.read(growthStoreProvider).trackShare(shareType: 'Saved list');
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${list.name}" siyahisinin linki kopyalandi.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF191613), Color(0xFF12110F)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF5E4B29)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Saved lists',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFFF7EBCB),
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: onCreateList,
                icon: const Icon(Icons.add),
                label: const Text('Yeni siyahi'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Favorileri ayri kolleksiyalar kimi yig ve paylas.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFFD1C19B),
                ),
          ),
          const SizedBox(height: 14),
          if (lists.isEmpty)
            const Text(
              'Hele sexsi siyahi yoxdur.',
              style: TextStyle(color: Color(0xFFD1C19B)),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: lists.map((list) {
                final items = _restaurantsForList(list);
                final count = items.length;
                return Container(
                  width: 220,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF5E4B29)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              list.name,
                              style: const TextStyle(
                                color: Color(0xFFF7EBCB),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _copyListShare(context, ref, list),
                            icon: const Icon(
                              Icons.ios_share_outlined,
                              color: AppDesignSystem.primary,
                              size: 18,
                            ),
                            tooltip: 'Linki kopyala',
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$count restoran',
                        style: const TextStyle(color: Color(0xFFE0B84F)),
                      ),
                      if (list.description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          list.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD1C19B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        ShareLinks.savedList(list.id),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFD1C19B),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        SharedSavedListPage(listId: list.id),
                                  ),
                                );
                              },
                              child: const Text('Ac'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.tonal(
                              onPressed: () => _copyListShare(context, ref, list),
                              child: const Text('Paylas'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
