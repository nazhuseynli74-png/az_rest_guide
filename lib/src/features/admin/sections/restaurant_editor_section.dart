import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../localization/app_localizations.dart';
import '../../../models/menu_item.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../../../widgets/app_network_image.dart';
import '../../../widgets/shimmer_loading.dart';
import '../notifiers/admin_restaurants_notifier.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_shared_widgets.dart';
import '../widgets/menu_media_manager.dart';
import '../widgets/restaurant_service_controls.dart';

class RestaurantEditorSection extends ConsumerStatefulWidget {
  const RestaurantEditorSection({super.key});

  @override
  ConsumerState<RestaurantEditorSection> createState() =>
      _RestaurantEditorSectionState();
}

class _RestaurantEditorSectionState
    extends ConsumerState<RestaurantEditorSection> {
  // Local text controllers for fields that feed into notifier
  final _nameSearchCtrl = TextEditingController();
  final _citySearchCtrl = TextEditingController();
  final _menuNameCtrl = TextEditingController();
  final _menuDescCtrl = TextEditingController();
  final _menuPriceCtrl = TextEditingController();
  final _imageUrlCtrl = TextEditingController();
  final _priceRangeCtrl = TextEditingController();
  final _availabilityCtrl = TextEditingController();
  final _sponsorLabelCtrl = TextEditingController();

  bool _isSendingSponsorship = false;
  bool _isSendingPrice = false;
  bool _isSendingAvailability = false;
  bool _isChangingStatus = false;

  @override
  void dispose() {
    _nameSearchCtrl.dispose();
    _citySearchCtrl.dispose();
    _menuNameCtrl.dispose();
    _menuDescCtrl.dispose();
    _menuPriceCtrl.dispose();
    _imageUrlCtrl.dispose();
    _priceRangeCtrl.dispose();
    _availabilityCtrl.dispose();
    _sponsorLabelCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool success = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success ? Colors.green : Colors.red,
    ));
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    String confirmLabel = 'Təsdiqlə',
    bool destructive = false,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final result = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(loc.translate('adminCancel')),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: Colors.redAccent)
                : null,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _toggleActive() async {
    final loc = AppLocalizations.of(context)!;
    final notifier = ref.read(adminRestaurantsNotifierProvider.notifier);
    final r = ref.read(adminRestaurantsNotifierProvider).selectedRestaurant;
    if (r == null) return;
    final nextState = !r.isActive;
    final ok = await _confirm(
      title: loc.translate(nextState
          ? 'adminRestoreRestaurantTitle'
          : 'adminArchiveRestaurantTitle'),
      message: loc.translate(
        nextState
            ? 'adminRestoreRestaurantMessage'
            : 'adminArchiveRestaurantMessage',
        args: {'restaurant': r.name},
      ),
      confirmLabel:
          loc.translate(nextState ? 'adminRestore' : 'adminArchive'),
      destructive: !nextState,
    );
    if (!ok) return;
    setState(() => _isChangingStatus = true);
    try {
      await notifier.toggleActive();
      _showSnack(
        loc.translate(nextState
            ? 'adminRestaurantRestored'
            : 'adminRestaurantArchived'),
        success: nextState,
      );
    } on AppException catch (e) {
      _showSnack(e.message, success: false);
    } catch (e) {
      _showSnack(e.toString(), success: false);
    } finally {
      if (mounted) setState(() => _isChangingStatus = false);
    }
  }

  Future<void> _submitSponsorship() async {
    final loc = AppLocalizations.of(context)!;
    final notifier = ref.read(adminRestaurantsNotifierProvider.notifier);
    final state = ref.read(adminRestaurantsNotifierProvider);
    final r = state.selectedRestaurant;
    if (r == null) {
      _showSnack(loc.translate('adminSelectRestaurantFirst'), success: false);
      return;
    }
    final ok = await _confirm(
      title: loc.translate('adminSponsorshipUpdateTitle'),
      message: loc.translate('adminSponsorshipUpdateMessage',
          args: {'restaurant': r.name, 'tier': state.sponsorshipTier}),
      confirmLabel: loc.translate('adminApply'),
    );
    if (!ok) return;
    setState(() => _isSendingSponsorship = true);
    try {
      notifier.setSponsorshipLabel(_sponsorLabelCtrl.text.trim());
      await notifier.submitSponsorship();
      _showSnack(loc.translate('adminMonetizationUpdated'));
    } on AppException catch (e) {
      _showSnack(e.message, success: false);
    } finally {
      if (mounted) setState(() => _isSendingSponsorship = false);
    }
  }

  Future<void> _submitPrice() async {
    final loc = AppLocalizations.of(context)!;
    if (_priceRangeCtrl.text.isEmpty) {
      _showSnack(loc.translate('adminEnterPriceRange'), success: false);
      return;
    }
    final ok = await _confirm(
      title: loc.translate('adminPriceRangeUpdateTitle'),
      message: loc.translate('adminPriceRangeUpdateMessage',
          args: {'value': _priceRangeCtrl.text.trim()}),
      confirmLabel: loc.translate('adminUpdated'),
    );
    if (!ok) return;
    setState(() => _isSendingPrice = true);
    try {
      final msg = await ref
          .read(adminRestaurantsNotifierProvider.notifier)
          .updatePriceRange(_priceRangeCtrl.text.trim());
      _showSnack(msg ?? loc.translate('adminPriceRangeUpdated'));
    } on AppException catch (e) {
      _showSnack(e.message, success: false);
    } finally {
      if (mounted) setState(() => _isSendingPrice = false);
    }
  }

  Future<void> _submitAvailability() async {
    final loc = AppLocalizations.of(context)!;
    final availability = _parseAvailability(_availabilityCtrl.text);
    if (availability.isEmpty) {
      _showSnack(loc.translate('adminAvailabilityFormatHint'), success: false);
      return;
    }
    final ok = await _confirm(
      title: loc.translate('adminAvailabilityUpdateTitle'),
      message: loc.translate('adminAvailabilityUpdateMessage',
          args: {'count': '${availability.length}'}),
      confirmLabel: loc.translate('adminUpdated'),
    );
    if (!ok) return;
    setState(() => _isSendingAvailability = true);
    try {
      final msg = await ref
          .read(adminRestaurantsNotifierProvider.notifier)
          .updateAvailability(availability);
      _showSnack(msg ?? loc.translate('adminAvailabilityUpdated'));
    } on AppException catch (e) {
      _showSnack(e.message, success: false);
    } finally {
      if (mounted) setState(() => _isSendingAvailability = false);
    }
  }

  void _addMenuItemPreview() {
    if (_menuNameCtrl.text.isEmpty || _menuPriceCtrl.text.isEmpty) return;
    final price =
        double.tryParse(_menuPriceCtrl.text.replaceAll(',', '.'));
    if (price == null) return;
    ref.read(adminRestaurantsNotifierProvider.notifier).addDraftMenuItem(
          MenuItem(
            name: _menuNameCtrl.text.trim(),
            description: _menuDescCtrl.text.trim(),
            price: price,
          ),
        );
    _menuNameCtrl.clear();
    _menuDescCtrl.clear();
    _menuPriceCtrl.clear();
  }

  void _addImagePreview() {
    final url = _imageUrlCtrl.text.trim();
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      _showSnack('Keçərli https:// URL daxil edin.', success: false);
      return;
    }
    ref.read(adminRestaurantsNotifierProvider.notifier).addDraftImage(url);
    _imageUrlCtrl.clear();
  }

  Future<void> _submitMenu() async {
    final loc = AppLocalizations.of(context)!;
    final state = ref.read(adminRestaurantsNotifierProvider);
    if (state.selectedRestaurant == null) {
      _showSnack(loc.translate('adminSelectRestaurant'), success: false);
      return;
    }
    if (state.draftMenu.isEmpty) {
      _showSnack(loc.translate('adminAddToMenuFirst'), success: false);
      return;
    }
    final ok = await _confirm(
      title: loc.translate('adminMenuUpdateTitle'),
      message: loc.translate('adminMenuUpdateMessage',
          args: {'count': '${state.draftMenu.length}'}),
      confirmLabel: loc.translate('adminSend'),
    );
    if (!ok) return;
    try {
      final msg = await ref
          .read(adminRestaurantsNotifierProvider.notifier)
          .submitMenu();
      _showSnack(msg ?? loc.translate('adminMenuUpdated'));
    } on AppException catch (e) {
      _showSnack(e.message, success: false);
    }
  }

  Future<void> _submitImages() async {
    final loc = AppLocalizations.of(context)!;
    final state = ref.read(adminRestaurantsNotifierProvider);
    if (state.selectedRestaurant == null) {
      _showSnack(loc.translate('adminSelectRestaurant'), success: false);
      return;
    }
    if (state.draftImages.isEmpty) {
      _showSnack(loc.translate('adminAddImageFirst'), success: false);
      return;
    }
    final ok = await _confirm(
      title: loc.translate('adminImagesUpdateTitle'),
      message: loc.translate('adminImagesUpdateMessage',
          args: {'count': '${state.draftImages.length}'}),
      confirmLabel: loc.translate('adminSend'),
    );
    if (!ok) return;
    try {
      final msg = await ref
          .read(adminRestaurantsNotifierProvider.notifier)
          .submitImages();
      _showSnack(msg ?? loc.translate('adminImagesUpdated'));
    } on AppException catch (e) {
      _showSnack(e.message, success: false);
    }
  }

  Map<String, bool> _parseAvailability(String input) {
    final entries = <String, bool>{};
    for (final part in input.split(',')) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final pieces = trimmed.split(':');
      if (pieces.length != 2) continue;
      final key = pieces[0].trim();
      final value = pieces[1].trim().toLowerCase();
      if (value == 'true') {
        entries[key] = true;
      } else if (value == 'false') {
        entries[key] = false;
      }
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final state = ref.watch(adminRestaurantsNotifierProvider);
    final notifier = ref.read(adminRestaurantsNotifierProvider.notifier);

    final filtered = state.filtered;
    final selected = state.selectedRestaurant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: AppSpacing.medium),
        AdminSectionHeader(
          title: loc.translate('adminRestaurantUpdates'),
          subtitle: '${state.restaurants.length} ${loc.translate('adminTotal')}',
          trailing: IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => notifier.load(),
            tooltip: loc.translate('refreshLabel'),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),

        // ── Filter row ──────────────────────────────────────────────────────
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _nameSearchCtrl,
                onChanged: notifier.setNameFilter,
                decoration: InputDecoration(
                  labelText: loc.translate('adminRestaurantSearch'),
                  hintText: loc.translate('adminNameSearchHint'),
                  prefixIcon: const Icon(Icons.search, size: 20),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _citySearchCtrl,
                onChanged: notifier.setCityFilter,
                decoration: InputDecoration(
                  labelText: loc.translate('adminCityFilter'),
                  hintText: loc.translate('adminCitySearchHint'),
                  prefixIcon: const Icon(Icons.location_city, size: 20),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.small),

        // ── Dropdown ────────────────────────────────────────────────────────
        if (state.isLoading)
          const AdminLoadingRow()
        else if (filtered.isEmpty)
          AdminEmptyState(
            icon: Icons.storefront_outlined,
            title: loc.translate('adminNoRestaurants'),
          )
        else
          DropdownButtonFormField<String>(
            initialValue: (filtered.any((r) => r.id == selected?.id))
                ? selected?.id
                : filtered.first.id,
            items: filtered
                .map((r) => DropdownMenuItem<String>(
                      value: r.id,
                      child: Text('${r.name} • ${r.city}'),
                    ))
                .toList(),
            onChanged: (id) {
              if (id == null) return;
              final r = filtered.firstWhere((r) => r.id == id,
                  orElse: () => filtered.first);
              notifier.selectRestaurant(r);
              _sponsorLabelCtrl.text = r.sponsorshipLabel;
            },
            decoration: InputDecoration(
              labelText: loc.translate('adminSelectRestaurant'),
            ),
          ),
        const SizedBox(height: AppSpacing.small),

        // ── Active toggle ───────────────────────────────────────────────────
        if (selected != null)
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _isChangingStatus ? null : _toggleActive,
              icon: Icon(
                selected.isActive
                    ? Icons.archive_outlined
                    : Icons.unarchive_outlined,
                size: 18,
              ),
              label: Text(
                _isChangingStatus
                    ? loc.translate('adminPleaseWait')
                    : (selected.isActive
                        ? loc.translate('adminSoftDelete')
                        : loc.translate('adminReactivate')),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.large),

        // ── Sponsorship panel ───────────────────────────────────────────────
        AdminPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc.translate('adminMonetizationTitle'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                value: state.isSponsored,
                contentPadding: EdgeInsets.zero,
                title: Text(loc.translate('adminSponsoredPlacement')),
                subtitle: Text(
                  loc.translate('adminSponsoredSubtitle'),
                  style: const TextStyle(color: AdminColors.textMuted),
                ),
                onChanged: selected == null ? null : notifier.setSponsored,
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 'silver',
                    label: Text(loc.translate('adminTierSilver')),
                  ),
                  ButtonSegment(
                    value: 'gold',
                    label: Text(loc.translate('adminTierGold')),
                  ),
                ],
                selected: {state.sponsorshipTier},
                onSelectionChanged: selected == null
                    ? null
                    : (sel) => notifier.setSponsorshipTier(sel.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _sponsorLabelCtrl,
                onChanged: notifier.setSponsorshipLabel,
                decoration: InputDecoration(
                  labelText: loc.translate('adminSponsorLabel'),
                  hintText: loc.translate('adminSponsorHint'),
                ),
              ),
              const SizedBox(height: 12),
              AdminActionButton(
                label: loc.translate('adminApplySponsorship'),
                icon: Icons.workspace_premium_outlined,
                onPressed: _submitSponsorship,
                isLoading: _isSendingSponsorship,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.large),

        // ── Menu & media manager ────────────────────────────────────────────
        MenuMediaManager(
          restaurant: selected,
          panelBuilder: ({required child, padding = const EdgeInsets.all(16)}) =>
              AdminPanel(padding: padding, child: child),
          menuLineBuilder: _buildMenuLine,
          imageBuilder: _buildRestaurantImage,
          title: loc.translate('menuManager'),
          emptySelectionHint: loc.translate('adminEditMenuHint'),
          currentMenuTitle: loc.translate('adminCurrentMenuTitle',
              args: {'count': '${selected?.menu.length ?? 0}'}),
          menuEmptyLabel: loc.translate('adminMenuEmpty'),
          currentImagesTitle: loc.translate('adminCurrentImagesTitle'),
          imagesEmptyLabel: loc.translate('adminImagesEmpty'),
          newMealTitle: loc.translate('newMealTitle'),
          mealNameLabel: loc.translate('adminMealName'),
          mealPriceLabel: loc.translate('adminMealPrice'),
          mealDescriptionLabel: loc.translate('adminMealDescriptionOptional'),
          plannedMealsTitle: loc.translate('adminPlannedMealsTitle',
              args: {'count': '${state.draftMenu.length}'}),
          emptyDraftMealLabel: loc.translate('adminEnterNewMeal'),
          clearPreviewLabel: loc.translate('adminClearPreview'),
          addMealLabel: loc.translate('adminAddToMenu'),
          submitMenuLabel: loc.translate('adminSendToServer'),
          newImageTitle: loc.translate('newImageTitle'),
          imageUrlLabel: loc.translate('imageUrlLabel'),
          imageUrlHint: 'https://',
          addPreviewLabel: loc.translate('adminPreviewAdd'),
          emptyDraftImageLabel: loc.translate('adminEnterImageUrl'),
          submitImagesLabel: loc.translate('adminSendImagesToServer'),
          menuNameController: _menuNameCtrl,
          menuPriceController: _menuPriceCtrl,
          menuDescriptionController: _menuDescCtrl,
          imageUrlController: _imageUrlCtrl,
          draftMenu: state.draftMenu,
          draftImages: state.draftImages,
          isSubmittingMenu: false,
          isSubmittingImages: false,
          canManage: true,
          onAddMenuItem: _addMenuItemPreview,
          onSubmitMenu: _submitMenu,
          onAddImage: _addImagePreview,
          onSubmitImages: _submitImages,
          onClearDraftMenu: () =>
              ref.read(adminRestaurantsNotifierProvider.notifier).clearDraftMenu(),
          onRemoveDraftMenuItem: (item) =>
              ref.read(adminRestaurantsNotifierProvider.notifier).removeDraftMenuItem(item),
          onRemoveDraftImage: (url) =>
              ref.read(adminRestaurantsNotifierProvider.notifier).removeDraftImage(url),
        ),
        const SizedBox(height: AppSpacing.medium),

        // ── Price & availability ────────────────────────────────────────────
        RestaurantServiceControls(
          priceTitle: loc.translate('priceRangeTitle'),
          priceController: _priceRangeCtrl,
          priceHint: loc.translate('adminHintExamplePrice'),
          priceActionLabel: loc.translate('adminUpdatePrice'),
          isUpdatingPrice: _isSendingPrice,
          onUpdatePrice: _submitPrice,
          availabilityTitle: loc.translate('availabilityManagementTitle'),
          availabilityEntries: _parseAvailability(
            _availabilityCtrl.text.isEmpty
                ? loc.translate('adminHintAvailability')
                : _availabilityCtrl.text,
          ),
          onAvailabilityChanged: (entry) {
            final current = _parseAvailability(_availabilityCtrl.text);
            current[entry.key] = entry.value;
            setState(() {
              _availabilityCtrl.text = current.entries
                  .map((e) => '${e.key}:${e.value}')
                  .join(',');
            });
          },
          availabilityActionLabel: loc.translate('adminUpdateAvailability'),
          isUpdatingAvailability: _isSendingAvailability,
          onUpdateAvailability: _submitAvailability,
        ),
      ],
    );
  }

  Widget _buildRestaurantImage(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 110,
        height: 70,
        color: Colors.grey[200],
        child: AppNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          memCacheWidth: 220,
          errorWidget: const Center(child: Icon(Icons.broken_image, size: 28)),
          placeholder: const ShimmerLoading(
            height: 70,
            width: 110,
            borderRadius: BorderRadius.zero,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuLine(BuildContext context, MenuItem item) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: textTheme.bodyLarge),
                if (item.description.isNotEmpty)
                  Text(item.description, style: textTheme.bodySmall),
              ],
            ),
          ),
          Text('${item.price.toStringAsFixed(1)} ₼',
              style: textTheme.bodyLarge),
        ],
      ),
    );
  }
}
