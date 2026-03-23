import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/restaurant.dart';

class SavedRestaurantList {
  const SavedRestaurantList({
    required this.id,
    required this.name,
    required this.restaurantIds,
    required this.createdAt,
    this.description = '',
    this.curatorName = '',
    this.isCreatorList = false,
  });

  final String id;
  final String name;
  final List<String> restaurantIds;
  final DateTime createdAt;
  final String description;
  final String curatorName;
  final bool isCreatorList;

  SavedRestaurantList copyWith({
    String? id,
    String? name,
    List<String>? restaurantIds,
    DateTime? createdAt,
    String? description,
    String? curatorName,
    bool? isCreatorList,
  }) {
    return SavedRestaurantList(
      id: id ?? this.id,
      name: name ?? this.name,
      restaurantIds: restaurantIds ?? this.restaurantIds,
      createdAt: createdAt ?? this.createdAt,
      description: description ?? this.description,
      curatorName: curatorName ?? this.curatorName,
      isCreatorList: isCreatorList ?? this.isCreatorList,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'restaurantIds': restaurantIds,
        'createdAt': createdAt.toIso8601String(),
        'description': description,
        'curatorName': curatorName,
        'isCreatorList': isCreatorList,
      };

  factory SavedRestaurantList.fromJson(Map<String, dynamic> json) {
    return SavedRestaurantList(
      id: json['id'] as String,
      name: json['name'] as String,
      restaurantIds: ((json['restaurantIds'] as List<dynamic>?) ?? const <dynamic>[])
          .map((item) => item.toString())
          .toList(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      description: json['description'] as String? ?? '',
      curatorName: json['curatorName'] as String? ?? '',
      isCreatorList: json['isCreatorList'] as bool? ?? false,
    );
  }
}

List<SavedRestaurantList> buildCreatorLists(List<Restaurant> restaurants) {
  List<String> idsWhere(bool Function(Restaurant restaurant) test) {
    return restaurants.where(test).map((restaurant) => restaurant.id).toList();
  }

  final firstDateIds = idsWhere((restaurant) {
    final environment = restaurant.environment.toLowerCase();
    final category = restaurant.category.toLowerCase();
    return restaurant.averageRating >= 4.2 &&
        (environment.contains('romantic') ||
            environment.contains('cozy') ||
            category.contains('fine') ||
            category.contains('seafood') ||
            category.contains('italian'));
  });

  final lateNightIds = idsWhere((restaurant) {
    final closing = restaurant.closingTime;
    final hour = int.tryParse(closing.split(':').first) ?? 0;
    return hour >= 23 || hour <= 3 || restaurant.isOpen;
  });

  final contentFriendlyIds = idsWhere((restaurant) {
    return restaurant.images.length >= 3 ||
        restaurant.hasLiveMusic ||
        restaurant.campaigns.isNotEmpty ||
        restaurant.isSponsored;
  });

  final budgetGemIds = idsWhere((restaurant) {
    final price = restaurant.priceRange.replaceAll(' ', '');
    return price == '\$' ||
        price == '\$\$' ||
        price.contains('15') ||
        price.contains('20');
  });

  final creatorLists = <SavedRestaurantList>[
    SavedRestaurantList(
      id: 'creator-first-date-baku',
      name: 'Bakida first date ucun 10 mekan',
      description: 'Romantik, rahat ve paylasmaga deyer secimler.',
      curatorName: 'Nigar Eats',
      restaurantIds: firstDateIds.take(10).toList(),
      createdAt: DateTime(2026, 3, 21),
      isCreatorList: true,
    ),
    SavedRestaurantList(
      id: 'creator-late-night-baku',
      name: 'Gece 12-den sonra aciq mekanlar',
      description: 'Late night plan, desert run ve gece sohbetleri ucun.',
      curatorName: 'Baku After Dark',
      restaurantIds: lateNightIds.take(10).toList(),
      createdAt: DateTime(2026, 3, 21),
      isCreatorList: true,
    ),
    SavedRestaurantList(
      id: 'creator-visual-spots',
      name: 'Story cekmek ucun en vizual mekanlar',
      description: 'Foto, reel ve estetik masa kadrlari ucun secildi.',
      curatorName: 'Aylin Food Notes',
      restaurantIds: contentFriendlyIds.take(10).toList(),
      createdAt: DateTime(2026, 3, 21),
      isCreatorList: true,
    ),
    SavedRestaurantList(
      id: 'creator-budget-gems',
      name: 'Budget gems ve gizli favoriler',
      description: 'Hem qiymeti rahat, hem de dostlara link atmalıq yerler.',
      curatorName: 'Local Bite Club',
      restaurantIds: budgetGemIds.take(10).toList(),
      createdAt: DateTime(2026, 3, 21),
      isCreatorList: true,
    ),
  ];

  return creatorLists.where((list) => list.restaurantIds.isNotEmpty).toList();
}

class SavedListsStore {
  SavedListsStore._();

  static final SavedListsStore instance = SavedListsStore._();
  static const _key = 'saved_restaurant_lists_v1';

  List<SavedRestaurantList>? _cache;

  Future<List<SavedRestaurantList>> load() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return _cache = const <SavedRestaurantList>[];
    }
    final decoded = json.decode(raw) as List<dynamic>;
    return _cache = decoded
        .map((item) => SavedRestaurantList.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<SavedRestaurantList>> createList(
    String name, {
    String description = '',
  }) async {
    final normalized = name.trim();
    if (normalized.isEmpty) return load();
    final current = await load();
    if (current.any((list) => list.name.toLowerCase() == normalized.toLowerCase())) {
      return current;
    }
    final next = [
      SavedRestaurantList(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: normalized,
        restaurantIds: const <String>[],
        createdAt: DateTime.now(),
        description: description.trim(),
      ),
      ...current,
    ];
    await _save(next);
    return next;
  }

  Future<List<SavedRestaurantList>> toggleRestaurant({
    required String listId,
    required String restaurantId,
  }) async {
    final current = await load();
    final next = current.map((list) {
      if (list.id != listId) return list;
      final ids = [...list.restaurantIds];
      if (ids.contains(restaurantId)) {
        ids.remove(restaurantId);
      } else {
        ids.add(restaurantId);
      }
      return list.copyWith(restaurantIds: ids);
    }).toList();
    await _save(next);
    return next;
  }

  Future<void> _save(List<SavedRestaurantList> lists) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      json.encode(lists.map((item) => item.toJson()).toList()),
    );
    _cache = lists;
  }
}
