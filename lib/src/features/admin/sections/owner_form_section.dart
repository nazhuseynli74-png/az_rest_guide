import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/cities.dart';
import '../../../data/restaurant_submission_store.dart';
import '../../../localization/app_localizations.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../widgets/admin_shared_widgets.dart';

class OwnerFormSection extends ConsumerStatefulWidget {
  const OwnerFormSection({super.key, this.initialCity});
  final String? initialCity;

  @override
  ConsumerState<OwnerFormSection> createState() => _OwnerFormSectionState();
}

class _OwnerFormSectionState extends ConsumerState<OwnerFormSection> {
  static final _emailRegExp = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  static const _districtChipLimit = 6;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cityCtrl;
  final _districtCtrl = TextEditingController();
  final _restaurantCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _districtFocus = FocusNode();

  bool _isSubmitting = false;

  final List<String> _districtOptions = (() {
    final seen = <String>{};
    final opts = <String>[];
    for (final city in cities) {
      for (final district in city.districts) {
        if (seen.add(district)) opts.add(district);
      }
    }
    return opts;
  })();

  @override
  void initState() {
    super.initState();
    _cityCtrl = TextEditingController(text: widget.initialCity ?? '');
    _districtCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    _districtCtrl.dispose();
    _restaurantCtrl.dispose();
    _categoryCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _districtFocus.dispose();
    super.dispose();
  }

  Iterable<String> _filteredOptions(String input) {
    final q = input.trim().toLowerCase();
    if (q.isEmpty) return _districtOptions;
    return _districtOptions.where((o) => o.toLowerCase().contains(q));
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true) return;
    setState(() => _isSubmitting = true);

    final submission = RestaurantSubmission(
      restaurant: _restaurantCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      category: _categoryCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      openingTime: '09:00',
      closingTime: '23:00',
      qrMenuUrl: '',
      latitude: double.tryParse(_latCtrl.text.trim().replaceAll(',', '.')),
      longitude: double.tryParse(_lngCtrl.text.trim().replaceAll(',', '.')),
      createdAt: DateTime.now(),
    );

    try {
      final msg = await ref
          .read(adminPanelActionsProvider.notifier)
          .submitRestaurantSubmission(submission);
      if (!mounted) return;
      _showSnack(msg ?? 'Məlumat göndərildi.', success: true);
      _clearForm();
    } on AppException catch (e) {
      if (!mounted) return;
      _showSnack(e.message, success: false);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), success: false);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _clearForm() {
    _restaurantCtrl.clear();
    _cityCtrl.clear();
    _districtCtrl.clear();
    _categoryCtrl.clear();
    _phoneCtrl.clear();
    _emailCtrl.clear();
    _addressCtrl.clear();
    _latCtrl.clear();
    _lngCtrl.clear();
    _formKey.currentState?.reset();
  }

  void _showSnack(String msg, {required bool success}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final suggestions =
        _filteredOptions(_districtCtrl.text).take(_districtChipLimit).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loc.translate('ownerFormTitle'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.medium),
        AdminPanel(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field(
                  controller: _restaurantCtrl,
                  label: loc.translate('restaurantNameLabel'),
                  validator: (v) => v?.trim().isEmpty == true
                      ? loc.translate('adminRestaurantNameRequired')
                      : null,
                ),
                _gap(),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        controller: _cityCtrl,
                        label: loc.translate('cityLabel'),
                        validator: (v) => v?.trim().isEmpty == true
                            ? loc.translate('adminCityRequired')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        controller: _districtCtrl,
                        label: loc.translate('adminDistrictLabel'),
                        focusNode: _districtFocus,
                      ),
                    ),
                  ],
                ),
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestions
                        .map((opt) => ActionChip(
                              label: Text(opt),
                              onPressed: () {
                                setState(() => _districtCtrl.text = opt);
                                _districtFocus.unfocus();
                              },
                            ))
                        .toList(),
                  ),
                ],
                _gap(),
                _field(
                  controller: _categoryCtrl,
                  label: loc.translate('categoryLabel'),
                  validator: (v) => v?.trim().isEmpty == true
                      ? loc.translate('adminCategoryRequired')
                      : null,
                ),
                _gap(),
                _field(
                  controller: _addressCtrl,
                  label: loc.translate('addressLabel'),
                ),
                _gap(),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _phoneCtrl,
                        decoration: InputDecoration(
                          labelText: loc.translate('phoneLabel'),
                        ),
                        keyboardType: TextInputType.phone,
                        inputFormatters: [PhoneInputFormatter()],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        controller: _emailCtrl,
                        label: loc.translate('emailLabel'),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final t = v?.trim();
                          if (t == null || t.isEmpty) return null;
                          return _emailRegExp.hasMatch(t)
                              ? null
                              : loc.translate('adminValidEmail');
                        },
                      ),
                    ),
                  ],
                ),
                _gap(),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        controller: _latCtrl,
                        label: loc.translate('latitudeLabel'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        controller: _lngCtrl,
                        label: loc.translate('longitudeLabel'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.medium),
                AdminActionButton(
                  label: loc.translate('submitButton'),
                  onPressed: _submit,
                  isLoading: _isSubmitting,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    FocusNode? focusNode,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      decoration: InputDecoration(labelText: label),
      validator: validator,
      keyboardType: keyboardType,
    );
  }

  Widget _gap() => const SizedBox(height: AppSpacing.small);
}

// ────────────────────────────────────────────────────────────────────────────
// Phone formatter (same logic as before, extracted here for locality)
// ────────────────────────────────────────────────────────────────────────────

class PhoneInputFormatter extends TextInputFormatter {
  static const _blocks = [2, 3, 2, 2];

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final truncated =
        digits.length <= 9 ? digits : digits.substring(0, 9);
    final buffer = StringBuffer('+994');
    if (truncated.isNotEmpty) {
      buffer.write(' ');
      var offset = 0;
      var first = true;
      for (final block in _blocks) {
        if (offset >= truncated.length) break;
        if (!first) buffer.write(' ');
        final end = math.min(offset + block, truncated.length);
        buffer.write(truncated.substring(offset, end));
        offset = end;
        first = false;
      }
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
