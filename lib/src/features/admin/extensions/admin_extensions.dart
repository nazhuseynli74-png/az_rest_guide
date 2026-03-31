import 'package:flutter/material.dart';
import '../../../data/restaurant_submission_store.dart';
import '../../../models/restaurant.dart';

extension AdminSubmissionX on RestaurantSubmission {
  /// Unique key stable across reloads (prefers id, falls back to composite).
  String get stableKey => id.isNotEmpty
      ? id
      : '${restaurant}_${city}_${createdAt.toIso8601String()}';

  bool get isPending  => status.toLowerCase() == 'pending';
  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';

  Color statusColor() => switch (status.toLowerCase()) {
    'approved' => Colors.greenAccent.shade400,
    'rejected'  => Colors.redAccent.shade200,
    _           => Colors.amber.shade300,
  };

  String contactDisplay() =>
      phone.isNotEmpty ? phone : (email.isNotEmpty ? email : '—');
}

extension AdminRestaurantX on Restaurant {
  String get displayLabel => '$name • $city';

  /// Returns the restaurant with the same id from [list], or null.
  static Restaurant? findById(List<Restaurant> list, String id) {
    for (final r in list) {
      if (r.id == id) return r;
    }
    return null;
  }
}

extension ListRestaurantX on List<Restaurant> {
  List<Restaurant> filtered({String name = '', String city = ''}) {
    final n = name.trim().toLowerCase();
    final c = city.trim().toLowerCase();
    return where((r) {
      final matchName = n.isEmpty || r.name.toLowerCase().contains(n);
      final matchCity = c.isEmpty || r.city.toLowerCase().contains(c);
      return matchName && matchCity;
    }).toList();
  }
}

extension ListSubmissionX on List<RestaurantSubmission> {
  List<RestaurantSubmission> filtered(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return this;
    return where((s) =>
        s.restaurant.toLowerCase().contains(q) ||
        s.city.toLowerCase().contains(q) ||
        s.category.toLowerCase().contains(q) ||
        s.status.toLowerCase().contains(q),
    ).toList();
  }
}
