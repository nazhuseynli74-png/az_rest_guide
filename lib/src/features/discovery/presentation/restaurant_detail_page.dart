import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/app_providers.dart';
import '../../../features/booking/booking.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/analytics_event.dart';
import '../../../models/menu_item.dart';
import '../../../models/review.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/share_links.dart';
import '../../../widgets/app_network_image.dart';
import '../../../widgets/image_gallery.dart';
import '../../../widgets/premium_ui.dart';
import 'food_checkout_page.dart';

class RestaurantDetailPage extends ConsumerStatefulWidget {
  final Restaurant restaurant;

  const RestaurantDetailPage({super.key, required this.restaurant});

  @override
  ConsumerState<RestaurantDetailPage> createState() => _RestaurantDetailPageState();
}

class _RestaurantDetailPageState extends ConsumerState<RestaurantDetailPage> {
  final Set<String> _likedReviewKeys = {};
  final Map<String, int> _cart = <String, int>{};
  List<Review> _reviews = const [];
  bool _isLoadingReviews = true;
  bool _isLoadingMoreReviews = false;
  bool _hasMoreReviews = true;
  DateTime? _reviewCursor;

  @override
  void initState() {
    super.initState();
    _logView();
    _loadInitialReviews();
  }

  @override
  void didUpdateWidget(covariant RestaurantDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.restaurant.id != widget.restaurant.id) {
      _loadInitialReviews();
    }
  }

  Future<void> _logView() async {
    await ref.read(analyticsStoreProvider).log(
      AnalyticsEvent(
        type: 'view',
        detail:
            'restaurant:${widget.restaurant.id} name:${Uri.encodeComponent(widget.restaurant.name)}',
        createdAt: DateTime.now(),
      ),
    );
  }

  String _reviewKey(Review review) {
    return '${review.reviewer}_${review.createdAt.toIso8601String()}_${review.comment.hashCode}';
  }

  int _reviewLikeCount(Review review) {
    final key = _reviewKey(review);
    return review.likes + (_likedReviewKeys.contains(key) ? 1 : 0);
  }

  void _toggleReviewLike(Review review) {
    final key = _reviewKey(review);
    setState(() {
      if (_likedReviewKeys.contains(key)) {
        _likedReviewKeys.remove(key);
      } else {
        _likedReviewKeys.add(key);
      }
    });
  }

  List<Review> _sortedReviews(List<Review> reviews) {
    final sorted = List<Review>.from(reviews);
    sorted.sort((a, b) {
      final likeCompare = _reviewLikeCount(b).compareTo(_reviewLikeCount(a));
      if (likeCompare != 0) return likeCompare;
      final ratingCompare = b.rating.compareTo(a.rating);
      if (ratingCompare != 0) return ratingCompare;
      return b.createdAt.compareTo(a.createdAt);
    });
    return sorted;
  }

  Future<void> _loadInitialReviews() async {
    setState(() {
      _isLoadingReviews = true;
      _hasMoreReviews = true;
      _reviewCursor = null;
    });
    try {
      final reviews = await ref.read(getRestaurantReviewsUseCaseProvider).call(
            restaurantId: widget.restaurant.id,
            limit: 20,
          );
      if (!mounted) return;
      setState(() {
        _reviews = _sortedReviews(reviews);
        _reviewCursor = reviews.isEmpty ? null : reviews.last.createdAt;
        _hasMoreReviews = reviews.length >= 20;
        _isLoadingReviews = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reviews = _sortedReviews(widget.restaurant.reviews);
        _reviewCursor = _reviews.isEmpty ? null : _reviews.last.createdAt;
        _hasMoreReviews = false;
        _isLoadingReviews = false;
      });
    }
  }

  Future<void> _loadMoreReviews() async {
    if (_isLoadingMoreReviews || !_hasMoreReviews || _reviewCursor == null) {
      return;
    }
    setState(() => _isLoadingMoreReviews = true);
    try {
      final nextPage = await ref.read(getRestaurantReviewsUseCaseProvider).call(
            restaurantId: widget.restaurant.id,
            limit: 20,
            startAfter: _reviewCursor,
          );
      if (!mounted) return;
      final merged = <String, Review>{};
      for (final review in _reviews) {
        merged[_reviewKey(review)] = review;
      }
      for (final review in nextPage) {
        merged[_reviewKey(review)] = review;
      }
      setState(() {
        _reviews = _sortedReviews(merged.values.toList());
        if (nextPage.isNotEmpty) {
          _reviewCursor = nextPage.last.createdAt;
        }
        _hasMoreReviews = nextPage.length >= 20;
        _isLoadingMoreReviews = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasMoreReviews = false;
        _isLoadingMoreReviews = false;
      });
    }
  }

  Future<void> _refreshReviews() async {
    await _loadInitialReviews();
  }

  Future<void> _toggleFavorite() async {
    final restaurant = widget.restaurant;
    final favorites = ref.read(favoritesControllerProvider).valueOrNull ?? {};
    final wasFavorite = favorites.contains(restaurant.id);
    await ref.read(favoritesControllerProvider.notifier).toggle(restaurant.id);
    if (!wasFavorite) {
      await ref.read(loyaltyStoreProvider).award(
        action: 'Favorit əlavə edildi',
        points: 5,
      );
    }
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    final messageKey =
        wasFavorite ? 'favoriteActionRemoved' : 'favoriteActionAdded';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          loc.translate(messageKey, args: {'name': restaurant.name}),
        ),
      ),
    );
  }

  Future<void> _openMap() async {
    final loc = AppLocalizations.of(context)!;
    final latitude = widget.restaurant.latitude;
    final longitude = widget.restaurant.longitude;
    final hasValidCoordinates =
        latitude != null &&
        longitude != null &&
        latitude.isFinite &&
        longitude.isFinite;

    final uri = hasValidCoordinates
        ? Uri.https('www.google.com', '/maps/search/', {
            'api': '1',
            'query': '$latitude,$longitude',
          })
        : Uri.https('www.google.com', '/maps/search/', {
            'api': '1',
            'query': '${widget.restaurant.name} ${widget.restaurant.address}',
          });

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasValidCoordinates
                ? '${loc.translate('mapButton')} açılmadı.'
                : loc.translate('mapNoCoordinates'),
          ),
        ),
      );
    }
  }

  Future<void> _callRestaurant() async {
    final phone = widget.restaurant.phone;
    if (phone.isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _emailRestaurant() async {
    final email = widget.restaurant.email;
    if (email.isEmpty) return;
    final uri = Uri(scheme: 'mailto', path: email);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWebsite() async {
    var url = _resolvedWebsiteUrl();
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openInstagram() async {
    var handle = _resolvedInstagramUrl();
    if (handle.isEmpty) return;
    final uri = Uri.parse(handle);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp() async {
    final phone = widget.restaurant.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (phone.isEmpty) return;
    final uri = Uri.parse('https://wa.me/${phone.replaceAll('+', '')}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openQrMenuUrl() async {
    var qrUrl = widget.restaurant.qrMenuUrl.trim();
    if (qrUrl.isEmpty) return;
    if (!qrUrl.startsWith('http')) {
      qrUrl = 'https://$qrUrl';
    }
    final uri = Uri.parse(qrUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _shareRestaurant() async {
    final restaurant = widget.restaurant;
    final shareText = StringBuffer()
      ..writeln('${restaurant.name} | ${restaurant.city}')
      ..writeln('${restaurant.category} • ${restaurant.priceRange}')
      ..writeln(restaurant.address)
      ..writeln(ShareLinks.restaurant(restaurant.id))
      ..writeln()
      ..writeln('Garcon tətbiqində bax.');
    await Clipboard.setData(ClipboardData(text: shareText.toString().trim()));
    await ref.read(growthStoreProvider).trackShare(shareType: 'Restoran');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Restoran mətni kopyalandı. Paylaşa bilərsən.')),
    );
  }

  int _quantityFor(MenuItem item) => _cart[item.name] ?? 0;

  int get _cartItemCount => _cart.values.fold(0, (sum, value) => sum + value);

  double get _cartSubtotal {
    var total = 0.0;
    for (final item in widget.restaurant.menu) {
      total += item.price * (_cart[item.name] ?? 0);
    }
    return total;
  }

  void _addToCart(MenuItem item) {
    setState(() {
      _cart.update(item.name, (value) => value + 1, ifAbsent: () => 1);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${item.name} səbətə əlavə edildi')),
    );
  }

  void _removeFromCart(MenuItem item) {
    final current = _cart[item.name] ?? 0;
    if (current <= 0) return;
    setState(() {
      if (current == 1) {
        _cart.remove(item.name);
      } else {
        _cart[item.name] = current - 1;
      }
    });
  }

  Future<void> _openCheckout() async {
    final entries = widget.restaurant.menu
        .where((item) => (_cart[item.name] ?? 0) > 0)
        .map(
          (item) => FoodCartEntry(
            name: item.name,
            description: item.description,
            price: item.price,
            quantity: _cart[item.name] ?? 0,
          ),
        )
        .toList();
    if (entries.isEmpty) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FoodCheckoutPage(
          restaurant: widget.restaurant,
          entries: entries,
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      setState(() => _cart.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sifariş uğurla tamamlandı.')),
      );
    }
  }

  void _showQrMenuDialog() {
    final qrData = widget.restaurant.qrMenuUrl.trim();
    if (qrData.isEmpty) return;
    final loc = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc.translate('qrMenuLabel')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(
              data: qrData.startsWith('http') ? qrData : 'https://$qrData',
              version: QrVersions.auto,
              size: 200,
            ),
            const SizedBox(height: 12),
            SelectableText(
              qrData,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _openQrMenuUrl();
            },
            child: Text(loc.translate('openLinkLabel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(loc.translate('closeLabel')),
          ),
        ],
      ),
    );
  }

  String _resolvedWebsiteUrl() {
    var url = widget.restaurant.website.trim();
    if (url.isEmpty) return '';
    if (!url.startsWith('http')) {
      url = 'https://$url';
    }
    return url;
  }

  String _resolvedInstagramUrl() {
    var handle = widget.restaurant.instagram.trim();
    if (handle.isEmpty) return '';
    if (!handle.startsWith('http')) {
      handle = handle.replaceAll(RegExp(r'^@+'), '');
      handle = 'https://instagram.com/$handle';
    }
    return handle;
  }

  Future<void> _openVisualFeedUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  bool _looksLikeVideoLink(String url) {
    final value = url.toLowerCase();
    return value.contains('reel') ||
        value.contains('reels') ||
        value.contains('shorts') ||
        value.contains('tiktok') ||
        value.contains('youtube') ||
        value.contains('youtu.be') ||
        value.contains('.mp4') ||
        value.contains('.mov') ||
        value.contains('video');
  }

  List<_VisualFeedItem> _buildVisualFeedItems(Restaurant restaurant) {
    final items = <_VisualFeedItem>[];
    final instagramUrl = _resolvedInstagramUrl();
    final websiteUrl = _resolvedWebsiteUrl();
    final cover = restaurant.images.isNotEmpty ? restaurant.images.first : '';

    if (instagramUrl.isNotEmpty) {
      items.add(
        _VisualFeedItem(
          title: _looksLikeVideoLink(instagramUrl) ? 'Short video' : 'Instagram moments',
          subtitle: _looksLikeVideoLink(instagramUrl)
              ? 'Quick clip vibe before you book'
              : 'Open the restaurant social feed',
          badge: 'Video',
          imageUrl: cover,
          ctaLabel: 'Watch',
          icon: Icons.play_circle_fill_rounded,
          actionUrl: instagramUrl,
          isPlayable: true,
        ),
      );
    } else if (websiteUrl.isNotEmpty && _looksLikeVideoLink(websiteUrl)) {
      items.add(
        _VisualFeedItem(
          title: 'Video preview',
          subtitle: 'Open the restaurant visual story',
          badge: 'Video',
          imageUrl: cover,
          ctaLabel: 'Watch',
          icon: Icons.ondemand_video_rounded,
          actionUrl: websiteUrl,
          isPlayable: true,
        ),
      );
    }

    final photoLabels = <String>[
      'Front look',
      'Dining room',
      'Signature plate',
      'Atmosphere',
      'Chef pick',
      'Guest view',
    ];

    for (var index = 0; index < restaurant.images.length && index < 6; index++) {
      items.add(
        _VisualFeedItem(
          title: photoLabels[index % photoLabels.length],
          subtitle: '${restaurant.name} real photo',
          badge: 'Photo',
          imageUrl: restaurant.images[index],
          ctaLabel: 'Open',
          icon: Icons.photo_camera_back_rounded,
          actionUrl: restaurant.images[index],
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context).textTheme;
    final restaurant = widget.restaurant;
    final favorites = ref.watch(favoritesControllerProvider).valueOrNull ?? {};
    final isFavorite = favorites.contains(restaurant.id);
    final ratingText = restaurant.reviewCount <= 0
        ? loc.translate('ratingNone')
        : restaurant.averageRating.toStringAsFixed(1);
    final visualFeedItems = _buildVisualFeedItems(restaurant);

    return Scaffold(
      backgroundColor: AppDesignSystem.scaffoldDark,
      appBar: AppBar(
        title: Text(restaurant.name),
        actions: [
          IconButton(
            onPressed: _shareRestaurant,
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Paylaş',
          ),
          IconButton(
            onPressed: _toggleFavorite,
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? AppDesignSystem.primary : null,
            ),
            tooltip: loc.translate('drawerFavorites'),
          ),
        ],
      ),
      body: PremiumScaffoldBackground(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            PremiumPanel(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            restaurant.name,
                            style: theme.headlineMedium?.copyWith(
                              color: AppDesignSystem.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${restaurant.category} | ${restaurant.city}',
                            style: theme.bodyLarge?.copyWith(
                              color: Colors.white.withValues(alpha: 0.84),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: AppDesignSystem.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        ratingText,
                        textAlign: TextAlign.center,
                        style: theme.titleMedium?.copyWith(
                          color: AppDesignSystem.surface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (restaurant.isSponsored)
                      _detailChip(
                        context,
                        restaurant.sponsorshipLabel.isNotEmpty
                            ? restaurant.sponsorshipLabel
                            : 'Sponsored',
                      ),
                    _detailChip(context, restaurant.environment),
                    _detailChip(context, restaurant.priceRange),
                    _detailChip(
                      context,
                      restaurant.isOpen ? 'Open now' : 'Closed',
                    ),
                    if (restaurant.hasLiveMusic)
                      _detailChip(context, loc.translate('filterMusic')),
                    if (restaurant.isOutdoor)
                      _detailChip(context, loc.translate('filterOutdoor')),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  restaurant.description,
                  style: theme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.90),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (visualFeedItems.isNotEmpty) ...[
            const _SectionTitle(title: 'Visual feed'),
            const SizedBox(height: 6),
            Text(
              'Quick photos and short-form visuals help users feel the place before booking.',
              style: theme.bodySmall?.copyWith(
                color: AppDesignSystem.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 236,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: visualFeedItems.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) => _VisualFeedCard(
                  item: visualFeedItems[index],
                  onTap: visualFeedItems[index].actionUrl == null
                      ? null
                      : () => _openVisualFeedUrl(visualFeedItems[index].actionUrl!),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          _SectionTitle(title: loc.translate('imageGalleryTitle')),
          const SizedBox(height: 8),
          ImageGallery(images: restaurant.images, height: 220),
          const SizedBox(height: 16),
          Text(restaurant.category, style: theme.labelLarge),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              StatusChipWidget(
                label: restaurant.environment,
                category: StatusCategory.environment,
              ),
              Chip(
                label: Text(restaurant.priceRange, style: theme.bodyLarge),
                backgroundColor: Color.lerp(
                  AppStatusColors.accent,
                  Colors.white,
                  0.84,
                )!,
                avatar: Icon(
                  Icons.attach_money,
                  size: 18,
                  color: AppStatusColors.accent,
                ),
              ),
              StatusChipWidget(
                label: restaurant.isOpen ? 'Open now' : 'Busy',
                category: restaurant.isOpen
                    ? StatusCategory.open
                    : StatusCategory.closed,
                icon: restaurant.isOpen ? Icons.check_circle : Icons.cancel,
              ),
              if (restaurant.hasLiveMusic)
                StatusChipWidget(
                  label: loc.translate('filterMusic'),
                  category: StatusCategory.liveMusic,
                  icon: Icons.music_note,
                ),
              if (restaurant.isOutdoor)
                StatusChipWidget(
                  label: loc.translate('filterOutdoor'),
                  category: StatusCategory.outdoor,
                  icon: Icons.waves,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            restaurant.description,
            style: theme.bodyMedium?.copyWith(color: AppDesignSystem.textSoft),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.star, color: Colors.amber),
              const SizedBox(width: 4),
              Text(
                restaurant.reviewCount <= 0
                    ? loc.translate('ratingNone')
                    : restaurant.averageRating.toStringAsFixed(1),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(width: 8),
              Text(
                '(${restaurant.reviewCount} reviews)',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          if (restaurant.campaigns.isNotEmpty) ...[
            const SizedBox(height: 12),
            _SectionTitle(title: loc.translate('campaignSection')),
            const SizedBox(height: 8),
            ...restaurant.campaigns.map(
              (campaign) => ListTile(
                contentPadding: EdgeInsets.zero,
                horizontalTitleGap: 0,
                leading: const Icon(Icons.local_offer_outlined),
                title: Text(campaign.title),
                subtitle: Text(campaign.description),
                trailing: campaign.discountPercent != null
                    ? Text('${campaign.discountPercent!.toStringAsFixed(0)}%')
                    : campaign.isHappyHour
                    ? Text(loc.translate('happyHourLabel'))
                    : null,
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 12),
          if (restaurant.availability.isNotEmpty) ...[
            _SectionTitle(title: loc.translate('availabilityTitle')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: restaurant.availability.entries.map((entry) {
                final available = entry.value;
                return Chip(
                  avatar: Icon(
                    available ? Icons.check : Icons.close,
                    size: 18,
                    color: available ? Colors.green : Colors.red,
                  ),
                  label: Text(
                    '${entry.key} ${available ? '✓' : '✕'}',
                    style: TextStyle(
                      color: available ? Colors.green[800] : Colors.red[800],
                    ),
                  ),
                  side: BorderSide(
                    color: available ? Colors.green : Colors.red,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
          ],
          _SectionTitle(title: loc.translate('menuSection')),
          const SizedBox(height: 8),
          ...restaurant.menu.map(
            (item) => _MenuRow(
              item: item,
              quantity: _quantityFor(item),
              onAdd: () => _addToCart(item),
              onRemove: () => _removeFromCart(item),
            ),
          ),
          const SizedBox(height: 24),
          _SectionTitle(title: loc.translate('contactSection')),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.access_time_outlined),
            title: Text(loc.translate('hoursLabel')),
            subtitle: Text(
              '${restaurant.openingTime} - ${restaurant.closingTime}',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(restaurant.address),
          ),
          if (restaurant.qrMenuUrl.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.qr_code),
              title: Text(loc.translate('qrMenuLabel')),
              subtitle: Text(restaurant.qrMenuUrl),
              onTap: _showQrMenuDialog,
            ),
          if (restaurant.website.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(loc.translate('websiteLabel')),
              subtitle: Text(restaurant.website),
              onTap: _openWebsite,
            ),
          if (restaurant.instagram.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(loc.translate('instagramLabel')),
              subtitle: Text(restaurant.instagram),
              onTap: _openInstagram,
            ),
          ListTile(
            leading: const Icon(Icons.phone_outlined),
            title: Text(restaurant.phone),
            subtitle: restaurant.phone.isNotEmpty
                ? Text(loc.translate('callHint'))
                : null,
            onTap: restaurant.phone.isNotEmpty ? _callRestaurant : null,
          ),
          if (restaurant.phone.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.chat_outlined),
              title: Text(loc.translate('contactWhatsApp')),
              subtitle: Text(restaurant.phone),
              onTap: _openWhatsApp,
            ),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: Text(restaurant.email),
            subtitle: restaurant.email.isNotEmpty
                ? Text(loc.translate('emailHint'))
                : null,
            onTap: restaurant.email.isNotEmpty ? _emailRestaurant : null,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _openMap,
            icon: const Icon(Icons.map),
            label: Text(loc.translate('mapButton')),
          ),
          const SizedBox(height: 24),
          _SectionTitle(title: loc.translate('reviewSection')),
          ReviewForm(
            restaurant: restaurant,
            onSubmitted: _refreshReviews,
          ),
          const SizedBox(height: 24),
          _SectionTitle(title: loc.translate('reviewsSection')),
          if (_isLoadingReviews)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_reviews.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                loc.translate('ratingNone'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else ..._reviews.map(_buildReviewCard),
          if (_hasMoreReviews && !_isLoadingReviews) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _isLoadingMoreReviews ? null : _loadMoreReviews,
              child: _isLoadingMoreReviews
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(loc.translate('loadMoreReviews')),
            ),
          ],
        ],
      ),
    ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_cartItemCount > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              width: 280,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF171717), Color(0xFF101010)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFF5E4B29)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 18,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.translate(
                            'cartSummary',
                            args: {'count': '$_cartItemCount'},
                          ),
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: const Color(0xFFF7EBCB),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_cartSubtotal.toStringAsFixed(2)} ₼',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFFE0B84F),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _openCheckout,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE0B84F),
                      foregroundColor: const Color(0xFF151515),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(loc.translate('checkoutTitle')),
                  ),
                ],
              ),
            ),
          FloatingActionButton.extended(
            icon: const Icon(Icons.event_available),
            label: Text(loc.translate('reservationFloating')),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReservationPage(restaurant: restaurant),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(Review review) {
    final loc = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  child: Text(
                    review.reviewer.isEmpty ? 'U' : review.reviewer[0].toUpperCase(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.reviewer,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      if (review.verifiedVisit) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppDesignSystem.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppDesignSystem.primary),
                          ),
                          child: Text(
                            review.verificationLabel.isNotEmpty
                                ? review.verificationLabel
                                : loc.translate('verifiedVisit'),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppDesignSystem.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      Text(
                        review.createdAt.toLocal().toString().split(' ').first,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < review.rating ? Icons.star : Icons.star_border,
                      size: 16,
                      color: Colors.amber[700],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(review.comment),
            if (review.ownerReply.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppDesignSystem.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppDesignSystem.borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Owner reply',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppDesignSystem.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(review.ownerReply),
                    if (review.ownerReplyAt != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        review.ownerReplyAt!.toLocal().toString().split('.').first,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (review.imageUrls.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 88,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: review.imageUrls.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final imageUrl = review.imageUrls[index];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AppNetworkImage(
                        imageUrl: imageUrl,
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                        memCacheWidth: 176,
                        errorWidget: Container(
                          width: 88,
                          height: 88,
                          color: Colors.grey[200],
                          alignment: Alignment.center,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  '${review.rating}/5',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(width: 12),
                TextButton.icon(
                  onPressed: () => _toggleReviewLike(review),
                  icon: Icon(
                    _likedReviewKeys.contains(_reviewKey(review))
                        ? Icons.thumb_up
                        : Icons.thumb_up_outlined,
                    size: 18,
                  ),
                  label: Text('${_reviewLikeCount(review)}'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _VisualFeedItem {
  const _VisualFeedItem({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.imageUrl,
    required this.ctaLabel,
    required this.icon,
    this.actionUrl,
    this.isPlayable = false,
  });

  final String title;
  final String subtitle;
  final String badge;
  final String imageUrl;
  final String ctaLabel;
  final IconData icon;
  final String? actionUrl;
  final bool isPlayable;
}

class _VisualFeedCard extends StatelessWidget {
  const _VisualFeedCard({
    required this.item,
    this.onTap,
  });

  final _VisualFeedItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 208,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF181C30), Color(0xFF0E121F)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppDesignSystem.borderSoft),
            boxShadow: const [
              BoxShadow(
                color: AppDesignSystem.shadowLight,
                blurRadius: 18,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item.imageUrl.isNotEmpty)
                          AppNetworkImage(
                            imageUrl: item.imageUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 900,
                            errorWidget: _visualFallback(),
                          )
                        else
                          _visualFallback(),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                AppDesignSystem.overlayStrong,
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.52),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item.badge,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        if (item.isPlayable)
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill_rounded,
                              size: 54,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppDesignSystem.textMuted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(item.icon, size: 18, color: AppDesignSystem.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.ctaLabel,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppDesignSystem.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_outward_rounded,
                      size: 18,
                      color: AppDesignSystem.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _visualFallback() {
    return Container(
      color: AppDesignSystem.surfaceMuted,
      alignment: Alignment.center,
      child: Icon(
        item.isPlayable ? Icons.ondemand_video_rounded : Icons.photo_library_rounded,
        size: 42,
        color: AppDesignSystem.primary,
      ),
    );
  }
}

Widget _detailChip(BuildContext context, String text) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: AppDesignSystem.surfaceMuted,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: AppDesignSystem.secondary,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  final MenuItem item;
  final int quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _MenuRow({
    required this.item,
    required this.quantity,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF151515),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x335E4B29)),
        ),
        child: Row(
          children: [
            if (item.imageUrl.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AppNetworkImage(
                  imageUrl: item.imageUrl,
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  if (item.category.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppDesignSystem.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.category,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppDesignSystem.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppDesignSystem.textMuted,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${item.price.toStringAsFixed(2)} ₼',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppDesignSystem.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF101010),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0x335E4B29)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: quantity > 0 ? onRemove : null,
                    icon: const Icon(Icons.remove, size: 18),
                    color: const Color(0xFFF7EBCB),
                  ),
                  Text(
                    '$quantity',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  IconButton(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add, size: 18),
                    color: const Color(0xFFE0B84F),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReviewForm extends ConsumerStatefulWidget {
  final Restaurant restaurant;
  final Future<void> Function()? onSubmitted;

  const ReviewForm({
    super.key,
    required this.restaurant,
    this.onSubmitted,
  });

  @override
  ConsumerState<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends ConsumerState<ReviewForm> {
  final TextEditingController _reviewController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();
  final List<String> _imageUrls = [];
  int _rating = 5;
  bool _isSubmitting = false;

  ReservationRecord? _matchingReservation(List<ReservationRecord> reservations) {
    final now = DateTime.now();
    final matches = reservations
        .where((reservation) => reservation.restaurantId == widget.restaurant.id)
        .where((reservation) => !reservation.scheduledAt.isAfter(now))
        .toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
    if (matches.isEmpty) return null;
    return matches.first;
  }

  String _verificationLabel(ReservationRecord reservation) {
    if (reservation.checkedInAt != null) {
      return AppLocalizations.of(context)!.translate('checkedInGuest');
    }
    if (reservation.depositPaid) {
      return AppLocalizations.of(context)!.translate('verifiedVisit');
    }
    return AppLocalizations.of(context)!.translate('bookedGuest');
  }

  void _addImageUrl() {
    final value = _imageUrlController.text.trim();
    if (value.isEmpty || _imageUrls.contains(value)) return;
    setState(() {
      _imageUrls.add(value);
      _imageUrlController.clear();
    });
  }

  void _removeImageUrl(String value) {
    setState(() => _imageUrls.remove(value));
  }

  @override
  void dispose() {
    _reviewController.dispose();
    _nameController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final reservations = await ref.read(reservationHistoryProvider.future);
    final matchedReservation = _matchingReservation(reservations);
    if (_reviewController.text.trim().isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(loc.translate('reviewRequired'))),
      );
      return;
    }
    if (matchedReservation == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Etibarlı rəy üçün əvvəlcə bu restoran üzrə rezervasiya tamamlanmalıdır.',
          ),
        ),
      );
      return;
    }
    if (_imageUrls.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Foto sübutu əlavə etmək review etibarını artırır.'),
        ),
      );
    }
    setState(() => _isSubmitting = true);
    try {
      final message = await ref.read(submitReviewUseCaseProvider).call(
            restaurantId: widget.restaurant.id,
            reviewer: _nameController.text.trim().isEmpty
                ? 'İstifadəçi'
                : _nameController.text.trim(),
            comment: _reviewController.text.trim(),
            rating: _rating,
            imageUrls: _imageUrls,
            verifiedVisit: true,
            verificationLabel: _verificationLabel(matchedReservation),
            reservationId: matchedReservation.id,
          );
      final snackMessage = message ?? loc.translate('reviewThankYou');
      await ref.read(analyticsStoreProvider).log(
        AnalyticsEvent(
          type: 'review',
          detail:
              'rating:$_rating restaurant:${widget.restaurant.id} name:${Uri.encodeComponent(widget.restaurant.name)}',
          createdAt: DateTime.now(),
        ),
      );
      await ref.read(loyaltyStoreProvider).award(
        action: 'Rəy yazıldı',
        points: 10,
      );
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(snackMessage)));
      _reviewController.clear();
      _nameController.clear();
      _imageUrlController.clear();
      setState(() {
        _rating = 5;
        _imageUrls.clear();
      });
      await widget.onSubmitted?.call();
    } on AppException catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${loc.translate('errorPrefix')} ${appErrorMessage(error)}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final reservationsAsync = ref.watch(reservationHistoryProvider);
    return reservationsAsync.when(
      data: (reservations) {
        final matchedReservation = _matchingReservation(reservations);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: matchedReservation != null
                    ? AppDesignSystem.primary.withValues(alpha: 0.12)
                    : AppDesignSystem.surfaceMuted,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: matchedReservation != null
                      ? AppDesignSystem.primary
                      : AppDesignSystem.borderSoft,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    matchedReservation != null
                        ? Icons.verified_rounded
                        : Icons.info_outline_rounded,
                    color: matchedReservation != null
                        ? AppDesignSystem.primary
                        : AppDesignSystem.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      matchedReservation != null
                          ? 'Bu rəy ${_verificationLabel(matchedReservation).toLowerCase()} kimi görünəcək.'
                          : 'Yalnız rezervasiya etdiyin və vaxtı keçmiş ziyarətlər üçün etibarlı rəy göndərə bilərsən.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: loc.translate('nameLabel')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reviewController,
              decoration: InputDecoration(
                labelText: loc.translate('reviewLabel'),
                hintText: loc.translate('reviewHint'),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _imageUrlController,
                    decoration: const InputDecoration(
                      labelText: 'Şəkil URL',
                      hintText: 'https://...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _isSubmitting ? null : _addImageUrl,
                  child: const Text('Əlavə et'),
                ),
              ],
            ),
            if (_imageUrls.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _imageUrls
                    .map(
                      (url) => InputChip(
                        label: Text(
                          Uri.tryParse(url)?.host.isNotEmpty == true
                              ? Uri.parse(url).host
                              : url,
                        ),
                        avatar: const Icon(Icons.image_outlined, size: 18),
                        onDeleted: _isSubmitting ? null : () => _removeImageUrl(url),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Text('${loc.translate('ratingLabel')}:'),
                const SizedBox(width: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    final value = index + 1;
                    final isSelected = value <= _rating;
                    return IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        isSelected ? Icons.star : Icons.star_border,
                        color: isSelected ? AppStatusColors.accent : Colors.grey,
                        size: 28,
                      ),
                      tooltip: '$value',
                      onPressed: () {
                        setState(() => _rating = value);
                      },
                    );
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed:
                  _isSubmitting || matchedReservation == null ? null : _submitReview,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(loc.translate('submitReview')),
            ),
          ],
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, _) => const Text(
        'Review doğrulaması yüklənmədi. Bir az sonra yenidən yoxla.',
      ),
    );
  }
}




