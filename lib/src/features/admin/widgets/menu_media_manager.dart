import 'package:flutter/material.dart';

import '../../../models/menu_item.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';

class MenuMediaManager extends StatelessWidget {
  const MenuMediaManager({
    super.key,
    required this.restaurant,
    required this.panelBuilder,
    required this.menuLineBuilder,
    required this.imageBuilder,
    required this.title,
    required this.emptySelectionHint,
    required this.currentMenuTitle,
    required this.menuEmptyLabel,
    required this.currentImagesTitle,
    required this.imagesEmptyLabel,
    required this.dashboardTitle,
    required this.liveMenuCountLabel,
    required this.liveImageCountLabel,
    required this.draftCountLabel,
    required this.averagePriceLabel,
    required this.latestMealLabel,
    required this.latestMealEmptyLabel,
    required this.newMealTitle,
    required this.mealNameLabel,
    required this.mealPriceLabel,
    required this.mealDescriptionLabel,
    required this.plannedMealsTitle,
    required this.emptyDraftMealLabel,
    required this.clearPreviewLabel,
    required this.addMealLabel,
    required this.submitMenuLabel,
    required this.newImageTitle,
    required this.imageUrlLabel,
    required this.imageUrlHint,
    required this.addPreviewLabel,
    required this.emptyDraftImageLabel,
    required this.submitImagesLabel,
    required this.menuNameController,
    required this.menuPriceController,
    required this.menuDescriptionController,
    required this.imageUrlController,
    required this.draftMenu,
    required this.draftImages,
    required this.isSubmittingMenu,
    required this.isSubmittingImages,
    required this.canManage,
    required this.onAddMenuItem,
    required this.onSubmitMenu,
    required this.onAddImage,
    required this.onSubmitImages,
    required this.onClearDraftMenu,
    required this.onRemoveDraftMenuItem,
    required this.onRemoveDraftImage,
  });

