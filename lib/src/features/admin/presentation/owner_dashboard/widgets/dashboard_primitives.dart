import 'package:flutter/material.dart';

import '../../../../../theme/app_design_system.dart';
import '../../../../../widgets/shimmer_loading.dart';

enum StatusBadgeTone { success, warning, neutral, danger, accent }

class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppDesignSystem.borderSoft),
        boxShadow: const [
          BoxShadow(
            color: AppDesignSystem.shadowSubtle,
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class DashboardSection extends StatelessWidget {
  const DashboardSection({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.icon,
    this.tone = StatusBadgeTone.accent,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final IconData? icon;
  final StatusBadgeTone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final toneColor = _statusToneColor(tone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (icon != null) ...[
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: toneColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: toneColor.withValues(alpha: 0.18)),
                      ),
                      child: Icon(icon, color: toneColor, size: 20),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppDesignSystem.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (action != null) action!,
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.delta,
    this.deltaTone = StatusBadgeTone.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? delta;
  final StatusBadgeTone deltaTone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DashboardCard(
      padding: const EdgeInsets.all(18),
      backgroundColor: AppDesignSystem.surfaceMuted.withValues(alpha: 0.72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppDesignSystem.primary.withValues(alpha: 0.14),
            ),
            child: Icon(icon, color: AppDesignSystem.primary),
          ),
          const SizedBox(height: 18),
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: AppDesignSystem.textMuted,
            ),
          ),
          if (delta != null) ...[
            const SizedBox(height: 10),
            StatusBadge(label: delta!, tone: deltaTone),
          ],
        ],
      ),
    );
  }
}

class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DashboardCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppDesignSystem.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(
              color: AppDesignSystem.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.tone = StatusBadgeTone.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final StatusBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final toneColor = _statusToneColor(tone);
    return DashboardCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  toneColor.withValues(alpha: 0.24),
                  toneColor.withValues(alpha: 0.06),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: toneColor.withValues(alpha: 0.16)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: toneColor.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 14,
                  right: 14,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: toneColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                Icon(icon, color: toneColor, size: 28),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppDesignSystem.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
  });

  final String label;
  final StatusBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final color = _statusToneColor(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

}

Color _statusToneColor(StatusBadgeTone tone) {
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

class DashboardSkeletonCard extends StatelessWidget {
  const DashboardSkeletonCard({
    super.key,
    this.height = 140,
  });

  final double height;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerLoading(height: 18, width: 90),
          const SizedBox(height: 14),
          ShimmerLoading(
            height: height - 52,
            borderRadius: BorderRadius.circular(16),
          ),
        ],
      ),
    );
  }
}

class DashboardLoadingView extends StatelessWidget {
  const DashboardLoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const DashboardSkeletonCard(height: 180),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: const [
            SizedBox(width: 220, child: DashboardSkeletonCard(height: 130)),
            SizedBox(width: 220, child: DashboardSkeletonCard(height: 130)),
            SizedBox(width: 220, child: DashboardSkeletonCard(height: 130)),
            SizedBox(width: 220, child: DashboardSkeletonCard(height: 130)),
          ],
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: const [
            SizedBox(width: 320, child: DashboardSkeletonCard(height: 260)),
            SizedBox(width: 320, child: DashboardSkeletonCard(height: 260)),
            SizedBox(width: 320, child: DashboardSkeletonCard(height: 260)),
          ],
        ),
      ],
    );
  }
}
