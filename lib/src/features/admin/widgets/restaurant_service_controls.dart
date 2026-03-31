import 'package:flutter/material.dart';

import '../../../theme/app_design_system.dart';

class RestaurantServiceControls extends StatelessWidget {
  const RestaurantServiceControls({
    super.key,
    required this.priceTitle,
    required this.priceController,
    required this.priceHint,
    required this.priceActionLabel,
    required this.isUpdatingPrice,
    required this.onUpdatePrice,
    required this.availabilityTitle,
    required this.availabilityEntries,
    required this.onAvailabilityChanged,
    required this.availabilityActionLabel,
    required this.isUpdatingAvailability,
    required this.onUpdateAvailability,
    this.canManage = true,
  });

  final String priceTitle;
  final TextEditingController priceController;
  final String priceHint;
  final String priceActionLabel;
  final bool isUpdatingPrice;
  final VoidCallback onUpdatePrice;
  final String availabilityTitle;
  final Map<String, bool> availabilityEntries;
  final ValueChanged<MapEntry<String, bool>> onAvailabilityChanged;
  final String availabilityActionLabel;
  final bool isUpdatingAvailability;
  final VoidCallback onUpdateAvailability;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w700,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(priceTitle, style: titleStyle),
        const SizedBox(height: 10),
        TextField(
          controller: priceController,
          enabled: canManage && !isUpdatingPrice,
          decoration: InputDecoration(
            labelText: priceHint,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: canManage && !isUpdatingPrice ? onUpdatePrice : null,
          child: Text(isUpdatingPrice ? 'Gonderilir...' : priceActionLabel),
        ),
        const SizedBox(height: 24),
        Text(availabilityTitle, style: titleStyle),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: availabilityEntries.entries
              .map(
                (entry) => FilterChip(
                  label: Text(entry.key),
                  selected: entry.value,
                  selectedColor: AppDesignSystem.primary.withValues(alpha: 0.16),
                  onSelected: canManage
                      ? (selected) => onAvailabilityChanged(
                          MapEntry(entry.key, selected),
                        )
                      : null,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: canManage && !isUpdatingAvailability
              ? onUpdateAvailability
              : null,
          child: Text(
            isUpdatingAvailability ? 'Gonderilir...' : availabilityActionLabel,
          ),
        ),
      ],
    );
  }
}
