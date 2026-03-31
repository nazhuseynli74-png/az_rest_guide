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
              Text(
                currentMenuTitle,
                style: textTheme.titleMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.small),
              restaurant!.menu.isEmpty
                  ? Text(menuEmptyLabel)
                  : Column(
                      children: restaurant!.menu
                          .map((item) => menuLineBuilder(context, item))
                          .toList(),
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
}
