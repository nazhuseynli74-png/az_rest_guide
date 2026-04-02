import 'package:flutter/material.dart';

import '../../../../localization/app_localizations.dart';
import '../../../../models/campaign.dart';
import '../../../../models/menu_item.dart';
import '../../../../models/review.dart';
import '../../../../models/restaurant.dart';
import '../../../../theme/app_design_system.dart';
import '../../../../widgets/app_network_image.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../widgets/menu_media_manager.dart';
import '../../widgets/restaurant_service_controls.dart';
import 'widgets/dashboard_primitives.dart';

typedef OwnerCreateCampaign =
    Future<bool> Function({
      required String title,
      required String description,
      double? discount,
    });
typedef OwnerAddMenuItem =
    Future<bool> Function({
      required String name,
      required String description,
      required double price,
    });
typedef OwnerAddImage = Future<bool> Function(String url);
typedef OwnerUpdatePriceRange = Future<bool> Function(String priceRange);

class OwnerManageTab extends StatefulWidget {
  const OwnerManageTab({
    super.key,
    required this.restaurants,
    required this.selectedRestaurant,
    required this.onRestaurantChanged,
    required this.draftMenu,
    required this.draftImages,
    required this.draftAvailability,
    required this.reviews,
    required this.isLoadingReviews,
    required this.isCampaignHappyHour,
    required this.isCreatingCampaign,
    required this.isDeletingCampaign,
    required this.isUpdatingMenu,
    required this.isUpdatingImages,
    required this.isUpdatingPrice,
    required this.isUpdatingAvailability,
    required this.isUpdatingReviewReply,
    required this.canManageSelectedRestaurant,
    required this.onCampaignHappyHourChanged,
    required this.onCreateCampaign,
    required this.onDeleteCampaign,
    required this.onAddMenuItem,
    required this.onSubmitMenu,
    required this.onAddImage,
    required this.onSubmitImages,
    required this.onClearDraftMenu,
    required this.onRemoveDraftMenuItem,
    required this.onRemoveDraftImage,
    required this.onAvailabilityChanged,
    required this.onUpdatePrice,
    required this.onUpdateAvailability,
    required this.onEditReviewReply,
  });

  final List<Restaurant> restaurants;
  final Restaurant? selectedRestaurant;
  final ValueChanged<Restaurant?> onRestaurantChanged;
  final List<MenuItem> draftMenu;
  final List<String> draftImages;
  final Map<String, bool> draftAvailability;
  final List<Review> reviews;
  final bool isLoadingReviews;
  final bool isCampaignHappyHour;
  final bool isCreatingCampaign;
  final bool isDeletingCampaign;
  final bool isUpdatingMenu;
  final bool isUpdatingImages;
  final bool isUpdatingPrice;
  final bool isUpdatingAvailability;
  final bool isUpdatingReviewReply;
  final bool canManageSelectedRestaurant;
  final ValueChanged<bool> onCampaignHappyHourChanged;
  final OwnerCreateCampaign onCreateCampaign;
  final ValueChanged<Campaign> onDeleteCampaign;
  final OwnerAddMenuItem onAddMenuItem;
  final VoidCallback onSubmitMenu;
  final OwnerAddImage onAddImage;
  final VoidCallback onSubmitImages;
  final VoidCallback onClearDraftMenu;
  final ValueChanged<MenuItem> onRemoveDraftMenuItem;
  final ValueChanged<String> onRemoveDraftImage;
  final void Function(String, bool) onAvailabilityChanged;
  final OwnerUpdatePriceRange onUpdatePrice;
  final VoidCallback onUpdateAvailability;
  final ValueChanged<Review> onEditReviewReply;

  @override
  State<OwnerManageTab> createState() => _OwnerManageTabState();
}

class _OwnerManageTabState extends State<OwnerManageTab> {
  late final TextEditingController _campaignTitleController;
  late final TextEditingController _campaignDescriptionController;
  late final TextEditingController _campaignDiscountController;
  late final TextEditingController _menuNameController;
  late final TextEditingController _menuPriceController;
  late final TextEditingController _menuDescriptionController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _priceRangeController;

  @override
  void initState() {
    super.initState();
    _campaignTitleController = TextEditingController();
    _campaignDescriptionController = TextEditingController();
    _campaignDiscountController = TextEditingController();
    _menuNameController = TextEditingController();
    _menuPriceController = TextEditingController();
    _menuDescriptionController = TextEditingController();
    _imageUrlController = TextEditingController();
    _priceRangeController =
        TextEditingController(text: widget.selectedRestaurant?.priceRange ?? '');
    for (final controller in _controllers) {
      controller.addListener(_handleFieldChanged);
    }
  }

