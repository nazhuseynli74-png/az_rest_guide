import 'package:flutter/material.dart';

import 'package:az_rest_guide/src/localization/app_localizations.dart';
import 'package:az_rest_guide/src/models/city.dart';
import 'package:az_rest_guide/src/models/restaurant.dart';
import 'package:az_rest_guide/src/theme/app_design_system.dart';
import 'package:az_rest_guide/src/widgets/app_network_image.dart';
import 'city_restaurants_page.dart';

class DiscoveryCityCard extends StatefulWidget {
  const DiscoveryCityCard({
    super.key,
    required this.city,
    required this.restaurantCount,
    required this.previewRestaurants,
    required this.onAddRestaurant,
  });

  final City city;
  final int restaurantCount;
  final List<Restaurant> previewRestaurants;
  final VoidCallback onAddRestaurant;

  @override
  State<DiscoveryCityCard> createState() => _CityCardState();
}

class _CityCardState extends State<DiscoveryCityCard> {
  bool _hovered = false;
  bool _expanded = false;

  void _openRestaurants(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CityRestaurantsPage(city: widget.city)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final city = widget.city;
    final restaurantCount = widget.restaurantCount;
    final previewRestaurants = widget.previewRestaurants;
    final onAddRestaurant = widget.onAddRestaurant;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: _hovered ? 1.01 : 1,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.small,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _hovered
                  ? const [Color(0xFF1B1813), Color(0xFF121214)]
                  : const [Color(0xFF171717), Color(0xFF121214)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: _hovered
                  ? const Color(0xFFE0B84F)
                  : const Color(0xFF5E4B29),
            ),
            boxShadow: [
              const BoxShadow(
                color: Color(0x40000000),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
              if (_hovered)
                const BoxShadow(
                  color: Color(0x33E0B84F),
                  blurRadius: 22,
                  offset: Offset(0, 10),
                ),
            ],
          ),
          child: ExpansionTile(
            onExpansionChanged: (value) => setState(() => _expanded = value),
            tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            iconColor: const Color(0xFFE0B84F),
            collapsedIconColor: const Color(0xFFE0B84F),
            collapsedShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            expandedAlignment: Alignment.centerLeft,
            title: Text(
              city.name,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFFF8EED1),
                letterSpacing: 0.4,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  loc.translate(
                    'districtCount',
                    args: {'count': city.districts.length.toString()},
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFFE2D7BA),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  restaurantCount > 0
                      ? loc.translate(
                          'cityRestaurantCount',
                          args: {'count': restaurantCount.toString()},
                        )
                      : loc.translate('cityNoRestaurants'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFBBAE8A),
                  ),
                ),
              ],
            ),
            childrenPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 12,
            ),
            children: [
              AnimatedSlide(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                offset: _expanded ? Offset.zero : const Offset(0, -0.04),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: _expanded ? 1 : 0.92,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 100,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF2C261B), Color(0xFF151515)],
                          ),
                          border: Border.all(color: const Color(0xFF6D5630)),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (previewRestaurants.isNotEmpty &&
                                previewRestaurants.first.images.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: AppNetworkImage(
                                  imageUrl: previewRestaurants.first.images.first,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 1200,
                                  errorWidget: const SizedBox.shrink(),
                                ),
                              ),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: const LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Color(0xEE111111),
                                    Color(0xCC151515),
                                    Color(0x66151515),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              right: -10,
                              top: -6,
                              child: Container(
                                width: 92,
                                height: 92,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0x33E0B84F),
                                  border: Border.all(color: const Color(0x55E0B84F)),
                                ),
                              ),
                            ),
                            if (previewRestaurants.length > 1 &&
                                previewRestaurants[1].images.isNotEmpty)
                              Positioned(
                                right: 14,
                                bottom: 14,
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFFE0B84F),
                                      width: 1.2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x55000000),
                                        blurRadius: 12,
                                        offset: Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(15),
                                    child: AppNetworkImage(
                                      imageUrl: previewRestaurants[1].images.first,
                                      fit: BoxFit.cover,
                                      memCacheWidth: 600,
                                      errorWidget: Container(
                                        color: const Color(0xFF23201C),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0B84F),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      'Top choice',
                                      style: TextStyle(
                                        color: Color(0xFF151515),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    city.name.toUpperCase(),
                                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                      color: const Color(0xFFE0B84F),
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  if (previewRestaurants.isNotEmpty)
                                    Text(
                                      previewRestaurants.first.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                        color: const Color(0xFFF8EED1),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  const SizedBox(height: 8),
                                  Text(
                                    previewRestaurants.isNotEmpty
                                        ? '${previewRestaurants.first.category} • ${previewRestaurants.first.priceRange}'
                                        : restaurantCount > 0
                                        ? '$restaurantCount restoran, premium seçimlər'
                                        : 'Yeni seçimlər üçün səhifə',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: const Color(0xFFF1E6C8),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: city.districts
                            .map(
                              (district) => Chip(
                                backgroundColor: const Color(0xFF23201C),
                                side: BorderSide.none,
                                label: Text(
                                  district,
                                  style: const TextStyle(color: Color(0xFFF1E6C8)),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: AppSpacing.small,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () => _openRestaurants(context),
                              icon: const Icon(Icons.restaurant),
                              label: Text(loc.translate('viewRestaurants')),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF24211D),
                                foregroundColor: const Color(0xFFF1E6C8),
                                side: const BorderSide(color: Color(0xFF5E4B29)),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: onAddRestaurant,
                              icon: const Icon(Icons.add_business_outlined),
                              label: Text(loc.translate('ownerLabel')),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFE0B84F),
                                foregroundColor: const Color(0xFF151515),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CityListSectionHeader extends StatelessWidget {
  const CityListSectionHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF181818), Color(0xFF111111)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: const Color(0xFFE0B84F),
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: const Color(0xFFF7EBCB),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFFD1C19B),
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class CityListSearchEmptyCard extends StatelessWidget {
  const CityListSearchEmptyCard({
    super.key,
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF181818), Color(0xFF111111)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF5E4B29)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0x1FE0B84F),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.travel_explore_outlined,
              color: Color(0xFFE0B84F),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: const Color(0xFFF7EBCB),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFFD1C19B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CityListLuxuryFilterChip extends StatelessWidget {
  const CityListLuxuryFilterChip({
    super.key,
    required this.label,
    this.active = false,
    this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFE0B84F) : const Color(0xFF171717),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? const Color(0xFFE0B84F) : const Color(0xFF5E4B29),
            ),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x55E0B84F),
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    ),
                  ]
                : const [],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFF151515) : const Color(0xFFF1E6C8),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}
