import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/analytics_event.dart';
import '../../../models/payment_record.dart';
import '../../../models/restaurant.dart';
import 'my_orders_page.dart';

class FoodCartEntry {
  const FoodCartEntry({
    required this.name,
    required this.description,
    required this.price,
    required this.quantity,
  });

  final String name;
  final String description;
  final double price;
  final int quantity;

  double get total => price * quantity;

  Map<String, dynamic> toJson() => {
    'name': name,
    'description': description,
    'price': price,
    'quantity': quantity,
    'total': total,
  };
}

enum _PaymentMethod { mastercard, paypal, applePay }

class FoodCheckoutPage extends ConsumerStatefulWidget {
  const FoodCheckoutPage({
    super.key,
    required this.restaurant,
    required this.entries,
  });

  final Restaurant restaurant;
  final List<FoodCartEntry> entries;

  @override
  ConsumerState<FoodCheckoutPage> createState() => _FoodCheckoutPageState();
}

class _FoodCheckoutPageState extends ConsumerState<FoodCheckoutPage> {
  final TextEditingController _addressController = TextEditingController(
    text: 'Baku, city center',
  );
  final TextEditingController _promoController = TextEditingController();

  _PaymentMethod _selectedMethod = _PaymentMethod.mastercard;
  bool _isPaying = false;
  bool _promoApplied = false;
  String? _promoCode;
  PaymentRecord? _completedPayment;

  double get _subtotal =>
      widget.entries.fold(0, (sum, entry) => sum + entry.total);

  double get _delivery => _subtotal >= 30 ? 0 : 3.5;

  double get _tax => _subtotal * 0.05;

  double get _promoDiscount {
    if (!_promoApplied) return 0;
    if (_promoCode == 'GARCON10') return _subtotal * 0.10;
    if (_promoCode == 'WELCOME') return 5;
    return 2.5;
  }

  double get _total =>
      (_subtotal + _delivery + _tax - _promoDiscount).clamp(0, double.infinity);

  String get _paymentLabel {
    switch (_selectedMethod) {
      case _PaymentMethod.mastercard:
        return 'Master Card';
      case _PaymentMethod.paypal:
        return 'PayPal';
      case _PaymentMethod.applePay:
        return 'Apple Pay';
    }
  }

