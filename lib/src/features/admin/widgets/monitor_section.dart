import 'package:flutter/material.dart';

import '../../../data/api_monitor_store.dart';
import '../../../theme/app_design_system.dart';

class AdminMonitorSection extends StatelessWidget {
  const AdminMonitorSection({
    super.key,
    required this.title,
    required this.refreshTooltip,
    required this.resyncLabel,
    required this.retryLabel,
    required this.entries,
    required this.labels,
    required this.onRefresh,
    required this.onResync,
    required this.onRetry,
    required this.formatTimestamp,
    required this.panelBuilder,
  });

  final String title;
  final String refreshTooltip;
  final String resyncLabel;
  final String retryLabel;
  final Map<String, ApiMonitorEntry> entries;
  final Map<String, String> labels;
  final VoidCallback onRefresh;
  final VoidCallback onResync;
  final VoidCallback onRetry;
  final String Function(DateTime timestamp) formatTimestamp;
  final Widget Function({
    required Widget child,
    EdgeInsetsGeometry padding,
  }) panelBuilder;

  @override
  Widget build(BuildContext context) {
    final cards = labels.entries
        .map((entry) {
          final stats = entries[entry.key];
          return stats == null
              ? null
              : _AdminMonitorCard(
                  entry: stats,
                  label: entry.value,
                  retryLabel: retryLabel,
                  onRetry: onRetry,
                  formatTimestamp: formatTimestamp,
                  panelBuilder: panelBuilder,
                );
        })
        .whereType<Widget>()
        .toList();
    if (cards.isEmpty) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            IconButton(
              onPressed: onRefresh,
              icon: const Icon(Icons.sync),
              tooltip: refreshTooltip,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.small),
        Wrap(
          spacing: AppSpacing.small,
          runSpacing: AppSpacing.small,
          children: cards,
        ),
        const SizedBox(height: AppSpacing.small),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onResync,
                icon: const Icon(Icons.sync_alt),
                label: Text(resyncLabel),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AdminMonitorCard extends StatelessWidget {
  const _AdminMonitorCard({
    required this.entry,
    required this.label,
    required this.retryLabel,
    required this.onRetry,
    required this.formatTimestamp,
    required this.panelBuilder,
  });

  final ApiMonitorEntry entry;
  final String label;
  final String retryLabel;
  final VoidCallback onRetry;
  final String Function(DateTime timestamp) formatTimestamp;
  final Widget Function({
    required Widget child,
    EdgeInsetsGeometry padding,
  }) panelBuilder;

  @override
  Widget build(BuildContext context) {
    final success = entry.success;
    final color = success ? Colors.green : Colors.redAccent;
    return SizedBox(
      width: 220,
      child: panelBuilder(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    success ? Icons.check_circle : Icons.error_outline,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                entry.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFFD1C19B)),
              ),
              const SizedBox(height: 6),
              Text(
                formatTimestamp(entry.updatedAt),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFFD1C19B)),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onRetry,
                  child: Text(retryLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
