import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/app_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/analytics_event.dart';
import '../../../models/reservation_request.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import '../../../widgets/premium_ui.dart';

class ReservationPage extends ConsumerStatefulWidget {
  const ReservationPage({super.key, required this.restaurant});

  final Restaurant restaurant;

  @override
  ConsumerState<ReservationPage> createState() => _ReservationPageState();
}

class _ReservationPageState extends ConsumerState<ReservationPage> {
  static const _accent = AppDesignSystem.primary;
  static const _accentSoft = Color(0xFFFFD89A);
  static const _surface = AppDesignSystem.background;
  static const _panel = AppDesignSystem.surface;
  static const _line = AppDesignSystem.borderSoft;

  bool _isSubmitting = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final List<String> _availableTables = const [
    '01',
    '02',
    '03',
    '04',
    '05',
    '06',
    '11',
    '12',
    '13',
    '14',
    '15',
    '16',
    '17',
    '18',
    '19',
    '20',
    '31',
    '32',
  ];

  final Set<String> _disabledTables = const {'03', '06', '13', '20', '32'};

  BookingDraftState get _draft =>
      ref.read(bookingDraftProvider(widget.restaurant.id));

  BookingDraftController get _draftController =>
      ref.read(bookingDraftProvider(widget.restaurant.id).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _primeInstantReservation();
    });
  }

  void _primeInstantReservation() {
    final draft = _draft;
    final now = DateTime.now();
    if (draft.selectedDate == null) {
      _draftController.setDate(DateTime(now.year, now.month, now.day));
    }

    final slots = _availableTimes();
    if (draft.selectedTime == null && slots.isNotEmpty) {
      final parsed = _parseTime(slots.first);
      if (parsed != null) {
        _draftController.setTime(parsed);
      }
    }

    final nextDraft = _draft;
    final availableTables = _liveAvailableTables(nextDraft);
    final firstAvailableTable =
        availableTables.isEmpty ? null : availableTables.first;
    if (firstAvailableTable != null &&
        !_liveAvailableTables(nextDraft).contains(nextDraft.selectedTable)) {
      _draftController.selectTable(firstAvailableTable);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _draft.selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      _draftController.setDate(picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _draft.selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      _draftController.setTime(picked);
    }
  }

  void _changeGuests(int delta) {
    _draftController.changeGuests(delta);
  }

  bool _isValidContact(String value) {
    if (value.isEmpty) return false;
    final normalized = value.replaceAll(' ', '');
    final isEmail = normalized.contains('@') && normalized.contains('.');
    final digits = normalized.replaceAll(RegExp(r'[^0-9+]'), '');
    final isPhone = digits.length >= 7;
    return isEmail || isPhone;
  }

  List<String> _availableTimes() {
    final entries = widget.restaurant.availability.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList()
      ..sort();
    return entries;
  }

  List<String> _liveAvailableTables(BookingDraftState draft) {
    final selectedTime = draft.selectedTime;
    final selectedDate = draft.selectedDate;
    final timeFactor = selectedTime == null
        ? 0
        : (selectedTime.hour * 60) + selectedTime.minute;
    final dayFactor = selectedDate == null ? 0 : selectedDate.day;

    return _availableTables.where((tableId) {
      if (_disabledTables.contains(tableId)) return false;
      final tableNumber = int.tryParse(tableId) ?? 0;
      if (selectedTime == null) return true;
      return ((tableNumber + timeFactor + dayFactor) % 5) != 0;
    }).toList();
  }

  int get _liveAvailabilityCount => _liveAvailableTables(_draft).length;

  bool _isTableSelectable(String tableId, BookingDraftState draft) {
    return _liveAvailableTables(draft).contains(tableId);
  }

  TimeOfDay? _parseTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatDate(DateTime value) {
    return '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';
  }

  double get _depositAmount {
    if (_draft.guestCount >= 6) return 30;
    if (_draft.guestCount >= 4) return 20;
    return 10;
  }

  String get _paymentStatusText {
    if (_draft.paymentStatusLabel != null) return _draft.paymentStatusLabel!;
    if (!_draft.payDepositNow) return 'No deposit';
    return _draft.depositPaid ? 'Paid' : 'Awaiting payment';
  }

  Future<void> _quickReserveEarliest() async {
    final slots = _availableTimes();
    if (slots.isEmpty) return;
    final now = DateTime.now();
    _draftController.setDate(DateTime(now.year, now.month, now.day));
    final firstTime = _parseTime(slots.first);
    if (firstTime != null) {
      _draftController.setTime(firstTime);
    }
    final nextDraft = _draft;
    final availableTables = _liveAvailableTables(nextDraft);
    final firstAvailableTable =
        availableTables.isEmpty ? null : availableTables.first;
    if (firstAvailableTable != null) {
      _draftController.selectTable(firstAvailableTable);
    }
    if (_contactController.text.trim().isNotEmpty) {
      await _confirmReservation();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Earliest slot hazirdir. Sadece kontakti daxil edib rezervasiyani tamamla.'),
        ),
      );
    }
  }

  Future<void> _payDeposit() async {
    final messenger = ScaffoldMessenger.of(context);
    final payment = await ref.read(payReservationDepositUseCaseProvider).call(
          restaurantId: widget.restaurant.id,
          restaurantName: widget.restaurant.name,
          amount: _depositAmount,
          guests: _draft.guestCount,
        );
    if (!mounted) return;
    final isDemo = payment.status == 'demo_paid';
    final isLocalFallback = payment.metadata['fallback'] == true;
    final sourceLabel = isLocalFallback
        ? 'Local fallback used'
        : isDemo
            ? 'Cloud demo payment'
            : 'Cloud payment pending';
    _draftController.markDepositPaid(sourceLabel);
    await ref.read(notificationServiceProvider).showLocalNotification(
      title: 'Payment completed',
      body:
          '${payment.title} - ${payment.amount.toStringAsFixed(2)} ${payment.currency}',
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '$sourceLabel: ${payment.amount.toStringAsFixed(2)} ${payment.currency}',
        ),
      ),
    );
  }

  Future<void> _confirmReservation() async {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final draft = _draft;
    if (draft.selectedDate == null || draft.selectedTime == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(loc.translate('reservationMissingDateTime'))),
      );
      return;
    }

    final contact = _contactController.text.trim();
    if (!_isValidContact(contact)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid phone number or email for contact.',
          ),
        ),
      );
      return;
    }

    if (draft.payDepositNow && !draft.depositPaid) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Please complete the reservation deposit first.'),
        ),
      );
      return;
    }

    final scheduledAt = DateTime(
      draft.selectedDate!.year,
      draft.selectedDate!.month,
      draft.selectedDate!.day,
      draft.selectedTime!.hour,
      draft.selectedTime!.minute,
    );
    final formattedDate = _formatDate(draft.selectedDate!);
    final formattedTime = draft.selectedTime!.format(context);

    setState(() => _isSubmitting = true);
    try {
      final message = await ref.read(submitReservationUseCaseProvider).call(
        ReservationRequest(
          restaurantId: widget.restaurant.id,
          restaurantName: widget.restaurant.name,
          city: widget.restaurant.city,
          scheduledAt: scheduledAt,
          guests: draft.guestCount,
          contact: contact,
          guestName: _nameController.text.trim(),
          note: _noteController.text.trim().isEmpty
              ? 'table:${draft.selectedTable}'
              : 'table:${draft.selectedTable} note:${_noteController.text.trim()}',
          depositPaid: draft.depositPaid,
          depositAmount: draft.payDepositNow ? _depositAmount : 0,
        ),
      );
      final successMessage = message ??
          loc.translate(
            'reservationSuccess',
            args: {
              'date': formattedDate,
              'time': formattedTime,
              'guests': '${draft.guestCount}',
            },
          );
      await ref.read(analyticsStoreProvider).log(
        AnalyticsEvent(
          type: 'reservation',
          detail:
              'restaurant:${widget.restaurant.id} name:${Uri.encodeComponent(widget.restaurant.name)} scheduled:${scheduledAt.toIso8601String()} table:${draft.selectedTable}',
          createdAt: DateTime.now(),
        ),
      );
      await ref.read(loyaltyStoreProvider).award(
        action: 'Reservation completed',
        points: 15,
      );
      ref.invalidate(reservationHistoryProvider);
      await ref.read(notificationServiceProvider).showReservationStatusNotification(
            restaurantName: widget.restaurant.name,
            status: 'confirmed',
          );
      await ref.read(notificationServiceProvider).showUpcomingReservationReminder(
            restaurantName: widget.restaurant.name,
            scheduledLabel: '$formattedDate $formattedTime',
          );
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
      await _showReservationQrDialog(
        token: 'RES-${widget.restaurant.id}-${scheduledAt.millisecondsSinceEpoch}',
        restaurantName: widget.restaurant.name,
        scheduledAt: scheduledAt,
        tableId: draft.selectedTable,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } on AppException catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${loc.translate('errorPrefix')} ${appErrorMessage(error)}',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _showReservationQrDialog({
    required String token,
    required String restaurantName,
    required DateTime scheduledAt,
    required String tableId,
  }) {
    return showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Reservation QR'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QrImageView(
                data:
                    'reservation:$token|restaurant:$restaurantName|table:$tableId|scheduled:${scheduledAt.toIso8601String()}',
                version: QrVersions.auto,
                size: 180,
              ),
              const SizedBox(height: 12),
              SelectableText(token, textAlign: TextAlign.center),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final draft = ref.watch(bookingDraftProvider(widget.restaurant.id));
    final availableTimes = _availableTimes();
    final liveTables = _liveAvailableTables(draft);
    final dateText = draft.selectedDate == null
        ? loc.translate('selectDate')
        : _formatDate(draft.selectedDate!);
    final timeText = draft.selectedTime == null
        ? loc.translate('selectTime')
        : draft.selectedTime!.format(context);

    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        backgroundColor: _surface,
        surfaceTintColor: _surface,
        title: Text(
          loc.translate('reservationTitle'),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: SizedBox(
          height: 62,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _confirmReservation,
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: _panel,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppDesignSystem.surface,
                    ),
                  )
                : Text(
                    draft.payDepositNow
                        ? 'Pay and Reserve'
                        : loc.translate('confirmReservation'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
          ),
        ),
      ),
      body: PremiumScaffoldBackground(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        child: ListView(
          children: [
          _ReservationHero(restaurant: widget.restaurant),
          const SizedBox(height: 18),
          _BookingCard(
            title: 'Reserve in one tap',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.bolt_rounded, color: _accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '$_liveAvailabilityCount live tables and ${availableTimes.length} time slots available now.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSubmitting || availableTimes.isEmpty
                        ? null
                        : _quickReserveEarliest,
                    icon: const Icon(Icons.flash_on_rounded),
                    label: Text(
                      _contactController.text.trim().isEmpty
                          ? 'Prepare earliest slot'
                          : 'Reserve earliest slot now',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: const [
              _StepBadge(number: '01', label: 'Table'),
              SizedBox(width: 8),
              _StepBadge(number: '02', label: 'Details'),
              SizedBox(width: 8),
              _StepBadge(number: '03', label: 'Summary'),
            ],
          ),
          const SizedBox(height: 18),
          _BookingCard(
            title: 'Select table',
            child: Column(
              children: [
                _tableLegend(),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Live availability: ${liveTables.length}/${_availableTables.length} tables',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _accentSoft,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _availableTables.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.12,
                  ),
                  itemBuilder: (context, index) {
                    final tableId = _availableTables[index];
                    final isDisabled = !_isTableSelectable(tableId, draft);
                    final isSelected = draft.selectedTable == tableId;
                    return _TableSeatCard(
                      tableId: tableId,
                      isDisabled: isDisabled,
                      isSelected: isSelected,
                      onTap: isDisabled || _isSubmitting
                          ? null
                          : () => _draftController.selectTable(tableId),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _BookingCard(
            title: 'Information detail',
            child: Column(
              children: [
                _softField(
                  controller: _nameController,
                  label: 'Full name',
                  enabled: !_isSubmitting,
                ),
                const SizedBox(height: 12),
                _softField(
                  controller: _contactController,
                  label: 'Phone number',
                  hintText: widget.restaurant.phone.isNotEmpty
                      ? widget.restaurant.phone
                      : widget.restaurant.email,
                  enabled: !_isSubmitting,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
	                Align(
	                  alignment: Alignment.centerLeft,
	                  child: Text(
	                    'Date and time',
	                    style: theme.textTheme.bodySmall?.copyWith(
	                      color: _accentSoft,
	                      fontWeight: FontWeight.w800,
	                    ),
	                  ),
	                ),
	                const SizedBox(height: 8),
	                LayoutBuilder(
	                  builder: (context, constraints) {
	                    final compact = constraints.maxWidth < 430;
	                    final children = [
	                      SizedBox(
	                        width: compact
	                            ? double.infinity
	                            : (constraints.maxWidth - 10) / 2,
	                        child: _selectorTile(
	                          label: loc.translate('selectDate'),
	                          value: dateText,
	                          icon: Icons.calendar_today_outlined,
	                          onTap: _isSubmitting ? null : _pickDate,
	                        ),
	                      ),
	                      SizedBox(
	                        width: compact
	                            ? double.infinity
	                            : (constraints.maxWidth - 10) / 2,
	                        child: _selectorTile(
	                          label: loc.translate('selectTime'),
	                          value: timeText,
	                          icon: Icons.access_time_outlined,
	                          onTap: _isSubmitting ? null : _pickTime,
	                        ),
	                      ),
	                    ];
	                    return Wrap(
	                      spacing: 10,
	                      runSpacing: 10,
	                      children: children,
	                    );
	                  },
	                ),
                if (availableTimes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Available times',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final slot in availableTimes)
                        ChoiceChip(
                          label: Text(slot),
                          selected: draft.selectedTime?.hour == _parseTime(slot)?.hour &&
                              draft.selectedTime?.minute ==
                                  _parseTime(slot)?.minute,
                          selectedColor: _accentSoft,
                          backgroundColor: AppDesignSystem.surfaceMuted,
                          labelStyle: TextStyle(
                            color: draft.selectedTime?.hour == _parseTime(slot)?.hour &&
                                    draft.selectedTime?.minute ==
                                        _parseTime(slot)?.minute
                                ? _panel
                                : Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                          side: const BorderSide(color: _line),
                          onSelected: _isSubmitting
                              ? null
                              : (_) {
                                  final parsed = _parseTime(slot);
                                  if (parsed == null) return;
                                  _draftController.setTime(parsed);
                                  final nextDraft = _draft.copyWith(selectedTime: parsed);
                                  final availableTables =
                                      _liveAvailableTables(nextDraft);
                                  final firstAvailableTable = availableTables.isEmpty
                                      ? null
                                      : availableTables.first;
                                  if (firstAvailableTable != null &&
                                      !_isTableSelectable(_draft.selectedTable, nextDraft)) {
                                    _draftController.selectTable(firstAvailableTable);
                                  }
                                },
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                _guestSelector(theme),
                const SizedBox(height: 12),
                _softField(
                  controller: _noteController,
                  label: 'Notes',
                  hintText: 'Any request or small details...',
                  enabled: !_isSubmitting,
                  minLines: 3,
                  maxLines: 4,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _BookingCard(
            title: 'Order summary',
            child: Column(
              children: [
                _summaryRow(
                  'Name',
                  _nameController.text.trim().isEmpty
                      ? 'Guest'
                      : _nameController.text.trim(),
                ),
                _summaryRow(
                  'Phone Number',
                  _contactController.text.trim().isEmpty
                      ? 'Not added'
                      : _contactController.text.trim(),
                ),
                _summaryRow(
                  'Date',
                  draft.selectedDate == null
                      ? 'Select date'
                      : _formatDate(draft.selectedDate!),
                ),
                _summaryRow(
                  'Time',
                  draft.selectedTime == null
                      ? 'Select time'
                      : draft.selectedTime!.format(context),
                ),
                _summaryRow('Table', draft.selectedTable),
                _summaryRow('Number of person', '${draft.guestCount}'),
                const Divider(height: 28, color: _line),
                SwitchListTile.adaptive(
                  value: draft.payDepositNow,
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: _accent,
                  activeTrackColor: _accentSoft,
                  title: const Text(
                    'Pay reservation deposit',
                    style: TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    _paymentStatusText,
                    style: const TextStyle(color: AppDesignSystem.textMuted),
                  ),
                  onChanged: _isSubmitting
                      ? null
                      : _draftController.setPayDepositNow,
                ),
                const SizedBox(height: 6),
                _summaryRow(
                  'Subtotal',
                  '${(draft.guestCount * 12.5).toStringAsFixed(2)} AZN',
                ),
                _summaryRow(
                  'Tax',
                  '${(draft.guestCount * 1.5).toStringAsFixed(2)} AZN',
                ),
                _summaryRow(
                  'Grand Total',
                  draft.payDepositNow
                      ? '${_depositAmount.toStringAsFixed(2)} AZN'
                      : '0.00 AZN',
                  emphasized: true,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: (_isSubmitting || !draft.payDepositNow)
                        ? null
                        : _payDeposit,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: _accent),
                      foregroundColor: _accent,
                      backgroundColor: _accent.withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: Icon(
                      draft.depositPaid
                          ? Icons.verified_outlined
                          : Icons.credit_card_outlined,
                    ),
                    label: Text(
                      draft.depositPaid
                          ? _paymentStatusText
                          : 'Pay ${_depositAmount.toStringAsFixed(2)} AZN',
                    ),
                  ),
                ),
              ],
            ),
          ),
          ],
        ),
      ),
    );
  }

  Widget _tableLegend() {
    return Row(
      children: const [
        _LegendDot(color: AppDesignSystem.textMuted, label: 'Available'),
        SizedBox(width: 12),
        _LegendDot(color: _accent, label: 'Selected'),
        SizedBox(width: 12),
        _LegendDot(color: AppDesignSystem.borderSoft, label: 'Reserved'),
      ],
    );
  }

  Widget _softField({
    required TextEditingController controller,
    required String label,
    String? hintText,
    bool enabled = true,
    TextInputType? keyboardType,
    int minLines = 1,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      minLines: minLines,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        filled: true,
        fillColor: _panel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: _line),
        ),
      ),
    );
  }

  Widget _selectorTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppDesignSystem.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(icon, size: 18, color: _accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _guestSelector(ThemeData theme) {
    final draft = ref.watch(bookingDraftProvider(widget.restaurant.id));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _isSubmitting ? null : () => _changeGuests(-1),
            icon: const Icon(Icons.remove_circle_outline, color: _accent),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  '${draft.guestCount}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Number of person',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppDesignSystem.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _isSubmitting ? null : () => _changeGuests(1),
            icon: const Icon(Icons.add_circle_outline, color: _accent),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool emphasized = false}) {
    final textStyle = TextStyle(
      fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
      color: emphasized ? _accent : Colors.white,
      fontSize: emphasized ? 16 : 13,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppDesignSystem.textMuted,
                fontSize: 13,
              ),
            ),
          ),
          Text(value, style: textStyle),
        ],
      ),
    );
  }
}

