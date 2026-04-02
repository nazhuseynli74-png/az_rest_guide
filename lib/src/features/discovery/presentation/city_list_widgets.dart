import 'package:flutter/material.dart';

import 'package:az_rest_guide/src/localization/app_localizations.dart';
import 'package:az_rest_guide/src/models/city.dart';
import 'package:az_rest_guide/src/models/restaurant.dart';
import 'package:az_rest_guide/src/theme/app_design_system.dart';
import 'package:az_rest_guide/src/widgets/app_network_image.dart';

import 'city_restaurants_page.dart';

class DiscoveryCityCard extends StatelessWidget {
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

  void _openRestaurants(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CityRestaurantsPage(city: city)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final preview = previewRestaurants.isNotEmpty ? previewRestaurants.first : null;
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.medium,
        vertical: AppSpacing.small,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF171717), Color(0xFF0F0F10)],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFF5E4B29)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 20,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => _openRestaurants(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1B1B1B), Color(0xFF111111)],
                  ),
                  border: Border.all(color: const Color(0x335E4B29)),
                ),
                child: Stack(
                  children: [
                    if (preview != null && preview.images.isNotEmpty)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: AppNetworkImage(
                            imageUrl: preview.images.first,
                            fit: BoxFit.cover,
                            memCacheWidth: 1200,
                            errorWidget: _cityCardFallback(),
                          ),
                        ),
                      )
                    else
                      const Positioned.fill(child: _CityCardHeaderFallback()),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              Color(0xEE101010),
                              Color(0xAA101010),
                              Color(0x22101010),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      top: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0B84F),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          restaurantCount > 0 ? '$restaurantCount restoran' : 'Tezliklə',
                          style: const TextStyle(
                            color: Color(0xFF151515),
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 14,
                      top: 14,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0x446D5630)),
                        ),
                        child: const Icon(
                          Icons.arrow_outward_rounded,
                          color: Color(0xFFE0B84F),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            city.name,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              height: 1.05,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            preview != null
                                ? '${preview.name} | ${preview.category}'
                                : loc.translate(
                                    'districtCount',
                                    args: {'count': city.districts.length.toString()},
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: const Color(0xFFF0DFAF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                restaurantCount > 0
                    ? loc.translate(
                        'cityRestaurantCount',
                        args: {'count': restaurantCount.toString()},
                      )
                    : loc.translate('cityNoRestaurants'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFF7EBCB),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${city.districts.length} rayon',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFFD1C19B),
                ),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final viewRestaurantsButton = OutlinedButton(
                    onPressed: () => _openRestaurants(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFF7EBCB),
                      side: const BorderSide(color: Color(0xFF6D5630)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(loc.translate('viewRestaurants')),
                    ),
                  );
                  final ownerButton = FilledButton(
                    onPressed: onAddRestaurant,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE0B84F),
                      foregroundColor: const Color(0xFF151515),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(loc.translate('ownerLabel')),
                    ),
                  );

                  if (constraints.maxWidth < 360) {
                    return Column(
                      children: [
                        SizedBox(width: double.infinity, child: viewRestaurantsButton),
                        const SizedBox(height: 10),
                        SizedBox(width: double.infinity, child: ownerButton),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: viewRestaurantsButton),
                      const SizedBox(width: 10),
                      Expanded(child: ownerButton),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _cityCardFallback() {
  return Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2A2119), Color(0xFF141414)],
      ),
    ),
    child: const Center(
      child: Icon(
        Icons.location_city_rounded,
        size: 46,
        color: Color(0xFFE0B84F),
      ),
    ),
  );
}

class _CityCardHeaderFallback extends StatelessWidget {
  const _CityCardHeaderFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF201910), Color(0xFF121212)],
        ),
      ),
      child: Center(
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: const Color(0x14E0B84F),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0x335E4B29)),
          ),
          child: const Icon(
            Icons.location_city_rounded,
            size: 34,
            color: Color(0xFFE0B84F),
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
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF171717), Color(0xFF101010)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFF5E4B29)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final iconBadge = Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0x1FE0B84F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x445E4B29)),
            ),
            child: const Icon(
              Icons.north_east_rounded,
              color: Color(0xFFE0B84F),
              size: 20,
            ),
          );

          final textColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: const Color(0xFFE0B84F),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: const Color(0xFFF7EBCB),
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  subtitle!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFD1C19B),
                    height: 1.4,
                  ),
                ),
              ],
            ],
          );

          if (constraints.maxWidth < 340) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 3,
                      height: subtitle == null ? 44 : 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0B84F),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: textColumn),
                  ],
                ),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: iconBadge),
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 3,
                height: subtitle == null ? 44 : 60,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0B84F),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(child: textColumn),
              const SizedBox(width: 10),
              iconBadge,
            ],
          );
        },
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final iconBox = Container(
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
          );

          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: const Color(0xFFF7EBCB),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFD1C19B),
                  height: 1.35,
                ),
              ),
            ],
          );

          if (constraints.maxWidth < 320) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                iconBox,
                const SizedBox(height: 12),
                content,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              iconBox,
              const SizedBox(width: 14),
              Expanded(child: content),
            ],
          );
        },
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
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            gradient: active
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFE0B84F), Color(0xFFB8892D)],
                  )
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1B1B1B), Color(0xFF111111)],
                  ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? const Color(0xFFE0B84F) : const Color(0xFF5E4B29),
            ),
            boxShadow: active
                ? const [
                    BoxShadow(
                      color: Color(0x22F39A17),
                      blurRadius: 14,
                      offset: Offset(0, 8),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: AppDesignSystem.shadowSubtle,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? const Color(0xFF151515) : const Color(0xFFF7EBCB),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ),
      ),
    );
  }
}
