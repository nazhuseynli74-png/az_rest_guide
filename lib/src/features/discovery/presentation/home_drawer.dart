import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:az_rest_guide/src/app/app_providers.dart';
import 'package:az_rest_guide/src/data/accessibility_store.dart';
import 'package:az_rest_guide/src/features/admin/admin.dart';
import 'package:az_rest_guide/src/features/discovery/discovery.dart';
import 'package:az_rest_guide/src/features/profile/profile.dart';
import 'package:az_rest_guide/src/localization/app_localizations.dart';
import 'package:az_rest_guide/src/theme/app_design_system.dart';

class HomeAppDrawer extends ConsumerWidget {
  const HomeAppDrawer({super.key});

  Widget _ordersBadge(
    int count, {
    required Color backgroundColor,
    required Color foregroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x332C2213),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: foregroundColor,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _drawerTile({
    required IconData icon,
    required Widget title,
    Widget? subtitle,
    Widget? trailing,
    required VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: ListTile(
        tileColor: const Color(0xFF1D1A17),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        iconColor: AppDesignSystem.primary,
        textColor: const Color(0xFFF7EBCB),
        dense: true,
        visualDensity: const VisualDensity(vertical: -2),
        minLeadingWidth: 24,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: Icon(icon),
        title: title,
        subtitle: subtitle,
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  String _themeLabel(AppLocalizations loc, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.dark:
        return loc.translate('themeDark');
      case ThemeMode.system:
        return loc.translate('themeSystem');
      case ThemeMode.light:
        return loc.translate('themeLight');
    }
  }

  Future<void> _showLanguagePicker(
    BuildContext context,
    WidgetRef ref,
    Locale selectedLocale,
    AppLocalizations loc,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(loc.translate('languageLabel')),
                subtitle: Text(
                  loc.translate(
                    AppLocalizations.languageKey(selectedLocale),
                  ),
                ),
              ),
              ...AppLocalizations.supportedLocales.map((locale) {
                final isSelected = locale == selectedLocale;
                return ListTile(
                  leading: Icon(
                    isSelected ? Icons.check_circle : Icons.language_outlined,
                  ),
                  title: Text(
                    loc.translate(AppLocalizations.languageKey(locale)),
                  ),
                  trailing: isSelected ? const Icon(Icons.check) : null,
                  onTap: () {
                    ref.read(localeControllerProvider.notifier).setLocale(locale);
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          loc.translate(
                            'languageChanged',
                            args: {
                              'language': loc.translate(
                                AppLocalizations.languageKey(locale),
                              ),
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showThemeModePicker(
    BuildContext context,
    WidgetRef ref,
    ThemeMode themeMode,
    AppLocalizations loc,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.translate('themeModeLabel'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  _themeLabel(loc, themeMode),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text(loc.translate('themeSystem')),
                        icon: const Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text(loc.translate('themeLight')),
                        icon: const Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text(loc.translate('themeDark')),
                        icon: const Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) {
                      final mode = selection.first;
                      ref.read(themeModeControllerProvider.notifier).setThemeMode(mode);
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAccessibilitySheet(
    BuildContext context,
    WidgetRef ref,
    AccessibilitySettings settings,
    AppLocalizations loc,
  ) async {
    double tempScale = settings.textScale;
    bool tempHighContrast = settings.highContrast;
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.translate('accessibilityLabel'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Text(loc.translate('textSizeLabel')),
                    Slider(
                      value: tempScale,
                      min: 1,
                      max: 1.4,
                      divisions: 4,
                      label: tempScale.toStringAsFixed(1),
                      onChanged: (value) => setSheetState(() => tempScale = value),
                    ),
                    SwitchListTile.adaptive(
                      value: tempHighContrast,
                      contentPadding: EdgeInsets.zero,
                      title: Text(loc.translate('highContrastLabel')),
                      onChanged: (value) => setSheetState(() => tempHighContrast = value),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          ref.read(accessibilityControllerProvider.notifier).setSettings(
                                AccessibilitySettings(
                                  textScale: tempScale,
                                  highContrast: tempHighContrast,
                                ),
                              );
                          Navigator.of(context).pop();
                        },
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context)!;
    final userRole = ref.watch(currentUserRoleProvider).valueOrNull ?? AppUserRole.guest;
    final locale = ref.watch(localeControllerProvider);
    final themeMode = ref.watch(themeModeControllerProvider);
    final accessibility = ref.watch(accessibilityControllerProvider);
    final paymentHistory = ref.watch(paymentHistoryProvider);
    final orderCount = paymentHistory.maybeWhen(
      data: (payments) => payments
          .where(
            (payment) =>
                payment.type == 'food_order' &&
                payment.status != 'failed' &&
                payment.status != 'canceled',
          )
          .length,
      orElse: () => 0,
    );
    final activeOrderCount = paymentHistory.maybeWhen(
      data: (payments) => payments
          .where(
            (payment) =>
                payment.type == 'food_order' &&
                (payment.status == 'pending' || payment.status == 'processing'),
          )
          .length,
      orElse: () => 0,
    );
    return Drawer(
      backgroundColor: const Color(0xFF12110F),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B1814),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF5E4B29)),
                ),
                child: Text(
                  loc.translate('drawerMenuLabel'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppDesignSystem.primary,
                  ),
                ),
              ),
            ),
            _drawerTile(
              icon: Icons.home_outlined,
              title: Text(loc.translate('drawerCities')),
              onTap: () => Navigator.of(context).pop(),
            ),
            _drawerTile(
              icon: Icons.person_outline,
              title: Text(loc.translate('drawerProfile')),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfilePage()),
                );
              },
            ),
            _drawerTile(
              icon: Icons.smart_toy_outlined,
              title: Text(loc.translate('aiChatTitle')),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AiChatPage()),
                );
              },
            ),
            _drawerTile(
              icon: Icons.storefront_outlined,
              title: Text(loc.translate('ownerDashboardTitle')),
              subtitle: Text(
                userRole == AppUserRole.owner || userRole == AppUserRole.admin
                    ? loc.translate('ownerAddRestaurantSubtitle')
                    : loc.translate('ownerAccessDenied'),
                style: const TextStyle(color: Color(0xFFB9A98C)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OwnerDashboardPage()),
                );
              },
            ),
            _drawerTile(
              icon: Icons.admin_panel_settings,
              title: Text(loc.translate('drawerAdmin')),
              subtitle: Text(
                userRole == AppUserRole.admin
                    ? loc.translate('adminDashboardTitle')
                    : loc.translate('adminOnlyPanel'),
                style: const TextStyle(color: Color(0xFFB9A98C)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminPanelPage()),
                );
              },
            ),
            if (userRole == AppUserRole.owner || userRole == AppUserRole.admin)
              _drawerTile(
                icon: Icons.support_agent_outlined,
                title: Text(loc.translate('navSupportInbox')),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SupportInboxPage()),
                  );
                },
              ),
            _drawerTile(
              icon: Icons.favorite,
              title: Text(loc.translate('drawerFavorites')),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FavoritesPage()),
                );
              },
            ),
            _drawerTile(
              icon: Icons.auto_awesome_outlined,
              title: Text(loc.translate('navGrowthHub')),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const GrowthCenterPage()),
                );
              },
            ),
            _drawerTile(
              icon: Icons.receipt_long_outlined,
              title: Text(loc.translate('navMyOrders')),
              trailing: activeOrderCount > 0
                  ? _ordersBadge(
                      activeOrderCount,
                      backgroundColor: const Color(0xFFE28B2D),
                      foregroundColor: Colors.white,
                    )
                  : orderCount > 0
                      ? _ordersBadge(
                          orderCount,
                          backgroundColor: AppDesignSystem.primary,
                          foregroundColor: const Color(0xFF16120D),
                        )
                      : null,
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MyOrdersPage()),
                );
              },
            ),
            _drawerTile(
              icon: Icons.workspace_premium_outlined,
              title: Text(loc.translate('navLoyaltyBonus')),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LoyaltyPage()),
                );
              },
            ),
            _drawerTile(
              icon: Icons.accessibility_new_outlined,
              title: Text(loc.translate('accessibilityLabel')),
              subtitle: Text(
                '${accessibility.textScale.toStringAsFixed(1)}x',
                style: const TextStyle(color: Color(0xFFD1C19B)),
              ),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFE2D7BA)),
              onTap: () => _showAccessibilitySheet(
                context,
                ref,
                accessibility,
                loc,
              ),
            ),
            _drawerTile(
              icon: Icons.logout,
              title: Text(loc.translate('signOutLabel')),
              onTap: () async {
                Navigator.of(context).pop();
                await ref.read(signOutUseCaseProvider).call();
              },
            ),
            _drawerTile(
              icon: themeMode == ThemeMode.dark
                  ? Icons.dark_mode_outlined
                  : themeMode == ThemeMode.system
                      ? Icons.brightness_auto_outlined
                      : Icons.light_mode_outlined,
              title: Text(loc.translate('themeModeLabel')),
              subtitle: Text(
                _themeLabel(loc, themeMode),
                style: const TextStyle(color: Color(0xFFD1C19B)),
              ),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFE2D7BA)),
              onTap: () => _showThemeModePicker(context, ref, themeMode, loc),
            ),
            _drawerTile(
              icon: Icons.language,
              title: Text(loc.translate('languageLabel')),
              subtitle: Text(
                loc.translate(
                  AppLocalizations.languageKey(locale),
                ),
                style: const TextStyle(color: Color(0xFFD1C19B)),
              ),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFE2D7BA)),
              onTap: () => _showLanguagePicker(context, ref, locale, loc),
            ),
          ],
        ),
      ),
    );
  }
}