class _ReservationHero extends StatelessWidget {
  const _ReservationHero({required this.restaurant});

  final Restaurant restaurant;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppDesignSystem.surface, AppDesignSystem.secondary],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppDesignSystem.borderSoft),
        boxShadow: const [
          BoxShadow(
            color: AppDesignSystem.shadowSoft,
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppDesignSystem.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Table reservation',
              style: theme.textTheme.labelMedium?.copyWith(
                color: AppDesignSystem.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            restaurant.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${restaurant.city} - ${restaurant.address}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppDesignSystem.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _ReservationPageState._panel,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _ReservationPageState._line),
        boxShadow: const [
          BoxShadow(
            color: AppDesignSystem.shadowSubtle,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.number, required this.label});

  final String number;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: _ReservationPageState._panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _ReservationPageState._line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: AppDesignSystem.primary,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(
                color: AppDesignSystem.surface,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppDesignSystem.textMuted,
              ),
        ),
      ],
    );
  }
}

class _TableSeatCard extends StatelessWidget {
  const _TableSeatCard({
    required this.tableId,
    required this.isDisabled,
    required this.isSelected,
    required this.onTap,
  });

  final String tableId;
  final bool isDisabled;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final background = isSelected
        ? _ReservationPageState._accentSoft
        : isDisabled
            ? AppDesignSystem.surfaceMuted
            : _ReservationPageState._panel;
    final borderColor = isSelected
        ? _ReservationPageState._accent
        : isDisabled
            ? AppDesignSystem.borderSoft
            : _ReservationPageState._line;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: isSelected ? 1.8 : 1),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Center(
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.16)
                        : AppDesignSystem.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tableId,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? AppDesignSystem.surface
                          : isDisabled
                              ? Colors.white38
                              : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            if (isSelected)
              const Positioned(
                right: 8,
                top: 8,
                child: Icon(
                  Icons.check_circle,
                  color: AppDesignSystem.primary,
                  size: 18,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
