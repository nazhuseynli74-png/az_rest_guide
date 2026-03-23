import 'package:flutter/material.dart';

import '../theme/app_design_system.dart';
import 'app_network_image.dart';
import 'shimmer_loading.dart';

enum _GalleryCategory { all, interior, exterior, food, panorama }

class ImageGallery extends StatefulWidget {
  final List<String> images;
  final double height;

  const ImageGallery({super.key, required this.images, this.height = 220});

  @override
  State<ImageGallery> createState() => _ImageGalleryState();
}

class _ImageGalleryState extends State<ImageGallery> {
  late final PageController _pageController;
  int _currentPage = 0;
  _GalleryCategory _selectedCategory = _GalleryCategory.all;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
    _pageController.addListener(_handlePageChange);
  }

  @override
  void didUpdateWidget(ImageGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCurrentPage();
  }

  @override
  void dispose() {
    _pageController.removeListener(_handlePageChange);
    _pageController.dispose();
    super.dispose();
  }

  List<String> get _filteredImages {
    if (_selectedCategory == _GalleryCategory.all) {
      return widget.images;
    }
    return widget.images
        .where((url) => _resolveCategory(url) == _selectedCategory)
        .toList();
  }

  void _handlePageChange() {
    final page = _pageController.page?.round() ?? 0;
    if (page != _currentPage && mounted && page < _filteredImages.length) {
      setState(() => _currentPage = page);
    }
  }

  void _animateToPage(int index) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _syncCurrentPage() {
    final images = _filteredImages;
    final nextPage = images.isEmpty ? 0 : _currentPage.clamp(0, images.length - 1);
    if (_currentPage != nextPage) {
      _currentPage = nextPage;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients || images.isEmpty) return;
      _pageController.jumpToPage(_currentPage);
    });
  }

  void _changeCategory(_GalleryCategory category) {
    if (_selectedCategory == category) return;
    setState(() {
      _selectedCategory = category;
      _currentPage = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients || _filteredImages.isEmpty) {
        return;
      }
      _pageController.jumpToPage(0);
    });
  }

  _GalleryCategory _resolveCategory(String url) {
    final value = url.toLowerCase();
    if (value.contains('360') ||
        value.contains('panorama') ||
        value.contains('virtual-tour')) {
      return _GalleryCategory.panorama;
    }
    if (value.contains('interior') ||
        value.contains('inside') ||
        value.contains('hall') ||
        value.contains('room') ||
        value.contains('salon')) {
      return _GalleryCategory.interior;
    }
    if (value.contains('exterior') ||
        value.contains('outside') ||
        value.contains('front') ||
        value.contains('building') ||
        value.contains('terrace') ||
        value.contains('garden')) {
      return _GalleryCategory.exterior;
    }
    if (value.contains('food') ||
        value.contains('dish') ||
        value.contains('meal') ||
        value.contains('menu') ||
        value.contains('pizza') ||
        value.contains('burger') ||
        value.contains('dessert') ||
        value.contains('kebab') ||
        value.contains('steak')) {
      return _GalleryCategory.food;
    }

    final index = widget.images.indexOf(url);
    if (index == 0) return _GalleryCategory.exterior;
    if (index == 1) return _GalleryCategory.interior;
    return _GalleryCategory.food;
  }

  String _categoryLabel(BuildContext context, _GalleryCategory category) {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    switch (category) {
      case _GalleryCategory.all:
        return isEnglish ? 'All' : 'Hamisi';
      case _GalleryCategory.interior:
        return isEnglish ? 'Interior' : 'Interyer';
      case _GalleryCategory.exterior:
        return isEnglish ? 'Exterior' : 'Eksteryer';
      case _GalleryCategory.food:
        return isEnglish ? 'Food' : 'Yemekler';
      case _GalleryCategory.panorama:
        return '360';
    }
  }

  int _categoryCount(_GalleryCategory category) {
    if (category == _GalleryCategory.all) {
      return widget.images.length;
    }
    return widget.images.where((url) => _resolveCategory(url) == category).length;
  }

  Widget _buildImage(String url) {
    final category = _resolveCategory(url);
    return GestureDetector(
      onTap: () => _openFullscreen(_currentPage),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned.fill(
                child: AppNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  memCacheWidth: 1400,
                  placeholder: const ShimmerLoading(
                    height: 220,
                    borderRadius: BorderRadius.zero,
                  ),
                  errorWidget: Container(
                    color: AppDesignSystem.surface,
                    alignment: Alignment.center,
                    child: const Icon(Icons.broken_image, size: 40),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.56),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _categoryLabel(context, category),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_currentPage + 1}/${_filteredImages.length}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openFullscreen(int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _GalleryFullscreenPage(
          images: _filteredImages,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  Widget _buildThumbnail(String url, int index) {
    final isActive = index == _currentPage;
    return GestureDetector(
      onTap: () => _animateToPage(index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            border: Border.all(
              color: isActive ? AppDesignSystem.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: 144,
                placeholder: const ShimmerLoading(
                  height: 72,
                  width: 72,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                errorWidget: Container(
                  color: AppDesignSystem.surface,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image, size: 24),
                ),
              ),
              if (_resolveCategory(url) == _GalleryCategory.panorama)
                Container(
                  color: Colors.black.withValues(alpha: 0.22),
                  alignment: Alignment.bottomRight,
                  padding: const EdgeInsets.all(6),
                  child: const Icon(
                    Icons.threesixty,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: AppDesignSystem.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.photo_library, size: 48, color: Colors.grey),
      );
    }

    final images = _filteredImages;
    final categories = _GalleryCategory.values
        .where((category) => _categoryCount(category) > 0)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              final isSelected = category == _selectedCategory;
              return ChoiceChip(
                selected: isSelected,
                label: Text(
                  '${_categoryLabel(context, category)} (${_categoryCount(category)})',
                ),
                onSelected: (_) => _changeCategory(category),
                selectedColor: AppDesignSystem.primary.withValues(alpha: 0.14),
                side: BorderSide(
                  color: isSelected
                      ? AppDesignSystem.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                ),
                labelStyle: TextStyle(
                  color: isSelected
                      ? AppDesignSystem.primary
                      : Theme.of(context).textTheme.bodyMedium?.color,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            _selectedCategory == _GalleryCategory.panorama
                ? '360 view'
                : '${images.length} photos',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: widget.height,
          child: PageView.builder(
            controller: _pageController,
            itemCount: images.length,
            itemBuilder: (context, index) => _buildImage(images[index]),
          ),
        ),
        const SizedBox(height: 8),
        if (images.length > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(images.length, (index) {
              final isActive = index == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: isActive ? 28 : 12,
                height: 6,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppDesignSystem.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
              );
            }),
          ),
        const SizedBox(height: 8),
        SizedBox(
          height: 76,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemBuilder: (context, index) => _buildThumbnail(images[index], index),
          ),
        ),
      ],
    );
  }
}

class _GalleryFullscreenPage extends StatefulWidget {
  const _GalleryFullscreenPage({
    required this.images,
    required this.initialIndex,
  });

  final List<String> images;
  final int initialIndex;

  @override
  State<_GalleryFullscreenPage> createState() => _GalleryFullscreenPageState();
}

class _GalleryFullscreenPageState extends State<_GalleryFullscreenPage> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_index + 1}/${widget.images.length}'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        onPageChanged: (value) => setState(() => _index = value),
        itemBuilder: (context, index) {
          return InteractiveViewer(
            child: Center(
              child: AppNetworkImage(
                imageUrl: widget.images[index],
                fit: BoxFit.contain,
                memCacheWidth: 1600,
                errorWidget: const Icon(
                  Icons.broken_image,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
