import 'package:flutter/material.dart';

import '../../../models/restaurant.dart';

class RestaurantDashboardItem {
  const RestaurantDashboardItem({
    required this.restaurant,
    required this.value,
    this.subtitle,
  });

  final Restaurant restaurant;
  final int value;
  final String? subtitle;
}

class AdminDashboardStat {
  const AdminDashboardStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle = '',
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
}

class AdminChartPoint {
  const AdminChartPoint({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;
}

class AdminDashboardMetrics {
  const AdminDashboardMetrics({
    this.mostViewed,
    this.mostReserved,
    this.topRated,
  });

  final RestaurantDashboardItem? mostViewed;
  final RestaurantDashboardItem? mostReserved;
  final RestaurantDashboardItem? topRated;
}