  void _applyPromo() {
    final loc = AppLocalizations.of(context)!;
    final code = _promoController.text.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() {
      _promoApplied = true;
      _promoCode = code;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          loc.translate('promoCodeApplied', args: {'code': code}),
        ),
      ),
    );
  }

  Future<void> _payNow() async {
    setState(() => _isPaying = true);
    try {
      final payment = await ref.read(paymentServiceProvider).payFoodOrder(
            restaurantId: widget.restaurant.id,
            restaurantName: widget.restaurant.name,
            amount: _total,
            itemCount: widget.entries.fold(0, (sum, entry) => sum + entry.quantity),
            paymentMethod: _paymentLabel,
            items: widget.entries.map((entry) => entry.toJson()).toList(),
          );
      await ref.read(analyticsStoreProvider).log(
            AnalyticsEvent(
              type: 'food_order',
              detail:
                  'restaurant:${widget.restaurant.id} payment:$_paymentLabel total:${_total.toStringAsFixed(2)}',
              createdAt: DateTime.now(),
            ),
          );
      if (!mounted) return;
      setState(() {
        _completedPayment = payment;
        _isPaying = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isPaying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.translate('paymentFailed')),
        ),
      );
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _promoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (_completedPayment != null) {
      return _CheckoutSuccessView(
        onGoHome: () => Navigator.of(context).pop(true),
        onTrackOrder: () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MyOrdersPage()),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: Text(
          loc.translate('checkoutTitle'),
          style: TextStyle(
            color: Color(0xFF171717),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _CheckoutCard(
              child: Column(
                children: [
                  ...widget.entries.map((entry) => _CartRow(entry: entry)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _CheckoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('promoCodeTitle'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promoController,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: const Color(0xFFF3F1EE),
                            hintText: 'GARCON10',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(color: Color(0xFFE6E0D8)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(color: Color(0xFFE6E0D8)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _applyPromo,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF845C),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(loc.translate('actionApply')),
                      ),
                    ],
                  ),
                  if (_promoApplied) ...[
                    const SizedBox(height: 10),
                    Text(
                      loc.translate('promoCodeConfirmed'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: const Color(0xFFFF845C),
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _CheckoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('paymentMethodTitle'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _PaymentOptionTile(
                    title: 'Master Card',
                    subtitle: '**** **** **** 8463',
                    icon: Icons.credit_card,
                    selected: _selectedMethod == _PaymentMethod.mastercard,
                    onTap: () => setState(() => _selectedMethod = _PaymentMethod.mastercard),
                  ),
                  _PaymentOptionTile(
                    title: 'PayPal',
                    subtitle: 'you@example.com',
                    icon: Icons.account_balance_wallet_outlined,
                    selected: _selectedMethod == _PaymentMethod.paypal,
                    onTap: () => setState(() => _selectedMethod = _PaymentMethod.paypal),
                  ),
                  _PaymentOptionTile(
                    title: 'Apple Pay',
                    subtitle: 'Fast secure payment',
                    icon: Icons.phone_iphone_rounded,
                    selected: _selectedMethod == _PaymentMethod.applePay,
                    onTap: () => setState(() => _selectedMethod = _PaymentMethod.applePay),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _CheckoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('deliveryAddressTitle'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _addressController,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF3F1EE),
                      hintText: loc.translate('deliveryAddressHint'),
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFE6E0D8)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFE6E0D8)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _CheckoutCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.translate('orderSummaryTitle'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SummaryRow(
                    label: loc.translate('orderAmountLabel'),
                    value: _subtotal,
                  ),
                  if (_promoApplied)
                    _SummaryRow(
                      label: loc.translate('promoCodeLabel'),
                      value: -_promoDiscount,
                    ),
                  _SummaryRow(
                    label: loc.translate('deliveryLabel'),
                    value: _delivery,
                  ),
                  _SummaryRow(label: loc.translate('taxLabel'), value: _tax),
                  const Divider(height: 28),
                  _SummaryRow(
                    label: loc.translate('totalAmountLabel'),
                    value: _total,
                    emphasized: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: SizedBox(
          height: 56,
          child: FilledButton(
            onPressed: _isPaying ? null : _payNow,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF171717),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: _isPaying
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    loc.translate(
                      'payNowTotal',
                      args: {'total': _total.toStringAsFixed(2)},
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutCard extends StatelessWidget {
  const _CheckoutCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.entry});

  final FoodCartEntry entry;

  @override
  Widget build(BuildContext context) {
    final accent = _accentFor(entry.name);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: 0.18),
                  accent.withValues(alpha: 0.36),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(_iconFor(entry.name), color: const Color(0xFF171717)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: Color(0xFF171717),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF7A746B)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${entry.total.toStringAsFixed(2)} AZN',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF171717),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'x${entry.quantity}',
                style: const TextStyle(color: Color(0xFF7A746B)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Color _accentFor(String value) {
  final colors = <Color>[
    const Color(0xFFFFC857),
    const Color(0xFFFF8A5B),
    const Color(0xFF8DD3C7),
    const Color(0xFFA4C2F4),
  ];
  return colors[value.length % colors.length];
}

IconData _iconFor(String value) {
  final lower = value.toLowerCase();
  if (lower.contains('pizza')) return Icons.local_pizza_outlined;
  if (lower.contains('burger')) return Icons.lunch_dining_outlined;
  if (lower.contains('chicken')) return Icons.kebab_dining_outlined;
  if (lower.contains('noodle') || lower.contains('pasta')) {
    return Icons.ramen_dining_outlined;
  }
  return Icons.restaurant_menu_rounded;
}

class _PaymentOptionTile extends StatelessWidget {
  const _PaymentOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F6F3),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFF171717) : const Color(0xFFE5DED5),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF171717)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: Color(0xFF7A746B))),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: const Color(0xFF171717),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final double value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: emphasized ? 16 : 14,
      fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
      color: emphasized ? const Color(0xFF171717) : const Color(0xFF5F584F),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text('${value.toStringAsFixed(2)} AZN', style: style),
        ],
      ),
    );
  }
}

class _CheckoutSuccessView extends StatelessWidget {
  const _CheckoutSuccessView({
    required this.onGoHome,
    required this.onTrackOrder,
  });

  final VoidCallback onGoHome;
  final VoidCallback onTrackOrder;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF171717),
                  size: 62,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                loc.translate('orderSuccessfulTitle'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF171717),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                loc.translate('orderSuccessfulBody'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF6F695F),
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: onGoHome,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF171717),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(loc.translate('goHomeAction')),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton(
                  onPressed: onTrackOrder,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF171717),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE5DED5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(loc.translate('trackOrderAction')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