  @override
  void didUpdateWidget(covariant OwnerManageTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedRestaurant?.id != widget.selectedRestaurant?.id) {
      _priceRangeController.text = widget.selectedRestaurant?.priceRange ?? '';
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.removeListener(_handleFieldChanged);
      controller.dispose();
    }
    super.dispose();
  }

  List<TextEditingController> get _controllers => [
        _campaignTitleController,
        _campaignDescriptionController,
        _campaignDiscountController,
        _menuNameController,
        _menuPriceController,
        _menuDescriptionController,
        _imageUrlController,
        _priceRangeController,
      ];

  void _handleFieldChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _handleCreateCampaign() async {
    final submitted = await widget.onCreateCampaign(
      title: _campaignTitleController.text.trim(),
      description: _campaignDescriptionController.text.trim(),
      discount: double.tryParse(
        _campaignDiscountController.text.trim().replaceAll(',', '.'),
      ),
    );
    if (!submitted || !mounted) return;
    _campaignTitleController.clear();
    _campaignDescriptionController.clear();
    _campaignDiscountController.clear();
  }

  Future<void> _handleAddMenuItem() async {
    final price = double.tryParse(_menuPriceController.text.trim().replaceAll(',', '.'));
    if (price == null) return;
    final added = await widget.onAddMenuItem(
      name: _menuNameController.text.trim(),
      description: _menuDescriptionController.text.trim(),
      price: price,
    );
    if (!added || !mounted) return;
    _menuNameController.clear();
    _menuDescriptionController.clear();
    _menuPriceController.clear();
  }

  Future<void> _handleAddImage() async {
    final added = await widget.onAddImage(_imageUrlController.text.trim());
    if (!added || !mounted) return;
    _imageUrlController.clear();
  }

  Future<void> _handleUpdatePrice() async {
    await widget.onUpdatePrice(_priceRangeController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final restaurant = widget.selectedRestaurant;
    final campaignHealth = _campaignDraftHealth(
      title: _campaignTitleController.text,
      description: _campaignDescriptionController.text,
      discount: _campaignDiscountController.text,
      isHappyHour: widget.isCampaignHappyHour,
    );
    final draftHealth = _manageDraftHealth(
      priceRange: _priceRangeController.text,
      draftMenuCount: widget.draftMenu.length,
      draftImageCount: widget.draftImages.length,
      enabledAvailabilityCount:
          widget.draftAvailability.values.where((value) => value).length,
      pendingReplies:
          widget.reviews.where((review) => review.ownerReply.trim().isEmpty).length,
      hasSelectedRestaurant: restaurant != null,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final heroActionWidth =
            constraints.maxWidth >= 840 ? 280.0 : constraints.maxWidth - 32;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DashboardSection(
              icon: Icons.tune_outlined,
              tone: StatusBadgeTone.accent,
              title: loc.translate('ownerManageCenter'),
              subtitle: loc.translate('ownerManageCenterSubtitle'),
              action: SizedBox(
                width: heroActionWidth,
                child: DropdownButtonFormField<Restaurant>(
                  initialValue: restaurant,
                  style: const TextStyle(color: Colors.white),
                  dropdownColor: AppDesignSystem.surface,
                  iconEnabledColor: AppDesignSystem.primary,
                  decoration: InputDecoration(
                    labelText: loc.translate('ownerSelectRestaurant'),
                  ),
                  items: widget.restaurants
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(
                            '${item.name} - ${item.city}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: widget.onRestaurantChanged,
                ),
              ),
                  child: restaurant == null
                  ? EmptyStateCard(
                      icon: Icons.storefront_outlined,
                      title: loc.translate('ownerNoRestaurantSelected'),
                      subtitle: loc.translate('ownerSelectRestaurantHint'),
                      tone: StatusBadgeTone.neutral,
                    )
                  : _ManageHeroCard(restaurant: restaurant),
            ),
            const SizedBox(height: 24),
            if (restaurant != null) ...[
              _ManageDraftHealthCard(
                health: draftHealth,
                campaignHealth: campaignHealth,
              ),
              const SizedBox(height: 18),
            ],
            _OwnerExpandableSection(
              icon: Icons.campaign_outlined,
              tone: StatusBadgeTone.success,
              title: loc.translate('ownerCampaignManager'),
              summary: restaurant == null
                  ? null
                  : '${restaurant.campaigns.length}',
              initiallyExpanded: true,
              child: DashboardCard(
                child: Column(
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        StatusBadge(
                          label: campaignHealth.titleReady
                              ? loc.translate('ownerFieldReady')
                              : loc.translate('ownerCampaignTitleNeeded'),
                          tone: campaignHealth.titleReady
                              ? StatusBadgeTone.success
                              : StatusBadgeTone.warning,
                        ),
                        StatusBadge(
                          label: campaignHealth.descriptionReady
                              ? loc.translate('ownerFieldReady')
                              : loc.translate('ownerCampaignDescriptionNeeded'),
                          tone: campaignHealth.descriptionReady
                              ? StatusBadgeTone.success
                              : StatusBadgeTone.warning,
                        ),
                        StatusBadge(
                          label: campaignHealth.discountReady
                              ? loc.translate('ownerFieldOptionalReady')
                              : loc.translate('ownerCampaignDiscountOptional'),
                          tone: campaignHealth.discountReady
                              ? StatusBadgeTone.accent
                              : StatusBadgeTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _campaignTitleController,
                      decoration: InputDecoration(
                        labelText: loc.translate('ownerCampaignName'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _campaignDescriptionController,
                      minLines: 2,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: loc.translate('ownerCampaignDescription'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _campaignDiscountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: loc.translate('ownerCampaignDiscount'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      value: widget.isCampaignHappyHour,
                      contentPadding: EdgeInsets.zero,
                      title: Text(loc.translate('ownerHappyHourToggle')),
                      onChanged: widget.canManageSelectedRestaurant
                          ? widget.onCampaignHappyHourChanged
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed:
                            widget.isCreatingCampaign ||
                                    !widget.canManageSelectedRestaurant
                                ? null
                                : _handleCreateCampaign,
                        child: Text(
                          widget.isCreatingCampaign
                              ? loc.translate('ownerCampaignCreating')
                              : loc.translate('ownerCampaignCreate'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (restaurant != null && restaurant.campaigns.isNotEmpty)
                      ...restaurant.campaigns.map(
                        (campaign) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DashboardCard(
                            backgroundColor:
                                AppDesignSystem.surfaceMuted.withValues(alpha: 0.7),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                campaign.isHappyHour
                                    ? Icons.wb_sunny_outlined
                                    : Icons.local_offer_outlined,
                                color: AppDesignSystem.primary,
                              ),
                              title: Text(
                                campaign.discountPercent == null
                                    ? campaign.title
                                    : '${campaign.title} - ${campaign.discountPercent!.toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                campaign.description,
                                style: const TextStyle(
                                  color: AppDesignSystem.textMuted,
                                ),
                              ),
                              trailing: IconButton(
                                onPressed: widget.isDeletingCampaign
                                    ? null
                                    : () => widget.onDeleteCampaign(campaign),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      EmptyStateCard(
                        icon: Icons.campaign_outlined,
                        title: loc.translate('ownerCampaignNone'),
                        subtitle: loc.translate('ownerCampaignEmptyHint'),
                        tone: StatusBadgeTone.neutral,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            _OwnerExpandableSection(
              icon: Icons.restaurant_menu_outlined,
              tone: StatusBadgeTone.accent,
              title: loc.translate('ownerMenuMedia'),
              summary:
                  '${widget.draftMenu.length + widget.draftImages.length}',
              initiallyExpanded: true,
              child: MenuMediaManager(
                restaurant: restaurant,
                panelBuilder: ({required child, padding = const EdgeInsets.all(16)}) =>
                    DashboardCard(padding: padding, child: child),
                menuLineBuilder: _buildMenuLine,
                imageBuilder: _buildRestaurantImage,
                title: loc.translate('ownerMenuMedia'),
                emptySelectionHint: loc.translate('ownerSelectRestaurantFirst'),
                currentMenuTitle:
                    '${loc.translate('ownerCurrentMenu')} (${restaurant?.menu.length ?? 0})',
                menuEmptyLabel: loc.translate('ownerMenuEmpty'),
                currentImagesTitle: loc.translate('ownerCurrentImages'),
                imagesEmptyLabel: loc.translate('ownerImagesEmpty'),
                dashboardTitle: loc.translate('ownerMenuDashboardTitle'),
                liveMenuCountLabel: loc.translate('ownerMenuLiveCount'),
                liveImageCountLabel: loc.translate('ownerMenuImageCount'),
                draftCountLabel: loc.translate('ownerMenuDraftCount'),
                averagePriceLabel: loc.translate('ownerMenuAveragePrice'),
                latestMealLabel: loc.translate('ownerMenuLatestMeal'),
                latestMealEmptyLabel: loc.translate('ownerMenuLatestMealEmpty'),
                newMealTitle: loc.translate('ownerNewMeal'),
                mealNameLabel: loc.translate('ownerMealName'),
                mealPriceLabel: loc.translate('ownerMealPrice'),
                mealDescriptionLabel: loc.translate('ownerMealDescription'),
                plannedMealsTitle:
                    '${loc.translate('ownerPlannedMeals')} (${widget.draftMenu.length})',
                emptyDraftMealLabel: loc.translate('ownerNoDraftMeals'),
                clearPreviewLabel: loc.translate('ownerClearDraft'),
                addMealLabel: loc.translate('ownerAddMeal'),
                submitMenuLabel: loc.translate('ownerUpdateMenu'),
                newImageTitle: loc.translate('ownerNewImage'),
                imageUrlLabel: loc.translate('ownerImageUrl'),
                imageUrlHint: loc.translate('ownerImageUrlHint'),
                addPreviewLabel: loc.translate('ownerAddImage'),
                emptyDraftImageLabel: loc.translate('ownerNoDraftImages'),
                submitImagesLabel: loc.translate('ownerUpdateImages'),
                menuNameController: _menuNameController,
                menuPriceController: _menuPriceController,
                menuDescriptionController: _menuDescriptionController,
                imageUrlController: _imageUrlController,
                draftMenu: widget.draftMenu,
                draftImages: widget.draftImages,
                isSubmittingMenu: widget.isUpdatingMenu,
                isSubmittingImages: widget.isUpdatingImages,
                canManage: widget.canManageSelectedRestaurant,
                onAddMenuItem: _handleAddMenuItem,
                onSubmitMenu: widget.onSubmitMenu,
                onAddImage: _handleAddImage,
                onSubmitImages: widget.onSubmitImages,
                onClearDraftMenu: widget.onClearDraftMenu,
                onRemoveDraftMenuItem: widget.onRemoveDraftMenuItem,
                onRemoveDraftImage: widget.onRemoveDraftImage,
              ),
            ),
            const SizedBox(height: 18),
            _OwnerExpandableSection(
              icon: Icons.settings_suggest_outlined,
              tone: StatusBadgeTone.warning,
              title: loc.translate('ownerServiceControls'),
              summary:
                  '${widget.draftAvailability.values.where((value) => value).length}',
              child: DashboardCard(
                child: RestaurantServiceControls(
                  priceTitle: loc.translate('ownerPriceRange'),
                  priceController: _priceRangeController,
                  priceHint: loc.translate('ownerPriceHint'),
                  priceActionLabel: loc.translate('ownerUpdatePrice'),
                  isUpdatingPrice: widget.isUpdatingPrice,
                  onUpdatePrice: _handleUpdatePrice,
                  availabilityTitle: loc.translate('ownerAvailabilityTitle'),
                  availabilityEntries: widget.draftAvailability,
                  onAvailabilityChanged: (entry) =>
                      widget.onAvailabilityChanged(entry.key, entry.value),
                  availabilityActionLabel:
                      loc.translate('ownerUpdateAvailability'),
                  isUpdatingAvailability: widget.isUpdatingAvailability,
                  onUpdateAvailability: widget.onUpdateAvailability,
                  canManage: widget.canManageSelectedRestaurant,
                ),
              ),
            ),
            const SizedBox(height: 18),
            _OwnerExpandableSection(
              icon: Icons.reviews_outlined,
              tone: StatusBadgeTone.warning,
              title: loc.translate('ownerReviewInbox'),
              summary: '${widget.reviews.length}',
              child: _ReviewInbox(
                reviews: widget.reviews,
                isLoadingReviews: widget.isLoadingReviews,
                isUpdatingReviewReply: widget.isUpdatingReviewReply,
                onEditReviewReply: widget.onEditReviewReply,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRestaurantImage(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 110,
        height: 72,
        color: Colors.grey[200],
        child: AppNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          memCacheWidth: 220,
          errorWidget: const Center(child: Icon(Icons.broken_image, size: 28)),
          placeholder: const ShimmerLoading(
            height: 72,
            width: 110,
            borderRadius: BorderRadius.zero,
          ),
        ),
      ),
    );
  }

  Widget _buildMenuLine(BuildContext context, MenuItem item) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: textTheme.bodyLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppDesignSystem.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          StatusBadge(
            label: '${item.price.toStringAsFixed(2)} AZN',
            tone: StatusBadgeTone.accent,
          ),
        ],
      ),
    );
  }
}

Color _sectionToneColor(StatusBadgeTone tone) {
  switch (tone) {
    case StatusBadgeTone.success:
      return Colors.greenAccent.shade400;
    case StatusBadgeTone.warning:
      return Colors.orangeAccent;
    case StatusBadgeTone.neutral:
      return AppDesignSystem.textMuted;
    case StatusBadgeTone.danger:
      return Colors.redAccent;
    case StatusBadgeTone.accent:
      return AppDesignSystem.primary;
  }
}

class _OwnerExpandableSection extends StatelessWidget {
  const _OwnerExpandableSection({
    required this.title,
    required this.child,
    this.initiallyExpanded = false,
    this.summary,
    this.icon,
    this.tone = StatusBadgeTone.accent,
  });

  final String title;
  final Widget child;
  final bool initiallyExpanded;
  final String? summary;
  final IconData? icon;
  final StatusBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final toneColor = _sectionToneColor(tone);
    return DashboardCard(
      padding: EdgeInsets.zero,
      backgroundColor: AppDesignSystem.surfaceMuted.withValues(alpha: 0.34),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          collapsedIconColor: Colors.white,
          iconColor: toneColor,
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          title: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: toneColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: toneColor.withValues(alpha: 0.16)),
                  ),
                  child: Icon(icon, color: toneColor, size: 18),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              if (summary != null)
                StatusBadge(label: summary!, tone: tone),
            ],
          ),
          children: [child],
        ),
      ),
    );
  }
}

class _ManageHeroCard extends StatelessWidget {
  const _ManageHeroCard({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardCard(
      padding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFF3B4B8A), Color(0xFF12182B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: AppDesignSystem.borderSoft),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${restaurant.city} - ${restaurant.category} - ${restaurant.priceRange}',
                    style: const TextStyle(color: AppDesignSystem.textMuted),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      StatusBadge(
                        label: loc.translate(
                          'ownerMenuCountSummary',
                          args: {'count': '${restaurant.menu.length}'},
                        ),
                        tone: StatusBadgeTone.accent,
                      ),
                      StatusBadge(
                        label: loc.translate(
                          'ownerImageCountSummary',
                          args: {'count': '${restaurant.images.length}'},
                        ),
                        tone: StatusBadgeTone.success,
                      ),
                      StatusBadge(
                        label: '${restaurant.campaigns.length} ${loc.translate('ownerCampaignsCountShort')}',
                        tone: StatusBadgeTone.warning,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            StatusBadge(
              label: restaurant.isActive
                  ? loc.translate('ownerActive')
                  : loc.translate('ownerPaused'),
              tone: restaurant.isActive
                  ? StatusBadgeTone.success
                  : StatusBadgeTone.warning,
            ),
          ],
        ),
      ),
    );
  }
}

class _ManageDraftHealth {
  const _ManageDraftHealth({
    required this.menuState,
    required this.imageState,
    required this.priceState,
    required this.availabilityState,
    required this.reviewState,
  });

  final _HealthState menuState;
  final _HealthState imageState;
  final _HealthState priceState;
  final _HealthState availabilityState;
  final _HealthState reviewState;
}

class _CampaignDraftHealth {
  const _CampaignDraftHealth({
    required this.titleReady,
    required this.descriptionReady,
    required this.discountReady,
  });

  final bool titleReady;
  final bool descriptionReady;
  final bool discountReady;
}

enum _HealthState { strong, attention, idle }

class _ManageDraftHealthCard extends StatelessWidget {
  const _ManageDraftHealthCard({
    required this.health,
    required this.campaignHealth,
  });

  final _ManageDraftHealth health;
  final _CampaignDraftHealth campaignHealth;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.translate('ownerDraftHealthTitle'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            loc.translate('ownerDraftHealthSubtitle'),
            style: const TextStyle(color: AppDesignSystem.textMuted),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _healthBadge(
                context,
                label: loc.translate('ownerMenuMedia'),
                state: health.menuState,
              ),
              _healthBadge(
                context,
                label: loc.translate('ownerCurrentImages'),
                state: health.imageState,
              ),
              _healthBadge(
                context,
                label: loc.translate('ownerPriceRange'),
                state: health.priceState,
              ),
              _healthBadge(
                context,
                label: loc.translate('ownerAvailabilityTitle'),
                state: health.availabilityState,
              ),
              _healthBadge(
                context,
                label: loc.translate('ownerReviewInbox'),
                state: health.reviewState,
              ),
              StatusBadge(
                label: campaignHealth.titleReady && campaignHealth.descriptionReady
                    ? loc.translate('ownerCampaignReady')
                    : loc.translate('ownerCampaignNeedsSetup'),
                tone: campaignHealth.titleReady && campaignHealth.descriptionReady
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _healthBadge(
    BuildContext context, {
    required String label,
    required _HealthState state,
  }) {
    final loc = AppLocalizations.of(context)!;
    return StatusBadge(
      label: '$label: ${_healthLabel(loc, state)}',
      tone: _healthTone(state),
    );
  }

  String _healthLabel(AppLocalizations loc, _HealthState state) {
    switch (state) {
      case _HealthState.strong:
        return loc.translate('ownerHealthStrong');
      case _HealthState.attention:
        return loc.translate('ownerHealthAttention');
      case _HealthState.idle:
        return loc.translate('ownerHealthIdle');
    }
  }

  StatusBadgeTone _healthTone(_HealthState state) {
    switch (state) {
      case _HealthState.strong:
        return StatusBadgeTone.success;
      case _HealthState.attention:
        return StatusBadgeTone.warning;
      case _HealthState.idle:
        return StatusBadgeTone.neutral;
    }
  }
}

_CampaignDraftHealth _campaignDraftHealth({
  required String title,
  required String description,
  required String discount,
  required bool isHappyHour,
}) {
  return _CampaignDraftHealth(
    titleReady: title.trim().isNotEmpty,
    descriptionReady: description.trim().isNotEmpty,
    discountReady: discount.trim().isNotEmpty || isHappyHour,
  );
}

_ManageDraftHealth _manageDraftHealth({
  required String priceRange,
  required int draftMenuCount,
  required int draftImageCount,
  required int enabledAvailabilityCount,
  required int pendingReplies,
  required bool hasSelectedRestaurant,
}) {
  if (!hasSelectedRestaurant) {
    return const _ManageDraftHealth(
      menuState: _HealthState.idle,
      imageState: _HealthState.idle,
      priceState: _HealthState.idle,
      availabilityState: _HealthState.idle,
      reviewState: _HealthState.idle,
    );
  }
  return _ManageDraftHealth(
    menuState: draftMenuCount > 0 ? _HealthState.strong : _HealthState.attention,
    imageState: draftImageCount > 0 ? _HealthState.strong : _HealthState.attention,
    priceState: priceRange.trim().isNotEmpty ? _HealthState.strong : _HealthState.attention,
    availabilityState:
        enabledAvailabilityCount > 0 ? _HealthState.strong : _HealthState.attention,
    reviewState: pendingReplies == 0 ? _HealthState.strong : _HealthState.attention,
  );
}

class _ReviewInbox extends StatelessWidget {
  const _ReviewInbox({
    required this.reviews,
    required this.isLoadingReviews,
    required this.isUpdatingReviewReply,
    required this.onEditReviewReply,
  });

  final List<Review> reviews;
  final bool isLoadingReviews;
  final bool isUpdatingReviewReply;
  final ValueChanged<Review> onEditReviewReply;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (isLoadingReviews) {
      return const DashboardCard(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (reviews.isEmpty) {
      return EmptyStateCard(
        icon: Icons.reviews_outlined,
        title: loc.translate('ownerNoReviews'),
        subtitle: loc.translate('ownerNoReviewsHint'),
      );
    }

    return Column(
      children: reviews
          .map(
            (review) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DashboardCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            review.reviewer,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${review.rating}/5',
                          style: const TextStyle(
                            color: AppDesignSystem.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      review.comment,
                      style: const TextStyle(color: Colors.white),
                    ),
                    if (review.ownerReply.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        loc.translate(
                          'ownerCurrentReply',
                          args: {'reply': review.ownerReply},
                        ),
                        style: const TextStyle(color: AppDesignSystem.textMuted),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton(
                        onPressed: isUpdatingReviewReply
                            ? null
                            : () => onEditReviewReply(review),
                        child: Text(
                          isUpdatingReviewReply
                              ? loc.translate('ownerReplySaving')
                              : (review.ownerReply.trim().isEmpty
                                  ? loc.translate('ownerReplyWrite')
                                  : loc.translate('ownerReplyEdit')),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
