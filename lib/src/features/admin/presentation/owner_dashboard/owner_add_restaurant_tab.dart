import 'package:flutter/material.dart';

import '../../../../data/restaurant_submission_store.dart';
import '../../../../localization/app_localizations.dart';
import '../../../../theme/app_design_system.dart';
import 'widgets/dashboard_primitives.dart';

typedef OwnerAddRestaurantSubmit =
    Future<bool> Function({
      required String city,
      required String restaurant,
      required String category,
      required String address,
      required String phone,
      required String email,
    });

class OwnerAddRestaurantTab extends StatefulWidget {
  const OwnerAddRestaurantTab({
    super.key,
    this.initialCity,
    required this.recentSubmissions,
    required this.fcmToken,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final String? initialCity;
  final List<RestaurantSubmission> recentSubmissions;
  final String? fcmToken;
  final bool isSubmitting;
  final OwnerAddRestaurantSubmit onSubmit;

  @override
  State<OwnerAddRestaurantTab> createState() => _OwnerAddRestaurantTabState();
}

class _OwnerAddRestaurantTabState extends State<OwnerAddRestaurantTab> {
  final _formKey = GlobalKey<FormState>();
  final _cityFocusNode = FocusNode();
  final _restaurantFocusNode = FocusNode();
  final _categoryFocusNode = FocusNode();
  final _addressFocusNode = FocusNode();
  final _phoneFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  late final TextEditingController _cityController;
  late final TextEditingController _restaurantController;
  late final TextEditingController _categoryController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _cityController = TextEditingController(text: widget.initialCity ?? '');
    _restaurantController = TextEditingController();
    _categoryController = TextEditingController();
    _addressController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    for (final controller in _controllers) {
      controller.addListener(_handleFieldChanged);
    }
  }

  @override
  void didUpdateWidget(covariant OwnerAddRestaurantTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.initialCity ?? '') != (widget.initialCity ?? '') &&
        _cityController.text.trim().isEmpty) {
      _cityController.text = widget.initialCity ?? '';
    }
  }

  @override
  void dispose() {
    _cityFocusNode.dispose();
    _restaurantFocusNode.dispose();
    _categoryFocusNode.dispose();
    _addressFocusNode.dispose();
    _phoneFocusNode.dispose();
    _emailFocusNode.dispose();
    for (final controller in _controllers) {
      controller.removeListener(_handleFieldChanged);
      controller.dispose();
    }
    super.dispose();
  }

  List<TextEditingController> get _controllers => [
        _cityController,
        _restaurantController,
        _categoryController,
        _addressController,
        _phoneController,
        _emailController,
      ];

  void _handleFieldChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    final submitted = await widget.onSubmit(
      city: _cityController.text.trim(),
      restaurant: _restaurantController.text.trim(),
      category: _categoryController.text.trim(),
      address: _addressController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
    );
    if (!submitted || !mounted) return;
    _restaurantController.clear();
    _categoryController.clear();
    _addressController.clear();
    _phoneController.clear();
    _emailController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final loc = AppLocalizations.of(context)!;
        final isWide = constraints.maxWidth >= 960;
        final readiness = _addFormReadiness(
          city: _cityController.text,
          restaurant: _restaurantController.text,
          category: _categoryController.text,
          address: _addressController.text,
          phone: _phoneController.text,
          email: _emailController.text,
        );
        final heroSection = DashboardSection(
          icon: Icons.rocket_launch_outlined,
          tone: StatusBadgeTone.accent,
          title: loc.translate('ownerAddRestaurant'),
          subtitle: loc.translate('ownerAddRestaurantSubtitle'),
          child: Column(
            children: [
              _OwnerAddHero(
                submissionCount: widget.recentSubmissions.length,
                hasPushReady: widget.fcmToken != null,
              ),
              const SizedBox(height: 16),
              _OwnerAddStarterDashboard(
                readiness: readiness,
                submissionCount: widget.recentSubmissions.length,
                hasPushReady: widget.fcmToken != null,
              ),
            ],
          ),
        );
        final checklistSection = DashboardSection(
          icon: Icons.checklist_rtl_outlined,
          tone: StatusBadgeTone.warning,
          title: 'Nə daxil edilməlidir',
          subtitle: 'Panel boş qalmasın deyə əsas addımlar burada göstərilir.',
          child: _OwnerAddChecklist(
            onCityTap: () => _focusField(_cityFocusNode),
            onRestaurantTap: () => _focusField(_restaurantFocusNode),
            onAddressTap: () => _focusField(_addressFocusNode),
            onSubmitTap: _submit,
          ),
        );
        final formSection = DashboardSection(
          icon: Icons.fact_check_outlined,
          tone: StatusBadgeTone.success,
          title: loc.translate('ownerAddForm'),
          subtitle: loc.translate('ownerAddFormSubtitle'),
          child: DashboardCard(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _AddReadinessCard(readiness: readiness),
                  const SizedBox(height: 16),
                  _buildField(
                    _cityController,
                    loc,
                    loc.translate('ownerCityField'),
                    icon: Icons.location_city_outlined,
                    state: readiness.cityState,
                    focusNode: _cityFocusNode,
                  ),
                  const SizedBox(height: 12),
                  _buildField(
                    _restaurantController,
                    loc,
                    loc.translate('restaurantNameLabel'),
                    validatorMessage: loc.translate('adminRestaurantNameRequired'),
                    icon: Icons.storefront_outlined,
                    state: readiness.restaurantState,
                    focusNode: _restaurantFocusNode,
                  ),
                  const SizedBox(height: 12),
                  _buildField(
                    _categoryController,
                    loc,
                    loc.translate('categoryLabel'),
                    validatorMessage: loc.translate('adminCategoryRequired'),
                    icon: Icons.local_dining_outlined,
                    state: readiness.categoryState,
                    focusNode: _categoryFocusNode,
                  ),
                  const SizedBox(height: 12),
                  _buildField(
                    _addressController,
                    loc,
                    loc.translate('addressLabel'),
                    validatorMessage: loc.translate('addressLabel'),
                    icon: Icons.place_outlined,
                    state: readiness.addressState,
                    focusNode: _addressFocusNode,
                  ),
                  const SizedBox(height: 12),
                  _buildField(
                    _phoneController,
                    loc,
                    loc.translate('phoneLabel'),
                    icon: Icons.phone_outlined,
                    state: readiness.phoneState,
                    focusNode: _phoneFocusNode,
                  ),
                  const SizedBox(height: 12),
                  _buildField(
                    _emailController,
                    loc,
                    loc.translate('emailLabel'),
                    icon: Icons.alternate_email_outlined,
                    state: readiness.emailState,
                    focusNode: _emailFocusNode,
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: widget.isSubmitting ? null : _submit,
                      icon: Icon(
                        widget.isSubmitting
                            ? Icons.hourglass_top_rounded
                            : Icons.arrow_forward_rounded,
                      ),
                      label: Text(
                        widget.isSubmitting
                            ? loc.translate('ownerSubmitting')
                            : loc.translate('submitButton'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        final submissionsSection = DashboardSection(
          icon: Icons.history_outlined,
          tone: StatusBadgeTone.warning,
          title: loc.translate('ownerRecentSubmissions'),
          subtitle: loc.translate('ownerRecentSubmissionsSubtitle'),
          child: widget.recentSubmissions.isEmpty
              ? EmptyStateCard(
                  icon: Icons.storefront_outlined,
                  title: loc.translate('ownerNoSubmissionYet'),
                  subtitle: loc.translate('ownerNoSubmissionHint'),
                  tone: StatusBadgeTone.neutral,
                )
              : Column(
                  children: widget.recentSubmissions
                      .map(
                        (submission) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DashboardCard(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: AppDesignSystem.primary.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.assignment_turned_in_outlined,
                                    color: AppDesignSystem.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        submission.restaurant,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${submission.city} - ${submission.category}',
                                        style: const TextStyle(
                                          color: AppDesignSystem.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                StatusBadge(
                                  label: loc.translate('ownerSubmissionQueued'),
                                  tone: StatusBadgeTone.warning,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        );
        final pushSection = DashboardSection(
          icon: Icons.notifications_active_outlined,
          tone: StatusBadgeTone.accent,
          title: loc.translate('ownerPushStatus'),
          subtitle: loc.translate('ownerPushStatusSubtitle'),
          child: DashboardCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: (widget.fcmToken == null
                            ? Colors.orangeAccent
                            : AppDesignSystem.primary)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    widget.fcmToken == null
                        ? Icons.notifications_off_outlined
                        : Icons.notifications_active_outlined,
                    color: widget.fcmToken == null
                        ? Colors.orangeAccent
                        : AppDesignSystem.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.fcmToken == null
                            ? loc.translate('ownerPushPending')
                            : loc.translate('ownerPushReady'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.fcmToken == null
                            ? loc.translate('ownerNotifPushInactive')
                            : 'FCM token hazirdir: ${widget.fcmToken!.substring(0, widget.fcmToken!.length.clamp(0, 20).toInt())}...',
                        style: const TextStyle(color: AppDesignSystem.textMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge(
                  label: widget.fcmToken == null
                      ? loc.translate('ownerPushPendingShort')
                      : loc.translate('ownerPushReadyShort'),
                  tone: widget.fcmToken == null
                      ? StatusBadgeTone.warning
                      : StatusBadgeTone.success,
                ),
              ],
            ),
          ),
        );
        if (!isWide) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              heroSection,
              const SizedBox(height: 24),
              checklistSection,
              const SizedBox(height: 24),
              formSection,
              const SizedBox(height: 24),
              submissionsSection,
              const SizedBox(height: 24),
              pushSection,
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            heroSection,
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      checklistSection,
                      const SizedBox(height: 24),
                      submissionsSection,
                      const SizedBox(height: 24),
                      pushSection,
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 4,
                  child: formSection,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildField(
    TextEditingController controller,
    AppLocalizations loc,
    String label, {
    String? validatorMessage,
    IconData? icon,
    FocusNode? focusNode,
    _ReadinessState state = _ReadinessState.empty,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _readinessColor(state)),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        validator: validatorMessage == null
            ? null
            : (value) => (value == null || value.trim().isEmpty)
                ? validatorMessage
                : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: StatusBadge(
              label: _readinessLabel(loc, state),
              tone: _readinessTone(state),
            ),
          ),
          suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          border: InputBorder.none,
        ),
      ),
    );
  }

  void _focusField(FocusNode node) {
    FocusScope.of(context).requestFocus(node);
  }
}

enum _ReadinessState { ready, optional, empty }

class _AddFormReadiness {
  const _AddFormReadiness({
    required this.cityState,
    required this.restaurantState,
    required this.categoryState,
    required this.addressState,
    required this.phoneState,
    required this.emailState,
  });

  final _ReadinessState cityState;
  final _ReadinessState restaurantState;
  final _ReadinessState categoryState;
  final _ReadinessState addressState;
  final _ReadinessState phoneState;
  final _ReadinessState emailState;
}

class _AddReadinessCard extends StatelessWidget {
  const _AddReadinessCard({required this.readiness});

  final _AddFormReadiness readiness;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Container(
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
            loc.translate('ownerAddReadinessTitle'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            loc.translate('ownerAddReadinessSubtitle'),
            style: const TextStyle(color: AppDesignSystem.textMuted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label:
                    '${loc.translate('ownerCityField')}: ${_readinessLabel(loc, readiness.cityState)}',
                tone: _readinessTone(readiness.cityState),
              ),
              StatusBadge(
                label:
                    '${loc.translate('restaurantNameLabel')}: ${_readinessLabel(loc, readiness.restaurantState)}',
                tone: _readinessTone(readiness.restaurantState),
              ),
              StatusBadge(
                label:
                    '${loc.translate('categoryLabel')}: ${_readinessLabel(loc, readiness.categoryState)}',
                tone: _readinessTone(readiness.categoryState),
              ),
              StatusBadge(
                label:
                    '${loc.translate('addressLabel')}: ${_readinessLabel(loc, readiness.addressState)}',
                tone: _readinessTone(readiness.addressState),
              ),
              StatusBadge(
                label:
                    '${loc.translate('phoneLabel')}: ${_readinessLabel(loc, readiness.phoneState)}',
                tone: _readinessTone(readiness.phoneState),
              ),
              StatusBadge(
                label:
                    '${loc.translate('emailLabel')}: ${_readinessLabel(loc, readiness.emailState)}',
                tone: _readinessTone(readiness.emailState),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

_AddFormReadiness _addFormReadiness({
  required String city,
  required String restaurant,
  required String category,
  required String address,
  required String phone,
  required String email,
}) {
  _ReadinessState requiredState(String value) {
    return value.trim().isNotEmpty ? _ReadinessState.ready : _ReadinessState.empty;
  }

  _ReadinessState optionalState(String value) {
    return value.trim().isNotEmpty ? _ReadinessState.optional : _ReadinessState.empty;
  }

  return _AddFormReadiness(
    cityState: requiredState(city),
    restaurantState: requiredState(restaurant),
    categoryState: requiredState(category),
    addressState: requiredState(address),
    phoneState: optionalState(phone),
    emailState: optionalState(email),
  );
}

String _readinessLabel(AppLocalizations loc, _ReadinessState state) {
  switch (state) {
    case _ReadinessState.ready:
      return loc.translate('ownerFieldReady');
    case _ReadinessState.optional:
      return loc.translate('ownerFieldOptionalReady');
    case _ReadinessState.empty:
      return loc.translate('ownerFieldMissing');
  }
}

StatusBadgeTone _readinessTone(_ReadinessState state) {
  switch (state) {
    case _ReadinessState.ready:
      return StatusBadgeTone.success;
    case _ReadinessState.optional:
      return StatusBadgeTone.accent;
    case _ReadinessState.empty:
      return StatusBadgeTone.warning;
  }
}

Color _readinessColor(_ReadinessState state) {
  switch (state) {
    case _ReadinessState.ready:
      return Colors.greenAccent.withValues(alpha: 0.28);
    case _ReadinessState.optional:
      return AppDesignSystem.primary.withValues(alpha: 0.28);
    case _ReadinessState.empty:
      return Colors.orangeAccent.withValues(alpha: 0.28);
  }
}

class _OwnerAddHero extends StatelessWidget {
  const _OwnerAddHero({
    required this.submissionCount,
    required this.hasPushReady,
  });

  final int submissionCount;
  final bool hasPushReady;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: EdgeInsets.zero,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFF32417A), Color(0xFF151A2E)],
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
                    AppLocalizations.of(context)!.translate('ownerAddHeroTitle'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppLocalizations.of(context)!.translate('ownerAddHeroSubtitle'),
                    style: const TextStyle(color: AppDesignSystem.textMuted),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      StatusBadge(
                        label: AppLocalizations.of(context)!.translate(
                          'ownerSubmissionCount',
                          args: {'count': '$submissionCount'},
                        ),
                        tone: StatusBadgeTone.warning,
                      ),
                      StatusBadge(
                        label: hasPushReady
                            ? AppLocalizations.of(context)!.translate(
                                'ownerPushReadyShort',
                              )
                            : AppLocalizations.of(context)!.translate(
                                'ownerPushPendingShort',
                              ),
                        tone: hasPushReady
                            ? StatusBadgeTone.success
                            : StatusBadgeTone.warning,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.store_mall_directory_outlined,
                color: Colors.white,
                size: 30,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerAddStarterDashboard extends StatelessWidget {
  const _OwnerAddStarterDashboard({
    required this.readiness,
    required this.submissionCount,
    required this.hasPushReady,
  });

  final _AddFormReadiness readiness;
  final int submissionCount;
  final bool hasPushReady;

  int get _readyFields {
    final states = [
      readiness.cityState,
      readiness.restaurantState,
      readiness.categoryState,
      readiness.addressState,
      readiness.phoneState,
      readiness.emailState,
    ];
    return states.where((state) => state != _ReadinessState.empty).length;
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        SizedBox(
          width: 220,
          child: MetricTile(
            label: 'Hazır sahələr',
            value: '$_readyFields / 6',
            icon: Icons.rule_folder_outlined,
            delta: _readyFields >= 4 ? 'Yaxşı başlanğıc' : 'Doldurmağa davam et',
            deltaTone:
                _readyFields >= 4 ? StatusBadgeTone.success : StatusBadgeTone.warning,
          ),
        ),
        SizedBox(
          width: 220,
          child: MetricTile(
            label: 'Göndərişlər',
            value: '$submissionCount',
            icon: Icons.outbox_outlined,
            delta: submissionCount > 0 ? 'Aktiv tarixçə' : 'İlk göndəriş gözlənir',
            deltaTone:
                submissionCount > 0 ? StatusBadgeTone.accent : StatusBadgeTone.neutral,
          ),
        ),
        SizedBox(
          width: 220,
          child: MetricTile(
            label: 'Push statusu',
            value: hasPushReady ? 'Hazırdır' : 'Gözləyir',
            icon: Icons.notifications_active_outlined,
            delta: hasPushReady ? 'Bildirişlər aktivdir' : 'Token gözlənilir',
            deltaTone:
                hasPushReady ? StatusBadgeTone.success : StatusBadgeTone.warning,
          ),
        ),
      ],
    );
  }
}

class _OwnerAddChecklist extends StatelessWidget {
  const _OwnerAddChecklist({
    required this.onCityTap,
    required this.onRestaurantTap,
    required this.onAddressTap,
    required this.onSubmitTap,
  });

  final VoidCallback onCityTap;
  final VoidCallback onRestaurantTap;
  final VoidCallback onAddressTap;
  final VoidCallback onSubmitTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ChecklistTile(
          step: '1',
          title: 'Şəhəri daxil et',
          subtitle: 'Restoranın yerləşdiyi şəhəri və ya rayonu yaz.',
          onTap: onCityTap,
        ),
        const SizedBox(height: 12),
        _ChecklistTile(
          step: '2',
          title: 'Restoran adını və kateqoriyanı yaz',
          subtitle: 'Müştərinin görəcəyi əsas təqdimat buradan başlayır.',
          onTap: onRestaurantTap,
        ),
        const SizedBox(height: 12),
        _ChecklistTile(
          step: '3',
          title: 'Ünvan və əlaqə əlavə et',
          subtitle: 'Telefon və email opsionaldır, amma paneli daha dolu göstərir.',
          onTap: onAddressTap,
        ),
        const SizedBox(height: 12),
        _ChecklistTile(
          step: '4',
          title: 'Göndər və idarəyə keç',
          subtitle: 'Göndərişdən sonra menyu, şəkil və kampaniya hissəsi açılır.',
          onTap: onSubmitTap,
        ),
      ],
    );
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String step;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: DashboardCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppDesignSystem.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                step,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(color: AppDesignSystem.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_rounded,
              color: AppDesignSystem.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