  final Restaurant? restaurant;
  final Widget Function({
    required Widget child,
    EdgeInsetsGeometry padding,
  }) panelBuilder;
  final Widget Function(BuildContext context, MenuItem item) menuLineBuilder;
  final Widget Function(String url) imageBuilder;
  final String title;
  final String emptySelectionHint;
  final String currentMenuTitle;
  final String menuEmptyLabel;
  final String currentImagesTitle;
  final String imagesEmptyLabel;
  final String dashboardTitle;
  final String liveMenuCountLabel;
  final String liveImageCountLabel;
  final String draftCountLabel;
  final String averagePriceLabel;
  final String latestMealLabel;
  final String latestMealEmptyLabel;
  final String newMealTitle;
  final String mealNameLabel;
  final String mealPriceLabel;
  final String mealDescriptionLabel;
  final String plannedMealsTitle;
  final String emptyDraftMealLabel;
  final String clearPreviewLabel;
  final String addMealLabel;
  final String submitMenuLabel;
  final String newImageTitle;
  final String imageUrlLabel;
  final String imageUrlHint;
  final String addPreviewLabel;
  final String emptyDraftImageLabel;
  final String submitImagesLabel;
  final TextEditingController menuNameController;
  final TextEditingController menuPriceController;
  final TextEditingController menuDescriptionController;
  final TextEditingController imageUrlController;
  final List<MenuItem> draftMenu;
  final List<String> draftImages;
  final bool isSubmittingMenu;
  final bool isSubmittingImages;
  final bool canManage;
  final VoidCallback onAddMenuItem;
  final VoidCallback onSubmitMenu;
  final VoidCallback onAddImage;
  final VoidCallback onSubmitImages;
  final VoidCallback onClearDraftMenu;
  final ValueChanged<MenuItem> onRemoveDraftMenuItem;
  final ValueChanged<String> onRemoveDraftImage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final allMenuItems = [
      ...?restaurant?.menu,
      ...draftMenu,
    ];
    final latestMeal = draftMenu.isNotEmpty
        ? draftMenu.last
        : (restaurant != null && restaurant!.menu.isNotEmpty
            ? restaurant!.menu.last
            : null);
    final averagePrice = allMenuItems.isEmpty
        ? null
        : allMenuItems
                .map((item) => item.price)
                .reduce((value, element) => value + element) /
            allMenuItems.length;
    final menuHealth = _MenuHealthState.fromCount(restaurant!.menu.length);
    final imageHealth = _MenuHealthState.fromImageCount(restaurant!.images.length);
    final recommendation = _buildRecommendation(
      menuCount: restaurant!.menu.length,
      imageCount: restaurant!.images.length,
      draftCount: draftMenu.length + draftImages.length,
    );
    return panelBuilder(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            if (restaurant == null)
              Text(emptySelectionHint)
            else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppDesignSystem.borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dashboardTitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.small),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MenuHealthBadge(
                          label: menuHealth.label,
                          color: menuHealth.color,
                        ),
                        _MenuHealthBadge(
                          label: imageHealth.label,
                          color: imageHealth.color,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      recommendation,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppDesignSystem.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.small),
                    Row(
                      children: [
                        Expanded(
                          child: _MenuDashboardStat(
                            label: liveMenuCountLabel,
                            value: '${restaurant!.menu.length}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MenuDashboardStat(
                            label: liveImageCountLabel,
                            value: '${restaurant!.images.length}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MenuDashboardStat(
                            label: draftCountLabel,
                            value: '${draftMenu.length + draftImages.length}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MenuDashboardStat(
                            label: averagePriceLabel,
                            value: averagePrice == null
                                ? '0 AZN'
                                : '${averagePrice.toStringAsFixed(1)} AZN',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: _MenuDashboardHighlight(
                            label: latestMealLabel,
                            value: latestMeal?.name ?? latestMealEmptyLabel,
                            subtitle: latestMeal == null
                                ? null
                                : '${latestMeal.price.toStringAsFixed(1)} AZN',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Text(
                currentMenuTitle,
                style: textTheme.titleMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.small),
              restaurant!.menu.isEmpty
                  ? Text(menuEmptyLabel)
                  : Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.02),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppDesignSystem.borderSoft),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: restaurant!.menu.length,
                        itemBuilder: (context, index) =>
                            menuLineBuilder(context, restaurant!.menu[index]),
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.small),
                      ),
                    ),
              const SizedBox(height: AppSpacing.medium),
            ],
            const SizedBox(height: AppSpacing.small),
            Text(
              currentImagesTitle,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            if (restaurant == null || restaurant!.images.isEmpty)
              Text(imagesEmptyLabel)
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: restaurant!.images.map(imageBuilder).toList(),
              ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              newMealTitle,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: menuNameController,
                    enabled: canManage,
                    decoration: InputDecoration(labelText: mealNameLabel),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: menuPriceController,
                    enabled: canManage,
                    decoration: InputDecoration(labelText: mealPriceLabel),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
              ],
            ),
            TextField(
              controller: menuDescriptionController,
              enabled: canManage,
              decoration: InputDecoration(labelText: mealDescriptionLabel),
              maxLines: 2,
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(plannedMealsTitle, style: textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.small),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: draftMenu.isEmpty
                  ? [
                      Chip(
                        label: Text(
                          emptyDraftMealLabel,
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ]
                  : draftMenu
                        .map(
                          (menuItem) => InputChip(
                            label: Text(
                              '${menuItem.name} (${menuItem.price.toStringAsFixed(1)} ₼)',
                            ),
                            onDeleted: canManage
                                ? () => onRemoveDraftMenuItem(menuItem)
                                : null,
                          ),
                        )
                        .toList(),
            ),
            if (draftMenu.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: canManage ? onClearDraftMenu : null,
                  child: Text(clearPreviewLabel),
                ),
              ),
            const SizedBox(height: AppSpacing.small),
            Row(
              children: [
                ElevatedButton(
                  onPressed: canManage ? onAddMenuItem : null,
                  child: Text(addMealLabel),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: canManage && !isSubmittingMenu ? onSubmitMenu : null,
                  child: isSubmittingMenu
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(submitMenuLabel),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              newImageTitle,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: imageUrlController,
                    enabled: canManage,
                    decoration: InputDecoration(
                      labelText: imageUrlLabel,
                      hintText: imageUrlHint,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: canManage ? onAddImage : null,
                  child: Text(addPreviewLabel),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: draftImages.isEmpty
                  ? [
                      Chip(
                        label: Text(
                          emptyDraftImageLabel,
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ]
                  : draftImages
                        .map(
                          (imageUrl) => InputChip(
                            label: Text(imageUrl),
                            onDeleted: canManage
                                ? () => onRemoveDraftImage(imageUrl)
                                : null,
                          ),
                        )
                        .toList(),
            ),
            const SizedBox(height: AppSpacing.small),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: canManage && !isSubmittingImages ? onSubmitImages : null,
                child: isSubmittingImages
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(submitImagesLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildRecommendation({
    required int menuCount,
    required int imageCount,
    required int draftCount,
  }) {
    if (menuCount < 4) {
      return 'Menyu hissəsini gücləndirmək üçün ən azı 3 yeni yemək əlavə et.';
    }
    if (imageCount < 2) {
      return 'Vizual görünüşü yaxşılaşdırmaq üçün ən azı 2 yeni şəkil əlavə et.';
    }
    if (draftCount > 0) {
      return 'Hazır draft dəyişikliklərin var, onları yadda saxlayıb menyunu yenilə.';
    }
    return 'Menyu bölməsi sağlam görünür, indi kampaniya və qiymət hissəsini optimallaşdırmaq olar.';
  }
}

class _MenuDashboardStat extends StatelessWidget {
  const _MenuDashboardStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppDesignSystem.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuDashboardHighlight extends StatelessWidget {
  const _MenuDashboardHighlight({
    required this.label,
    required this.value,
    this.subtitle,
  });

  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppDesignSystem.primary.withValues(alpha: 0.16),
            Colors.white.withValues(alpha: 0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: AppDesignSystem.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: textTheme.bodySmall?.copyWith(
                color: AppDesignSystem.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MenuHealthBadge extends StatelessWidget {
  const _MenuHealthBadge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MenuHealthState {
  const _MenuHealthState({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  factory _MenuHealthState.fromCount(int count) {
    if (count >= 8) {
      return const _MenuHealthState(
        label: 'Menyu güclüdür',
        color: Colors.greenAccent,
      );
    }
    if (count >= 4) {
      return const _MenuHealthState(
        label: 'Menyu orta səviyyədədir',
        color: Colors.amber,
      );
    }
    return const _MenuHealthState(
      label: 'Menyu zəifdir',
      color: Colors.orangeAccent,
    );
  }

  factory _MenuHealthState.fromImageCount(int count) {
    if (count >= 5) {
      return const _MenuHealthState(
        label: 'Şəkillər güclüdür',
        color: Colors.greenAccent,
      );
    }
    if (count >= 2) {
      return const _MenuHealthState(
        label: 'Şəkillər artırıla bilər',
        color: Colors.amber,
      );
    }
    return const _MenuHealthState(
      label: 'Şəkil azdır',
      color: Colors.orangeAccent,
    );
  }
}
