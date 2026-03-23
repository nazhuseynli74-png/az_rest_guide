import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../features/booking/booking.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/city.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../widgets/premium_ui.dart';

class CityMapPage extends StatefulWidget {
  const CityMapPage({
    super.key,
    required this.city,
    required this.restaurants,
  });

  final City city;
  final List<Restaurant> restaurants;

  @override
  State<CityMapPage> createState() => _CityMapPageState();
}

class _CityMapPageState extends State<CityMapPage> {
  static const CameraPosition _fallbackCamera = CameraPosition(
    target: LatLng(40.4093, 49.8671),
    zoom: 11,
  );

  final Completer<GoogleMapController> _controller = Completer();
  bool _locationEnabled = false;
  LatLng? _userLocation;

  @override
  void initState() {
    super.initState();
    _prepareLocation();
  }

  List<Restaurant> get _geocodedRestaurants => widget.restaurants
      .where((restaurant) => restaurant.latitude != null && restaurant.longitude != null)
      .toList();

  CameraPosition get _initialCamera {
    if (_geocodedRestaurants.isEmpty) {
      return _fallbackCamera;
    }
    final averageLat = _geocodedRestaurants
            .map((restaurant) => restaurant.latitude!)
            .reduce((a, b) => a + b) /
        _geocodedRestaurants.length;
    final averageLng = _geocodedRestaurants
            .map((restaurant) => restaurant.longitude!)
            .reduce((a, b) => a + b) /
        _geocodedRestaurants.length;
    return CameraPosition(target: LatLng(averageLat, averageLng), zoom: 12);
  }

  Set<Marker> _buildMarkers() {
    final markers = _geocodedRestaurants.map((restaurant) {
      return Marker(
        markerId: MarkerId(restaurant.id),
        position: LatLng(restaurant.latitude!, restaurant.longitude!),
        infoWindow: InfoWindow(
          title: restaurant.name,
          snippet: restaurant.address,
          onTap: () => _openDirections(restaurant),
        ),
        onTap: () => _focusRestaurant(restaurant),
      );
    }).toSet();
    if (_userLocation != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('user-location'),
          position: _userLocation!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: 'You are here'),
        ),
      );
    }
    return markers;
  }

  Future<void> _prepareLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() {
        _locationEnabled = true;
        _userLocation = LatLng(position.latitude, position.longitude);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _locationEnabled = false);
    }
  }

  Future<void> _focusRestaurant(Restaurant restaurant) async {
    if (restaurant.latitude == null || restaurant.longitude == null) return;
    final controller = await _controller.future;
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(restaurant.latitude!, restaurant.longitude!),
          zoom: 15,
        ),
      ),
    );
  }

  Future<void> _openDirections(Restaurant restaurant) async {
    final Uri uri;
    if (restaurant.latitude != null && restaurant.longitude != null) {
      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${restaurant.latitude},${restaurant.longitude}&travelmode=driving',
      );
    } else {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${restaurant.name} ${restaurant.address}')}',
      );
    }
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.translate('errorPrefix'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final geocodedRestaurants = _geocodedRestaurants;
    return Scaffold(
      backgroundColor: AppDesignSystem.scaffoldDark,
      appBar: AppBar(
        title: Text(
          loc.translate('mapHeading', args: {'city': widget.city.name}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: PremiumScaffoldBackground(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          children: [
            PremiumPanel(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumSectionHeader(
                    title: loc.translate('mapMarkersTitle'),
                    subtitle:
                        '${geocodedRestaurants.length} geocoded venues ready for route and booking.',
                    trailing: PremiumBadge(
                      label: widget.city.name,
                      icon: Icons.location_on_outlined,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: SizedBox(
                      height: 320,
                      child: GoogleMap(
                        initialCameraPosition: _initialCamera,
                        myLocationEnabled: _locationEnabled,
                        myLocationButtonEnabled: true,
                        zoomControlsEnabled: false,
                        mapToolbarEnabled: true,
                        markers: _buildMarkers(),
                        onMapCreated: (controller) {
                          if (!_controller.isCompleted) {
                            _controller.complete(controller);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: geocodedRestaurants.isEmpty
                  ? Center(
                      child: Text(
                        loc.translate('mapMarkersEmpty'),
                        style: const TextStyle(color: Colors.white),
                      ),
                    )
                  : ListView.separated(
                      itemCount: geocodedRestaurants.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final restaurant = geocodedRestaurants[index];
                        final coordinates =
                            '${loc.translate('latitudeLabel')}: ${restaurant.latitude!.toStringAsFixed(4)}, ${loc.translate('longitudeLabel')}: ${restaurant.longitude!.toStringAsFixed(4)}';
                        return PremiumPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      restaurant.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  PremiumBadge(
                                    label: restaurant.rating.toStringAsFixed(1),
                                    icon: Icons.star_rounded,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                restaurant.address,
                                style: const TextStyle(
                                  color: AppDesignSystem.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                coordinates,
                                style: const TextStyle(
                                  color: AppDesignSystem.textSoft,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _openDirections(restaurant),
                                      icon: const Icon(Icons.directions_outlined),
                                      label: const Text('Directions'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => ReservationPage(
                                              restaurant: restaurant,
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.event_seat_outlined),
                                      label: const Text('Book'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
