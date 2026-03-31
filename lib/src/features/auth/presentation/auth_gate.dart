import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/app_providers.dart';
import '../../../data/cities.dart';
import '../../../localization/app_localizations.dart';
import '../../../theme/app_design_system.dart';
import '../../../widgets/premium_motion.dart';
import '../../../widgets/premium_ui.dart';
import 'login_page.dart';

class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({
    super.key,
    required this.authenticatedBuilder,
  });

  final WidgetBuilder authenticatedBuilder;

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  static const _onboardingKey = 'seen_brand_onboarding';

  bool _isPreparingGate = true;
  bool _hasSeenOnboarding = false;

  @override
  void initState() {
    super.initState();
    _loadGateState();
  }

  Future<void> _loadGateState() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _hasSeenOnboarding = prefs.getBool(_onboardingKey) ?? false;
      _isPreparingGate = false;
    });
  }

  Future<void> _completeOnboarding({
    required String preferredCity,
    required List<String> interests,
  }) async {
    await ref.read(growthStoreProvider).saveOnboarding(
          preferredCity: preferredCity,
          interests: interests,
        );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
    if (!mounted) return;
    setState(() {
      _hasSeenOnboarding = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateChangesProvider);
    if (_isPreparingGate) {
      return const _BrandSplashScreen();
    }
    return authState.when(
      loading: () => const _BrandSplashScreen(),
      error: (error, _) => Scaffold(
        backgroundColor: AppDesignSystem.scaffoldDark,
        body: PremiumScaffoldBackground(
          child: Center(
            child: PremiumPanel(
              child: Text(
                '${AppLocalizations.of(context)!.translate('errorPrefix')} $error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
      data: (User? user) {
        if (user != null) {
          return Builder(builder: widget.authenticatedBuilder);
        }

        if (!_hasSeenOnboarding) {
          return _BrandOnboardingPage(onContinue: _completeOnboarding);
        }

        return const LoginPage();
      },
    );
  }
}

class _BrandSplashScreen extends StatelessWidget {
  const _BrandSplashScreen();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppDesignSystem.scaffoldDark,
      body: Stack(
        children: [
          Positioned(
            left: 28,
            top: 76,
            child: _DotGrid(
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: AnimatedReveal(
                delay: const Duration(milliseconds: 120),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      color: AppDesignSystem.surface,
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(color: AppDesignSystem.borderSoft),
                      boxShadow: const [
                        BoxShadow(
                          color: AppDesignSystem.shadowLight,
                          blurRadius: 28,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const _BrandMark(),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    loc.translate('brandName'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: AppDesignSystem.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    loc.translate('brandTagline'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppDesignSystem.primary,
                    ),
                  ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandOnboardingPage extends StatefulWidget {
  const _BrandOnboardingPage({required this.onContinue});

  final Future<void> Function({
    required String preferredCity,
    required List<String> interests,
  }) onContinue;

  @override
  State<_BrandOnboardingPage> createState() => _BrandOnboardingPageState();
}

class _BrandOnboardingPageState extends State<_BrandOnboardingPage> {
  static const _interestOptions = <String>[
    'Romantik',
    'Ailə',
    'Brunch',
    'Endirim',
    'Canlı musiqi',
    'Fine dining',
  ];

  late String _selectedCity;
  final Set<String> _selectedInterests = <String>{'Romantik', 'Brunch'};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedCity = cities.first.name;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppDesignSystem.scaffoldDark,
      body: PremiumScaffoldBackground(
        padding: EdgeInsets.zero,
        child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double cardHeight =
                (constraints.maxHeight * 0.44).clamp(320.0, 430.0).toDouble();
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 44),
                child: StaggeredRevealList(
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: _DotGrid(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      loc.translate('brandName'),
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        color: AppDesignSystem.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      loc.translate('onboardingTitle'),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      loc.translate('onboardingBody'),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      height: cardHeight,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppDesignSystem.surface,
                          borderRadius: BorderRadius.circular(34),
                          border: Border.all(color: AppDesignSystem.borderSoft),
                          image: const DecorationImage(
                            image: NetworkImage(
                              'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80',
                            ),
                            fit: BoxFit.cover,
                            colorFilter: ColorFilter.mode(
                              AppDesignSystem.overlayMedium,
                              BlendMode.darken,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: AppDesignSystem.primary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  loc.translate('onboardingBadge'),
                                  style: TextStyle(
                                    color: AppDesignSystem.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              _OnboardingFeature(
                                icon: Icons.map_outlined,
                                title: loc.translate('onboardingFeatureMapTitle'),
                                subtitle: loc.translate('onboardingFeatureMapBody'),
                              ),
                              const SizedBox(height: 12),
                              _OnboardingFeature(
                                icon: Icons.event_seat_outlined,
                                title: loc.translate('onboardingFeatureReserveTitle'),
                                subtitle: loc.translate('onboardingFeatureReserveBody'),
                              ),
                              const SizedBox(height: 12),
                              _OnboardingFeature(
                                icon: Icons.workspace_premium_outlined,
                                title: loc.translate('onboardingFeatureRewardsTitle'),
                                subtitle: loc.translate('onboardingFeatureRewardsBody'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _OnboardingPreferenceCard(
                      selectedCity: _selectedCity,
                      selectedInterests: _selectedInterests,
                      onCityChanged: (value) {
                        setState(() => _selectedCity = value);
                      },
                      onInterestToggle: (interest) {
                        setState(() {
                          if (_selectedInterests.contains(interest)) {
                            if (_selectedInterests.length > 1) {
                              _selectedInterests.remove(interest);
                            }
                          } else {
                            _selectedInterests.add(interest);
                          }
                        });
                      },
                      cityOptions: cities
                          .map((city) => city.name)
                          .toSet()
                          .take(8)
                          .toList(),
                      interestOptions: _interestOptions,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: ElevatedButton(
                        onPressed: _isSaving
                            ? null
                            : () async {
                                setState(() => _isSaving = true);
                                await widget.onContinue(
                                  preferredCity: _selectedCity,
                                  interests: _selectedInterests.toList(),
                                );
                                if (!mounted) return;
                                setState(() => _isSaving = false);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppDesignSystem.primary,
                          foregroundColor: AppDesignSystem.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: Text(
                          _isSaving
                              ? 'Hazırlanır...'
                              : loc.translate('onboardingEnterButton'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        ),
      ),
    );
  }
}

class _OnboardingPreferenceCard extends StatelessWidget {
  const _OnboardingPreferenceCard({
    required this.selectedCity,
    required this.selectedInterests,
    required this.onCityChanged,
    required this.onInterestToggle,
    required this.cityOptions,
    required this.interestOptions,
  });

  final String selectedCity;
  final Set<String> selectedInterests;
  final ValueChanged<String> onCityChanged;
  final ValueChanged<String> onInterestToggle;
  final List<String> cityOptions;
  final List<String> interestOptions;

  @override
  Widget build(BuildContext context) {
    return PremiumPanel(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sənin üçün feed hazırlayaq',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Sevdiyin şəhəri və maraq dairəni seç. Ana səhifədə daha ağıllı təkliflər görəcəksən.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.76),
                ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: selectedCity,
            decoration: InputDecoration(
              labelText: 'Əsas şəhər',
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
            ),
            dropdownColor: AppDesignSystem.surface,
            style: const TextStyle(color: Colors.white),
            items: cityOptions
                .map(
                  (city) => DropdownMenuItem<String>(
                    value: city,
                    child: Text(city),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) onCityChanged(value);
            },
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: interestOptions.map((interest) {
              final selected = selectedInterests.contains(interest);
              return FilterChip(
                label: Text(interest),
                selected: selected,
                selectedColor: AppDesignSystem.primary.withValues(alpha: 0.22),
                backgroundColor: Colors.white.withValues(alpha: 0.05),
                side: BorderSide(
                  color: selected
                      ? AppDesignSystem.primary
                      : AppDesignSystem.borderSoft,
                ),
                checkmarkColor: AppDesignSystem.primary,
                labelStyle: TextStyle(
                  color: selected ? AppDesignSystem.primary : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => onInterestToggle(interest),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: AppDesignSystem.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        Text(
          'G',
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
            color: AppDesignSystem.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _OnboardingFeature extends StatelessWidget {
  const _OnboardingFeature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface.withValues(alpha: 0.67),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppDesignSystem.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.76),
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

class _DotGrid extends StatelessWidget {
  const _DotGrid({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: List.generate(
          100,
          (_) => Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

