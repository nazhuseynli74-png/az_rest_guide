import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/saved_lists_store.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/restaurant.dart';
import '../../../utils/share_links.dart';
import 'restaurant_detail_page.dart';

class SharedSavedListPage extends ConsumerWidget {
  const SharedSavedListPage({
    super.key,
    required this.listId,
  });

  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final listsAsync = ref.watch(savedRestaurantListsProvider);
    final creatorListsAsync = ref.watch(creatorListsProvider);
    final restaurantsAsync = ref.watch(restaurantsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF12110F),
      appBar: AppBar(
        title: const Text('Saved list'),
      ),
      body: listsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Xeta: $error')),
        data: (lists) => creatorListsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('Xeta: $error')),
          data: (creatorLists) {
          final allLists = [...creatorLists, ...lists];
          SavedRestaurantList? list;
          for (final item in allLists) {
            if (item.id == listId) {
              list = item;
              break;
            }
          }
          if (list == null) {
            return Center(
              child: Text(
                loc.translate('listNotFound'),
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          final currentList = list;
          return restaurantsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Center(child: Text('Xeta: $error')),
            data: (restaurants) {
              final items = restaurants
                  .where((restaurant) => currentList.restaurantIds.contains(restaurant.id))
                  .toList();
              Future<void> shareList() async {
                final picks = items.take(5).toList();
                final lines = <String>[
                  currentList.name,
                  if (currentList.description.isNotEmpty) currentList.description,
                  ShareLinks.savedList(currentList.id),
                  if (picks.isNotEmpty) '',
                  ...picks.asMap().entries.map(
                        (entry) =>
                            '${entry.key + 1}. ${entry.value.name} | ${entry.value.city} | ${entry.value.category}',
                      ),
                ];
                await Clipboard.setData(ClipboardData(text: lines.join('\n')));
                await ref.read(growthStoreProvider).trackShare(
                      shareType: currentList.isCreatorList ? 'Creator list' : 'Saved list',
                    );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('"${currentList.name}" listinin linki kopyalandi.'),
                  ),
                );
              }
              if (items.isEmpty) {
                return Center(
                  child: Text(
                    '"${currentList.name}" siyahisinda hele restoran yoxdur.',
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _SavedListHeader(
                      onShare: shareList,
                      name: currentList.name,
                      count: items.length,
                      description: currentList.description,
                      curatorName: currentList.curatorName,
                      isCreatorList: currentList.isCreatorList,
                    );
                  }
                  final restaurant = items[index - 1];
                  return _SavedListRestaurantTile(restaurant: restaurant);
                },
              );
            },
          );
        },
        ),
      ),
    );
  }
}

class _SavedListHeader extends StatelessWidget {
  const _SavedListHeader({
    required this.onShare,
    required this.name,
    required this.count,
    this.description = '',
    this.curatorName = '',
    this.isCreatorList = false,
  });

  final VoidCallback onShare;
  final String name;
  final int count;
  final String description;
  final String curatorName;
  final bool isCreatorList;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF171513),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF5E4B29)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isCreatorList)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0B84F),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Creator list',
                    style: TextStyle(
                      color: Color(0xFF151515),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: onShare,
                icon: const Icon(Icons.ios_share_outlined),
                tooltip: 'Paylas',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            name,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFFF7EBCB),
                  fontWeight: FontWeight.w800,
                ),
          ),
          if (curatorName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Curated by $curatorName',
              style: const TextStyle(
                color: Color(0xFFE0B84F),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(color: Color(0xFFD1C19B)),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '$count restoran secilib.',
            style: const TextStyle(color: Color(0xFFD1C19B)),
          ),
        ],
      ),
    );
  }
}

class _SavedListRestaurantTile extends StatelessWidget {
  const _SavedListRestaurantTile({
    required this.restaurant,
  });

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF171513),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF5E4B29)),
      ),
      child: ListTile(
        title: Text(
          restaurant.name,
          style: const TextStyle(
            color: Color(0xFFF7EBCB),
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${restaurant.city} • ${restaurant.category}',
          style: const TextStyle(color: Color(0xFFD1C19B)),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFFE0B84F),
        ),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RestaurantDetailPage(restaurant: restaurant),
            ),
          );
        },
      ),
    );
  }
}
