import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_providers.dart';
import '../../../data/support_ticket_store.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/payment_record.dart';
import '../../../models/restaurant.dart';
import '../../../models/support_ticket.dart';
import '../../../theme/app_design_system.dart';
import 'food_checkout_page.dart';
import 'receipt_pdf_export.dart';

class MyOrdersPage extends ConsumerStatefulWidget {
  const MyOrdersPage({super.key});

  @override
  ConsumerState<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends ConsumerState<MyOrdersPage> {
  _OrdersFilter _selectedFilter = _OrdersFilter.active;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _simulatorTimer;
  bool _simulatorEnabled = true;
  final List<_OrderNotification> _notifications = [];

  @override
  void initState() {
    super.initState();
    _startSimulator();
  }

  @override
  void dispose() {
    _simulatorTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final paymentsAsync = ref.watch(paymentHistoryProvider);
    final restaurantsAsync = ref.watch(restaurantsProvider);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          loc.translate('navMyOrders'),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: loc.translate('supportTickets'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const _SupportTicketsPage(),
                ),
              );
            },
            icon: const Icon(
              Icons.support_agent_rounded,
              color: Colors.white,
            ),
          ),
          IconButton(
            tooltip: 'Order updates',
            onPressed: _showNotificationsSheet,
            icon: Badge(
              isLabelVisible: _notifications.isNotEmpty,
                  label: Text('${_notifications.length}'),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
          IconButton(
            tooltip: _simulatorEnabled ? 'Pause simulator' : 'Start simulator',
            onPressed: _toggleSimulator,
            icon: Icon(
              _simulatorEnabled ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),
      body: restaurantsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('Orders could not be loaded.')),
        data: (restaurants) => paymentsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(child: Text('Orders could not be loaded.')),
          data: (payments) {
            final orders = payments
                .where((item) => item.type == 'food_order')
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            final filteredOrders = orders
                .where(_matchesSelectedFilter)
                .where(_matchesSearch)
                .toList();
            if (orders.isEmpty) {
              return _OrdersPremiumEmptyState(
                title: 'My Orders',
                subtitle: 'Track your orders, receipts and support in one place.',
                primaryLabel: 'Browse Restaurants',
                secondaryLabel: 'Contact Support',
                onPrimaryTap: () => Navigator.of(context).maybePop(),
                onSecondaryTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const _SupportTicketsPage(),
                    ),
                  );
                },
              );
            }
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: _OrdersFilterBar(
                    selectedFilter: _selectedFilter,
                    onChanged: (filter) => setState(() => _selectedFilter = filter),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: 'Restoran adina gore axtar',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFE7DED2)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFFE7DED2)),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: _simulatorEnabled
                          ? const Color(0xFFEAF2FF)
                          : const Color(0xFFF1EEEA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _simulatorEnabled
                            ? const Color(0xFFD4E2FF)
                            : const Color(0xFFE4DCD2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _simulatorEnabled
                              ? Icons.bolt_rounded
                              : Icons.pause_circle_outline_rounded,
                          color: _simulatorEnabled
                              ? AppDesignSystem.primary
                              : const Color(0xFF6F695F),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _simulatorEnabled
                                ? 'Live simulator aktivdir. Statuslar avtomatik yenilenir.'
                                : 'Live simulator pausadadir.',
                            style: TextStyle(
                              color: _simulatorEnabled
                                  ? const Color(0xFF2957A4)
                                  : const Color(0xFF6F695F),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: filteredOrders.isEmpty
                      ? _OrdersPremiumEmptyState(
                          title: 'Filter nÉ™ticÉ™si boÅŸdur',
                          subtitle: loc.translate('ordersFilterEmpty'),
                          primaryLabel: 'Filtri sÄ±fÄ±rla',
                          secondaryLabel: 'BÃ¼tÃ¼n sifariÅŸlÉ™r',
                          onPrimaryTap: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedFilter = _OrdersFilter.active;
                            });
                          },
                          onSecondaryTap: () {
                            setState(() {
                              _searchQuery = '';
                              _selectedFilter = _OrdersFilter.active;
                            });
                          },
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredOrders.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final order = filteredOrders[index];
                            Restaurant? restaurant;
                            for (final item in restaurants) {
                              if (item.id == order.reference) {
                                restaurant = item;
                                break;
                              }
                            }
                            return _OrderCard(
                              order: order,
                              restaurant: restaurant,
                              onOpenDetails: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => OrderDetailsPage(
                                    order: order,
                                    restaurant: restaurant,
                                    onReorder: () => _reorder(context, restaurants, order),
                                    onReceipt: () => _showReceipt(order, restaurant),
                                    onHelp: () => _openSupportComposer(
                                      order,
                                      type: 'help',
                                    ),
                                    onReportIssue: () => _openSupportComposer(
                                      order,
                                      type: 'issue',
                                    ),
                                    onCancel: _canCancelOrder(order)
                                        ? () => _cancelOrder(order)
                                        : null,
                                    onRate: _canRateOrder(order)
                                        ? () => _rateOrder(order, restaurant)
                                        : null,
                                  ),
                                ),
                              ),
                              onReorder: () => _reorder(context, restaurants, order),
                              onReceipt: () => _showReceipt(order, restaurant),
                              onCancel: _canCancelOrder(order)
                                  ? () => _cancelOrder(order)
                                  : null,
                              onRate: _canRateOrder(order)
                                  ? () => _rateOrder(order, restaurant)
                                  : null,
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  bool _matchesSelectedFilter(PaymentRecord order) {
    switch (_selectedFilter) {
      case _OrdersFilter.active:
        return !_isCanceled(order) && !_isCompleted(order);
      case _OrdersFilter.completed:
        return _isCompleted(order);
      case _OrdersFilter.canceled:
        return _isCanceled(order);
    }
  }

  void _toggleSimulator() {
    setState(() => _simulatorEnabled = !_simulatorEnabled);
    if (_simulatorEnabled) {
      _startSimulator();
    } else {
      _simulatorTimer?.cancel();
    }
  }

  void _startSimulator() {
    _simulatorTimer?.cancel();
    _simulatorTimer = Timer.periodic(const Duration(seconds: 12), (_) async {
      if (!_simulatorEnabled || !mounted) return;
      final payments = await ref.read(paymentHistoryProvider.future);
      final activeOrders = payments.where((item) {
        return item.type == 'food_order' && !_isCompleted(item) && !_isCanceled(item);
      }).toList();
      if (activeOrders.isEmpty) return;
      final updates = <_OrderNotification>[];

      for (final order in activeOrders) {
        final nextStatus = _nextSimulatedStatus(order);
        if (nextStatus == null) continue;
        await ref.read(paymentServiceProvider).updateFoodOrderStatus(
              paymentId: order.id,
              status: nextStatus,
            );
        updates.add(
          _OrderNotification(
            title: order.metadata['restaurantName']?.toString() ?? order.title,
            message: 'Status changed to ${_labelForStatus(nextStatus)}',
            createdAt: DateTime.now(),
          ),
        );
      }

      ref.invalidate(paymentHistoryProvider);
      if (updates.isNotEmpty && mounted) {
        setState(() {
          _notifications.insertAll(0, updates);
          if (_notifications.length > 20) {
            _notifications.removeRange(20, _notifications.length);
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(updates.first.message)),
        );
      }
    });
  }

  void _showNotificationsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _OrderNotificationsSheet(
        notifications: _notifications,
        onClear: () {
          setState(() => _notifications.clear());
          Navigator.of(context).pop();
        },
      ),
    );
  }

  bool _matchesSearch(PaymentRecord order) {
    if (_searchQuery.isEmpty) return true;
    final title = order.title.toLowerCase();
    final restaurantName =
        order.metadata['restaurantName']?.toString().toLowerCase() ?? '';
    return title.contains(_searchQuery) || restaurantName.contains(_searchQuery);
  }

  bool _canCancelOrder(PaymentRecord order) =>
      order.status == 'pending' || order.status == 'paid' || order.status == 'demo_paid';

  bool _canRateOrder(PaymentRecord order) =>
      _isCompleted(order) && order.metadata['reviewSubmitted'] != true;

  Future<void> _cancelOrder(PaymentRecord order) async {
    await ref.read(paymentServiceProvider).updateFoodOrderStatus(
          paymentId: order.id,
          status: 'canceled',
        );
    ref.invalidate(paymentHistoryProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.translate('orderCanceled'))),
    );
  }

  Future<void> _rateOrder(PaymentRecord order, Restaurant? restaurant) async {
    if (restaurant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.translate('orderRestaurantNotFound'),
          ),
        ),
      );
      return;
    }
    final result = await showDialog<_OrderReviewDraft>(
      context: context,
      builder: (_) => const _OrderReviewDialog(),
    );
    if (result == null) return;

    final reviewer =
        FirebaseAuth.instance.currentUser?.displayName?.trim().isNotEmpty == true
        ? FirebaseAuth.instance.currentUser!.displayName!.trim()
        : (FirebaseAuth.instance.currentUser?.email ?? 'Garcon User');

    await ref.read(submitReviewUseCaseProvider).call(
          restaurantId: restaurant.id,
          reviewer: reviewer,
          comment: result.comment,
          rating: result.rating,
          imageUrls: const [],
          verifiedVisit: true,
          verificationLabel: 'Food order',
          reservationId: order.id,
        );
    await ref.read(paymentServiceProvider).attachFoodOrderReview(
          paymentId: order.id,
          reviewData: {
            'rating': result.rating,
            'comment': result.comment,
            'createdAt': DateTime.now().toIso8601String(),
          },
        );
    ref.invalidate(paymentHistoryProvider);
    ref.invalidate(restaurantsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.translate('orderReviewSubmitted'),
        ),
      ),
    );
  }

  Future<void> _copyReceipt(PaymentRecord order, Restaurant? restaurant) async {
    await Clipboard.setData(
      ClipboardData(text: _buildReceiptExportText(order, restaurant)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.translate('receiptCopied'))),
    );
  }

  Future<void> _shareReceipt(PaymentRecord order, Restaurant? restaurant) async {
    final uri = Uri(
      scheme: 'mailto',
      queryParameters: {
        'subject': 'Receipt for ${restaurant?.name ?? order.title}',
        'body': _buildReceiptExportText(order, restaurant),
      },
    );
    final launched = await launchUrl(uri);
    if (launched || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.translate('shareUnavailable'))),
    );
  }

  Future<void> _downloadReceipt(PaymentRecord order, Restaurant? restaurant) async {
    final ok = await downloadReceiptPdf(
      'receipt_${order.id}.pdf',
      await _buildReceiptPdf(order, restaurant),
    );
    if (ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.translate('downloadUnavailable'))),
    );
  }

  Future<void> _printReceipt(PaymentRecord order, Restaurant? restaurant) async {
    final ok = await printReceiptPdf(await _buildReceiptPdf(order, restaurant));
    if (ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.translate('printUnavailable'))),
    );
  }

  void _previewReceiptExport(PaymentRecord order, Restaurant? restaurant) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.translate('receiptExportTitle')),
        content: SingleChildScrollView(
          child: SelectableText(_buildReceiptExportText(order, restaurant)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Bagla'),
          ),
          OutlinedButton(
            onPressed: () => _shareReceipt(order, restaurant),
            child: Text(AppLocalizations.of(context)!.translate('actionShare')),
          ),
          OutlinedButton(
            onPressed: () => _downloadReceipt(order, restaurant),
            child: Text(AppLocalizations.of(context)!.translate('actionDownload')),
          ),
          OutlinedButton(
            onPressed: () => _printReceipt(order, restaurant),
            child: Text(AppLocalizations.of(context)!.translate('actionPrint')),
          ),
          FilledButton(
            onPressed: () async {
              await _copyReceipt(order, restaurant);
              if (!mounted) return;
              Navigator.of(context).pop();
            },
            child: Text(AppLocalizations.of(context)!.translate('actionCopy')),
          ),
        ],
      ),
    );
  }

  Future<void> _openSupportComposer(
    PaymentRecord order, {
    required String type,
  }) async {
    final message = await showDialog<String>(
      context: context,
      builder: (_) => _SupportTicketDialog(
        orderTitle: order.title,
        type: type,
      ),
    );
    if (message == null || message.trim().isEmpty) return;

    final now = DateTime.now();
    await SupportTicketStore.instance.add(
      SupportTicket(
        id: 'ticket_${now.millisecondsSinceEpoch}',
        orderId: order.id,
        restaurantId: order.reference,
        orderTitle: order.title,
        type: type,
        message: message.trim(),
        status: 'open',
        createdAt: now,
        userId: FirebaseAuth.instance.currentUser?.uid ?? '',
        lastUpdatedAt: now,
        conversation: [
          SupportTicketMessage(
            id: 'msg_${now.millisecondsSinceEpoch}',
            author: 'user',
            message: message.trim(),
            createdAt: now,
          ),
        ],
      ),
    );
    ref.invalidate(supportTicketsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          type == 'issue'
              ? AppLocalizations.of(context)!.translate('issueReportSent')
              : AppLocalizations.of(context)!.translate('supportRequestCreated'),
        ),
      ),
    );
  }

  void _showReceipt(PaymentRecord order, Restaurant? restaurant) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _OrderReceiptSheet(
        order: order,
        restaurant: restaurant,
        onCopy: () => _copyReceipt(order, restaurant),
        onShare: () => _shareReceipt(order, restaurant),
        onDownload: () => _downloadReceipt(order, restaurant),
        onPrint: () => _printReceipt(order, restaurant),
        onPreviewExport: () => _previewReceiptExport(order, restaurant),
      ),
    );
  }
  void _reorder(
    BuildContext context,
    List<Restaurant> restaurants,
    PaymentRecord order,
  ) {
    final restaurantId = order.reference;
    Restaurant? restaurant;
    for (final item in restaurants) {
      if (item.id == restaurantId) {
        restaurant = item;
        break;
      }
    }
    if (restaurant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Restaurant for this order was not found.')),
      );
      return;
    }
    final items = (order.metadata['items'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => FoodCartEntry(
                name: item['name']?.toString() ?? 'Item',
                description: item['description']?.toString() ?? '',
                price: ((item['price'] as num?) ?? 0).toDouble(),
                quantity: ((item['quantity'] as num?) ?? 1).toInt(),
              ),
            )
            .toList() ??
        const <FoodCartEntry>[];
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No items found for reorder.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FoodCheckoutPage(
          restaurant: restaurant!,
          entries: items,
        ),
      ),
    );
  }
}

class _OrdersEmptyState extends StatelessWidget {
  const _OrdersEmptyState({
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.onPrimaryTap,
    required this.onSecondaryTap,
  });

  final String title;
  final String subtitle;
  final String primaryLabel;
  final String secondaryLabel;
  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2F3D6B), Color(0xFF1D2742)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFF8FA6E8), width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55314B8A),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _EmptyMetricPill(
                    icon: Icons.timelapse_rounded,
                    label: 'CanlÄ± status izlÉ™mÉ™',
                  ),
                  _EmptyMetricPill(
                    icon: Icons.picture_as_pdf_outlined,
                    label: 'QÉ™bz exportu',
                  ),
                  _EmptyMetricPill(
                    icon: Icons.support_agent_rounded,
                    label: 'DÉ™stÉ™k tarixÃ§É™si',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onPrimaryTap,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF1D2742),
                ),
                child: Text(primaryLabel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: onSecondaryTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70),
                ),
                child: Text(secondaryLabel),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyMetricPill extends StatelessWidget {
  const _EmptyMetricPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersPremiumEmptyState extends StatefulWidget {
  const _OrdersPremiumEmptyState({
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.onPrimaryTap,
    required this.onSecondaryTap,
  });

  final String title;
  final String subtitle;
  final String primaryLabel;
  final String secondaryLabel;
  final VoidCallback onPrimaryTap;
  final VoidCallback onSecondaryTap;

  @override
  State<_OrdersPremiumEmptyState> createState() => _OrdersPremiumEmptyStateState();
}

class _OrdersPremiumEmptyStateState extends State<_OrdersPremiumEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 720;
        final isCompact = constraints.maxWidth < 420;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isWide ? 30 : 24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF28437A), Color(0xFF131C31)],
                            ),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 34,
                                offset: Offset(0, 18),
                              ),
                              BoxShadow(
                                color: Color(0x332A5FCB),
                                blurRadius: 48,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.12),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.receipt_long_rounded,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'My Orders',
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Track your orders, receipts and support in one place.',
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.1),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.34),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'No orders yet',
                                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Start exploring restaurants and place your first order.',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: Colors.white.withValues(alpha: 0.78),
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 22),
                              GridView.count(
                                crossAxisCount: isWide ? 3 : 1,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: isWide ? 1.35 : (isCompact ? 2.05 : 2.3),
                                children: const [
                                  _EmptyDashboardStat(
                                    icon: Icons.local_shipping_outlined,
                                    value: '0',
                                    label: 'Active Orders',
                                  ),
                                  _EmptyDashboardStat(
                                    icon: Icons.picture_as_pdf_outlined,
                                    value: '0',
                                    label: 'Receipts',
                                  ),
                                  _EmptyDashboardStat(
                                    icon: Icons.support_agent_rounded,
                                    value: '0',
                                    label: 'Support Tickets',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: const [
                                  _EmptyMetricPill(
                                    icon: Icons.timelapse_rounded,
                                    label: 'Live order tracking',
                                  ),
                                  _EmptyMetricPill(
                                    icon: Icons.picture_as_pdf_outlined,
                                    label: 'Receipt export',
                                  ),
                                  _EmptyMetricPill(
                                    icon: Icons.support_agent_rounded,
                                    label: 'Support timeline',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        isWide
                            ? Row(
                                children: [
                                  Expanded(
                                    child: _EmptyActionButton(
                                      filled: true,
                                      label: widget.primaryLabel,
                                      onTap: widget.onPrimaryTap,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _EmptyActionButton(
                                      filled: false,
                                      label: widget.secondaryLabel,
                                      onTap: widget.onSecondaryTap,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: _EmptyActionButton(
                                      filled: true,
                                      label: widget.primaryLabel,
                                      onTap: widget.onPrimaryTap,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    width: double.infinity,
                                    child: _EmptyActionButton(
                                      filled: false,
                                      label: widget.secondaryLabel,
                                      onTap: widget.onSecondaryTap,
                                    ),
                                  ),
                                ],
                              ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyDashboardStat extends StatefulWidget {
  const _EmptyDashboardStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  State<_EmptyDashboardStat> createState() => _EmptyDashboardStatState();
}

class _EmptyDashboardStatState extends State<_EmptyDashboardStat> {
  bool _hovered = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: AnimatedScale(
        scale: _hovered ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: _hovered ? 0.11 : 0.08),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: _hovered ? 0.18 : 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _hovered ? 0.22 : 0.16),
                blurRadius: _hovered ? 24 : 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: _hovered ? 0.18 : 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(widget.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(height: 16),
              Text(
                widget.value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyActionButton extends StatefulWidget {
  const _EmptyActionButton({
    required this.filled,
    required this.label,
    required this.onTap,
  });

  final bool filled;
  final String label;
  final VoidCallback onTap;

  @override
  State<_EmptyActionButton> createState() => _EmptyActionButtonState();
}

class _EmptyActionButtonState extends State<_EmptyActionButton> {
  bool _hovered = false;
  bool _pressed = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.985 : (_hovered ? 1.02 : 1.0);
    final filled = widget.filled;
    final borderRadius = BorderRadius.circular(18);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _setHovered(true),
      onExit: (_) {
        _setHovered(false);
        _setPressed(false);
      },
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              boxShadow: [
                if (filled)
                  BoxShadow(
                    color: const Color(0xFFE5C768).withValues(
                      alpha: _hovered ? 0.34 : 0.18,
                    ),
                    blurRadius: _hovered ? 28 : 16,
                    offset: const Offset(0, 10),
                  )
                else
                  BoxShadow(
                    color: Colors.black.withValues(alpha: _hovered ? 0.18 : 0.1),
                    blurRadius: _hovered ? 20 : 12,
                    offset: const Offset(0, 8),
                  ),
              ],
            ),
            child: filled
                ? FilledButton(
                    onPressed: widget.onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE5C768),
                      foregroundColor: const Color(0xFF151515),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 17),
                      shape: RoundedRectangleBorder(borderRadius: borderRadius),
                    ),
                    child: Text(
                      widget.label,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  )
                : OutlinedButton(
                    onPressed: widget.onTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
                      backgroundColor: Colors.white.withValues(
                        alpha: _hovered ? 0.06 : 0.03,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 17),
                      shape: RoundedRectangleBorder(borderRadius: borderRadius),
                    ),
                    child: Text(
                      widget.label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

enum _OrdersFilter { active, completed, canceled }

class _OrdersFilterBar extends StatelessWidget {
  const _OrdersFilterBar({
    required this.selectedFilter,
    required this.onChanged,
  });

  final _OrdersFilter selectedFilter;
  final ValueChanged<_OrdersFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _OrdersFilterChip(
            label: 'Active',
            selected: selectedFilter == _OrdersFilter.active,
            onTap: () => onChanged(_OrdersFilter.active),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _OrdersFilterChip(
            label: 'Completed',
            selected: selectedFilter == _OrdersFilter.completed,
            onTap: () => onChanged(_OrdersFilter.completed),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _OrdersFilterChip(
            label: 'Canceled',
            selected: selectedFilter == _OrdersFilter.canceled,
            onTap: () => onChanged(_OrdersFilter.canceled),
          ),
        ),
      ],
    );
  }
}

class _OrdersFilterChip extends StatelessWidget {
  const _OrdersFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF171717) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? const Color(0xFF171717) : const Color(0xFFE7DED2),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : const Color(0xFF6F695F),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderReviewDraft {
  const _OrderReviewDraft({
    required this.rating,
    required this.comment,
  });

  final int rating;
  final String comment;
}

class _OrderReviewDialog extends StatefulWidget {
  const _OrderReviewDialog();

  @override
  State<_OrderReviewDialog> createState() => _OrderReviewDialogState();
}

class _OrderReviewDialogState extends State<_OrderReviewDialog> {
  int _rating = 5;
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rate Order'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Catdirilma ve sifaris ucun qisa rey yaz.',
            style: TextStyle(color: Color(0xFF6F695F)),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(5, (index) {
              final star = index + 1;
              return IconButton(
                onPressed: () => setState(() => _rating = star),
                icon: Icon(
                  star <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                  color: const Color(0xFFE0B15A),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commentController,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Meselen: yemek isti geldi, catdirilma suretli oldu...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Bagla'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              _OrderReviewDraft(
                rating: _rating,
                comment: _commentController.text.trim().isEmpty
                    ? 'Great food and smooth delivery.'
                    : _commentController.text.trim(),
              ),
            );
          },
          child: const Text('Gonder'),
        ),
      ],
    );
  }
}

class _SupportTicketDialog extends StatefulWidget {
  const _SupportTicketDialog({
    required this.orderTitle,
    required this.type,
  });

  final String orderTitle;
  final String type;

  @override
  State<_SupportTicketDialog> createState() => _SupportTicketDialogState();
}

class _SupportTicketDialogState extends State<_SupportTicketDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.type == 'issue'
          ? 'Order detail problem: '
          : 'Men bu sifarisle bagli komek isteyirem: ',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.type == 'issue' ? 'Report issue' : 'Support request'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.orderTitle,
            style: const TextStyle(
              color: Color(0xFF6F695F),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Mesajinizi yazin',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Bagla'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Gonder'),
        ),
      ],
    );
  }
}

class _SupportTicketsPage extends ConsumerWidget {
  const _SupportTicketsPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(supportTicketsProvider);
    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Support Tickets',
          style: TextStyle(
            color: Color(0xFF171717),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ticketsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => const Center(
          child: Text('Support ticketleri yuklemek mumkun olmadi.'),
        ),
        data: (tickets) {
          if (tickets.isEmpty) {
            return const Center(
              child: Text(
                'Hele support sorgusu yoxdur.',
                style: TextStyle(
                  color: Color(0xFF6F695F),
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: tickets.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              final isIssue = ticket.type == 'issue';
              return InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _SupportTicketDetailPage(ticket: ticket),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFEAE2D7)),
                  ),
	                  child: Column(
	                    crossAxisAlignment: CrossAxisAlignment.start,
	                    children: [
	                      Row(
                      children: [
                        Icon(
                          isIssue
                              ? Icons.report_problem_outlined
                              : Icons.help_outline_rounded,
                          color: isIssue
                              ? const Color(0xFFB56A1A)
                              : AppDesignSystem.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            ticket.orderTitle,
                            style: const TextStyle(
                              color: Color(0xFF171717),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F2E8),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            ticket.status,
                            style: const TextStyle(
                              color: Color(0xFF6F695F),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
	                      const SizedBox(height: 10),
	                      Text(
                      ticket.message,
                      style: const TextStyle(
                        color: Color(0xFF4B463F),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
	                      const SizedBox(height: 8),
	                      Text(
                      (ticket.lastUpdatedAt ?? ticket.createdAt)
                          .toLocal()
                          .toString()
                          .split('.')
                          .first,
                      style: const TextStyle(
                        color: Color(0xFF8B847A),
                        fontSize: 12,
                      ),
	                    ),
	                  ],
	                ),
	              ),
	            );
            },
          );
        },
      ),
    );
  }
}

class _SupportTicketDetailPage extends ConsumerStatefulWidget {
  const _SupportTicketDetailPage({
    required this.ticket,
  });

  final SupportTicket ticket;

  @override
  ConsumerState<_SupportTicketDetailPage> createState() =>
      _SupportTicketDetailPageState();
}

class _SupportTicketDetailPageState
    extends ConsumerState<_SupportTicketDetailPage> {
  final TextEditingController _messageController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    final now = DateTime.now();
    final base = widget.ticket;
    final nextConversation = [
      ...base.conversation,
      SupportTicketMessage(
        id: 'msg_${now.microsecondsSinceEpoch}',
        author: 'user',
        message: text,
        createdAt: now,
      ),
      SupportTicketMessage(
        id: 'msg_${now.microsecondsSinceEpoch}_support',
        author: 'support',
        message: base.type == 'issue'
            ? 'Issue qeyde alindi. Komandamiz yoxlayir.'
            : 'Sorgunuz qebul edildi. Qisa zamanda geri donus olacaq.',
        createdAt: now.add(const Duration(minutes: 1)),
      ),
    ];

    final updated = base.copyWith(
      message: text,
      status: 'in_review',
      conversation: nextConversation,
      lastUpdatedAt: now,
    );
    await SupportTicketStore.instance.update(updated);
    ref.invalidate(supportTicketsProvider);
    if (!mounted) return;
    _messageController.clear();
    setState(() => _isSending = false);
  }

  Future<void> _markResolved() async {
    final updated = widget.ticket.copyWith(
      status: 'resolved',
      lastUpdatedAt: DateTime.now(),
    );
    await SupportTicketStore.instance.update(updated);
    ref.invalidate(supportTicketsProvider);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ticketsAsync = ref.watch(supportTicketsProvider);
    final accentColor = widget.ticket.type == 'issue'
        ? const Color(0xFFB56A1A)
        : AppDesignSystem.primary;

    return ticketsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text('Support ticketini yuklemek mumkun olmadi.'),
        ),
      ),
      data: (tickets) {
        final ticket = tickets.firstWhere(
          (entry) => entry.id == widget.ticket.id,
          orElse: () => widget.ticket,
        );
        final messages = ticket.conversation.isNotEmpty
            ? ticket.conversation
            : [
                SupportTicketMessage(
                  id: '${widget.ticket.id}_seed',
                  author: 'user',
                  message: widget.ticket.message,
                  createdAt: widget.ticket.createdAt,
                ),
              ];

        return Scaffold(
          backgroundColor: const Color(0xFFF6F4F1),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.orderTitle,
                  style: const TextStyle(
                    color: Color(0xFF171717),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  ticket.status,
                  style: const TextStyle(
                    color: Color(0xFF8B847A),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: _markResolved,
                child: const Text('Resolve'),
              ),
            ],
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFEAE2D7)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        ticket.type == 'issue'
                            ? Icons.report_problem_outlined
                            : Icons.support_agent_rounded,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ticket.message,
                        style: const TextStyle(
                          color: Color(0xFF4B463F),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: messages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isSupport = message.author == 'support';
                    return Align(
                      alignment: isSupport
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 320),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSupport ? Colors.white : const Color(0xFF171717),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSupport
                                ? const Color(0xFFEAE2D7)
                                : Colors.transparent,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message.message,
                              style: TextStyle(
                                color: isSupport
                                    ? const Color(0xFF171717)
                                    : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              message.createdAt.toLocal().toString().split('.').first,
                              style: TextStyle(
                                color: isSupport
                                    ? const Color(0xFF8B847A)
                                    : Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Support mesaji yazin',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(
                                color: Color(0xFFEAE2D7),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _isSending ? null : _sendReply,
                        style: FilledButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 18,
                          ),
                        ),
                        child: Text(_isSending ? '...' : 'Gonder'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OrderReceiptSheet extends StatelessWidget {
  const _OrderReceiptSheet({
    required this.order,
    required this.restaurant,
    required this.onCopy,
    required this.onShare,
    required this.onDownload,
    required this.onPrint,
    required this.onPreviewExport,
  });

  final PaymentRecord order;
  final Restaurant? restaurant;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onDownload;
  final VoidCallback onPrint;
  final VoidCallback onPreviewExport;

  @override
  Widget build(BuildContext context) {
    final items = (order.metadata['items'] as List?)?.cast<Map>() ?? const [];
    final subtotal = items.fold<double>(
      0,
      (sum, item) => sum + (((item['total'] as num?) ?? 0).toDouble()),
    );
    final delivery = order.amount > subtotal ? order.amount - subtotal : 0.0;
    final method = order.metadata['paymentMethod']?.toString() ?? 'Card';

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 24, 12, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Receipt',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF171717),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              restaurant?.name ?? order.title,
              style: const TextStyle(
                color: Color(0xFF6F695F),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            _ReceiptRow(label: 'Order ID', value: order.id),
            _ReceiptRow(
              label: 'Date',
              value: order.createdAt.toLocal().toString().split('.').first,
            ),
            _ReceiptRow(label: 'Status', value: _statusLabel(order)),
            _ReceiptRow(label: 'Payment', value: method),
            const Divider(height: 28),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReceiptRow(
                  label: '${item['name'] ?? 'Item'} x${item['quantity'] ?? 1}',
                  value: (((item['total'] as num?) ?? 0).toDouble()).toStringAsFixed(2),
                ),
              ),
            ),
            if (items.isNotEmpty) const Divider(height: 28),
            _ReceiptRow(label: 'Subtotal', value: subtotal.toStringAsFixed(2)),
            _ReceiptRow(label: 'Delivery', value: delivery.toStringAsFixed(2)),
            const SizedBox(height: 8),
            _ReceiptRow(
              label: 'Total',
              value: '${order.amount.toStringAsFixed(2)} ${order.currency}',
              bold: true,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_all_outlined),
                  label: const Text('Copy'),
                ),
                OutlinedButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.mail_outline_rounded),
                  label: const Text('Share'),
                ),
                OutlinedButton.icon(
                  onPressed: onDownload,
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Download'),
                ),
                OutlinedButton.icon(
                  onPressed: onPrint,
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Print'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onPreviewExport,
                  icon: const Icon(Icons.ios_share_outlined),
                  label: const Text('Export'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderNotification {
  const _OrderNotification({
    required this.title,
    required this.message,
    required this.createdAt,
  });

  final String title;
  final String message;
  final DateTime createdAt;
}

String _buildReceiptExportText(PaymentRecord order, Restaurant? restaurant) {
  final items = (order.metadata['items'] as List?)?.cast<Map>() ?? const [];
  final buffer = StringBuffer()
    ..writeln('Receipt')
    ..writeln(restaurant?.name ?? order.title)
    ..writeln('Order ID: ${order.id}')
    ..writeln('Date: ${order.createdAt.toLocal().toString().split('.').first}')
    ..writeln('Status: ${_statusLabel(order)}')
    ..writeln(
      'Payment: ${order.metadata['paymentMethod']?.toString() ?? 'Card'}',
    )
    ..writeln('');

  for (final item in items) {
    buffer.writeln(
      '${item['name'] ?? 'Item'} x${item['quantity'] ?? 1} - '
      '${(((item['total'] as num?) ?? 0).toDouble()).toStringAsFixed(2)}',
    );
  }

  buffer
    ..writeln('')
    ..writeln('Total: ${order.amount.toStringAsFixed(2)} ${order.currency}');
  return buffer.toString().trim();
}

Future<Uint8List> _buildReceiptPdf(
  PaymentRecord order,
  Restaurant? restaurant,
) async {
  final items = (order.metadata['items'] as List?)?.cast<Map>() ?? const [];
  final subtotal = items.fold<double>(
    0,
    (sum, item) => sum + (((item['total'] as num?) ?? 0).toDouble()),
  );
  final delivery = order.amount > subtotal ? order.amount - subtotal : 0.0;
  final method = order.metadata['paymentMethod']?.toString() ?? 'Card';
  final doc = pw.Document();

  doc.addPage(
    pw.MultiPage(
      margin: const pw.EdgeInsets.all(24),
      build: (context) => [
        pw.Text(
          'Receipt',
          style: pw.TextStyle(
            fontSize: 24,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Text(restaurant?.name ?? order.title),
        pw.SizedBox(height: 16),
        pw.Text('Order ID: ${order.id}'),
        pw.Text('Date: ${order.createdAt.toLocal().toString().split('.').first}'),
        pw.Text('Status: ${_statusLabel(order)}'),
        pw.Text('Payment: $method'),
        pw.SizedBox(height: 16),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColor.fromHex('#DDDDDD')),
          columnWidths: {
            0: const pw.FlexColumnWidth(4),
            1: const pw.FlexColumnWidth(1.2),
            2: const pw.FlexColumnWidth(1.6),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF4F1EB)),
              children: [
                _pdfCell('Item', isHeader: true),
                _pdfCell('Qty', isHeader: true),
                _pdfCell('Total', isHeader: true),
              ],
            ),
            ...items.map(
              (item) => pw.TableRow(
                children: [
                  _pdfCell((item['name'] ?? 'Item').toString()),
                  _pdfCell((item['quantity'] ?? 1).toString()),
                  _pdfCell((((item['total'] as num?) ?? 0).toDouble()).toStringAsFixed(2)),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text('Subtotal: ${subtotal.toStringAsFixed(2)}'),
              pw.Text('Delivery: ${delivery.toStringAsFixed(2)}'),
              pw.SizedBox(height: 6),
              pw.Text(
                'Total: ${order.amount.toStringAsFixed(2)} ${order.currency}',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  return doc.save();
}

pw.Widget _pdfCell(String text, {bool isHeader = false}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.all(8),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 11,
        fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    ),
  );
}

class _OrderNotificationsSheet extends StatelessWidget {
  const _OrderNotificationsSheet({
    required this.notifications,
    required this.onClear,
  });

  final List<_OrderNotification> notifications;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 24, 12, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Order Updates',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF171717),
                    ),
                  ),
                ),
                if (notifications.isNotEmpty)
                  TextButton(onPressed: onClear, child: const Text('Clear')),
              ],
            ),
            const SizedBox(height: 8),
            if (notifications.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'No updates yet.',
                  style: TextStyle(color: Color(0xFF6F695F)),
                ),
              )
            else
              ...notifications.take(8).map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.notifications_active_outlined,
                    color: Color(0xFFE0B15A),
                  ),
                  title: Text(item.title),
                  subtitle: Text(
                    '${item.message}\n${item.createdAt.toLocal().toString().split('.').first}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SupportActionsCard extends ConsumerWidget {
  const _SupportActionsCard({
    required this.order,
    required this.onHelp,
    required this.onReportIssue,
  });

  final PaymentRecord order;
  final VoidCallback onHelp;
  final VoidCallback onReportIssue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(supportTicketsProvider);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEAE2D7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Support',
            style: TextStyle(
              color: Color(0xFF171717),
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          ticketsAsync.when(
            data: (tickets) {
              final related = tickets
                  .where((ticket) => ticket.orderId == order.id)
                  .toList();
              if (related.isEmpty) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F5EE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE8DCC7)),
                ),
                child: Text(
                  ' support request(s). Latest:  - ',
                  style: const TextStyle(
                    color: Color(0xFF6F695F),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onHelp,
                  icon: const Icon(Icons.help_outline_rounded),
                  label: const Text('Help'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: onReportIssue,
                  icon: const Icon(Icons.report_problem_outlined),
                  label: const Text('Report issue'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const _SupportTicketsPage(),
                  ),
                );
              },
              icon: const Icon(Icons.forum_outlined),
              label: const Text('Open support center'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final color = bold ? const Color(0xFF171717) : const Color(0xFF6F695F);
    final weight = bold ? FontWeight.w800 : FontWeight.w600;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: color, fontWeight: weight),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: weight),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.restaurant,
    required this.onOpenDetails,
    required this.onReorder,
    required this.onReceipt,
    this.onCancel,
    this.onRate,
  });

  final PaymentRecord order;
  final Restaurant? restaurant;
  final VoidCallback onOpenDetails;
  final VoidCallback onReorder;
  final VoidCallback onReceipt;
  final VoidCallback? onCancel;
  final VoidCallback? onRate;

  @override
  Widget build(BuildContext context) {
    final items = (order.metadata['items'] as List?)?.cast<Map>() ?? const [];
    final method = order.metadata['paymentMethod']?.toString() ?? 'Card';
    final stages = _statusStages(order);
    final activeIndex = _statusStageIndex(order);
    final progress = _statusProgress(order);
    final eta = _estimatedDeliveryTime(order);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onOpenDetails,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFEAE2D7)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF191714),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: Color(0xFFE0B15A),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: Color(0xFF171717),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      order.createdAt.toLocal().toString().split('.').first,
                      style: const TextStyle(
                        color: Color(0xFF8B847A),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _statusBackground(order),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabel(order),
                  style: TextStyle(
                    color: _statusForeground(order),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFBF8F3),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF0E7DA)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _InfoStat(
                    label: 'Total',
                    value: '${order.amount.toStringAsFixed(2)} ${order.currency}',
                  ),
                ),
                Container(
                  width: 1,
                  height: 34,
                  color: const Color(0xFFE7DCCB),
                ),
                Expanded(
                  child: _InfoStat(
                    label: restaurant == null ? 'Payment' : 'Location',
                    value: restaurant == null
                        ? method
                        : '${restaurant!.city}, ${restaurant!.district}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF191714),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B261F),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.schedule_outlined,
                    color: Color(0xFFE0B15A),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimated Delivery',
                        style: TextStyle(
                          color: Color(0xFFD7C6AA),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        eta,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _OrderTimeline(
            stages: stages,
            activeIndex: activeIndex,
            accentColor: _statusAccent(order),
          ),
          const SizedBox(height: 14),
          _OrderProgressPanel(
            label: _statusProgressLabel(order),
            progress: progress,
            accentColor: _statusAccent(order),
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF9F5EE),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Items',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF171717),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...items.take(4).map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0B15A),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${item['name']} x${item['quantity']}',
                              style: const TextStyle(color: Color(0xFF171717)),
                            ),
                          ),
                          Text(
                            (((item['total'] as num?) ?? 0).toDouble())
                                .toStringAsFixed(2),
                            style: const TextStyle(
                              color: Color(0xFF6F695F),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              if (onCancel != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF9A3D35),
                      side: const BorderSide(color: Color(0xFFE9C8C3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (onRate != null) ...[
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: onRate,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFF1D9),
                      foregroundColor: const Color(0xFF9A6700),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Rate'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: OutlinedButton(
                  onPressed: onReceipt,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6F695F),
                    side: const BorderSide(color: Color(0xFFE7DED2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Receipt'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: onReorder,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF171717),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Reorder'),
                ),
              ),
            ],
          ),
        ],
        ),
      ),
    );
  }
}

class OrderDetailsPage extends StatelessWidget {
  const OrderDetailsPage({
    super.key,
    required this.order,
    required this.restaurant,
    required this.onReorder,
    required this.onReceipt,
    required this.onHelp,
    required this.onReportIssue,
    this.onCancel,
    this.onRate,
  });

  final PaymentRecord order;
  final Restaurant? restaurant;
  final VoidCallback onReorder;
  final VoidCallback onReceipt;
  final VoidCallback onHelp;
  final VoidCallback onReportIssue;
  final VoidCallback? onCancel;
  final VoidCallback? onRate;

  void _openTracking(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderTrackingPage(
          order: order,
          restaurant: restaurant,
          onHelp: onHelp,
          onReportIssue: onReportIssue,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = (order.metadata['items'] as List?)?.cast<Map>() ?? const [];
    final method = order.metadata['paymentMethod']?.toString() ?? 'Card';
    final accentColor = _statusAccent(order);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Order Details',
          style: TextStyle(
            color: Color(0xFF171717),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF171717),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _statusLabel(order),
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  restaurant?.name ?? order.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  order.createdAt.toLocal().toString().split('.').first,
                  style: const TextStyle(
                    color: Color(0xFFD0C6B8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _DetailStat(
                        label: 'Total',
                        value: '${order.amount.toStringAsFixed(2)} ${order.currency}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DetailStat(
                        label: 'ETA',
                        value: _estimatedDeliveryTime(order),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _OrderTimeline(
            stages: _statusStages(order),
            activeIndex: _statusStageIndex(order),
            accentColor: accentColor,
          ),
          const SizedBox(height: 14),
          _OrderProgressPanel(
            label: _statusProgressLabel(order),
            progress: _statusProgress(order),
            accentColor: accentColor,
          ),
          const SizedBox(height: 16),
          _TrackingMapCard(
            order: order,
            restaurant: restaurant,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () => _openTracking(context),
              icon: const Icon(Icons.route_rounded),
              label: const Text('Open full tracking'),
            ),
          ),
          const SizedBox(height: 16),
          _CourierContactCard(order: order),
          const SizedBox(height: 16),
          _SupportActionsCard(
            order: order,
            onHelp: onHelp,
            onReportIssue: onReportIssue,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFEAE2D7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Delivery & Payment',
                  style: TextStyle(
                    color: Color(0xFF171717),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  label: 'Address',
                  value: restaurant?.address ?? 'Address not available',
                ),
                const SizedBox(height: 10),
                _DetailRow(
                  icon: Icons.map_outlined,
                  label: 'Area',
                  value: restaurant == null
                      ? 'Restaurant information unavailable'
                      : '${restaurant!.city}, ${restaurant!.district}',
                ),
                const SizedBox(height: 10),
                _DetailRow(
                  icon: Icons.credit_card_outlined,
                  label: 'Payment',
                  value: method,
                ),
              ],
            ),
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFEAE2D7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ordered Items',
                    style: TextStyle(
                      color: Color(0xFF171717),
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9F5EE),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.restaurant_menu,
                              color: Color(0xFFE0B15A),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['name']?.toString() ?? 'Item',
                                  style: const TextStyle(
                                    color: Color(0xFF171717),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Quantity: ${item['quantity'] ?? 1}',
                                  style: const TextStyle(
                                    color: Color(0xFF8B847A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            (((item['total'] as num?) ?? 0).toDouble())
                                .toStringAsFixed(2),
                            style: const TextStyle(
                              color: Color(0xFF171717),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          children: [
            if (onCancel != null) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF9A3D35),
                    side: const BorderSide(color: Color(0xFFE9C8C3)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            if (onRate != null) ...[
              Expanded(
                child: FilledButton.tonal(
                  onPressed: onRate,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFF1D9),
                    foregroundColor: const Color(0xFF9A6700),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('Rate'),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: onReceipt,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF6F695F),
                  side: const BorderSide(color: Color(0xFFE7DED2)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text('Receipt'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: onReorder,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF171717),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text('Reorder'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OrderTrackingPage extends StatelessWidget {
  const OrderTrackingPage({
    super.key,
    required this.order,
    required this.restaurant,
    required this.onHelp,
    required this.onReportIssue,
  });

  final PaymentRecord order;
  final Restaurant? restaurant;
  final VoidCallback onHelp;
  final VoidCallback onReportIssue;

  @override
  Widget build(BuildContext context) {
    final accentColor = _statusAccent(order);
    return Scaffold(
      backgroundColor: const Color(0xFF111111),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Order Tracking',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFF2E2A24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  restaurant?.name ?? order.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _statusLabel(order),
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                _TrackingMapCard(
                  order: order,
                  restaurant: restaurant,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF181818),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF2B2722)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tracking Timeline',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                _OrderTimeline(
                  stages: _statusStages(order),
                  activeIndex: _statusStageIndex(order),
                  accentColor: accentColor,
                ),
                const SizedBox(height: 14),
                _OrderProgressPanel(
                  label: _statusProgressLabel(order),
                  progress: _statusProgress(order),
                  accentColor: accentColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _CourierContactCard(order: order),
          const SizedBox(height: 16),
          _SupportActionsCard(
            order: order,
            onHelp: onHelp,
            onReportIssue: onReportIssue,
          ),
        ],
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFD0C6B8),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingMapCard extends StatelessWidget {
  const _TrackingMapCard({
    required this.order,
    required this.restaurant,
  });

  final PaymentRecord order;
  final Restaurant? restaurant;

  @override
  Widget build(BuildContext context) {
    final accentColor = _statusAccent(order);
    final steps = _trackingSteps(order);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF171717),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Live Tracking',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 190,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF24201C),
                  Color(0xFF121212),
                ],
              ),
              border: Border.all(color: const Color(0xFF2E2923)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MapGridPainter(),
                  ),
                ),
                Positioned(
                  left: 28,
                  top: 34,
                  child: _MapPin(
                    icon: Icons.storefront,
                    label: restaurant?.name ?? 'Restaurant',
                    color: const Color(0xFFE0B15A),
                  ),
                ),
                Positioned(
                  right: 30,
                  bottom: 28,
                  child: _MapPin(
                    icon: Icons.home_rounded,
                    label: 'Delivery',
                    color: accentColor,
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _RoutePainter(accentColor: accentColor),
                    ),
                  ),
                ),
                if (order.status == 'processing' || order.status == 'completed')
                  Positioned(
                    left: order.status == 'completed' ? 220 : 150,
                    top: order.status == 'completed' ? 120 : 92,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.delivery_dining,
                        color: accentColor,
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: step.isActive
                          ? accentColor
                          : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Icon(
                      step.icon,
                      color: step.isActive ? Colors.white : const Color(0xFFD0C6B8),
                      size: 15,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      step.label,
                      style: TextStyle(
                        color: step.isActive
                            ? Colors.white
                            : const Color(0xFFD0C6B8),
                        fontWeight: step.isActive ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CourierContactCard extends StatelessWidget {
  const _CourierContactCard({
    required this.order,
  });

  final PaymentRecord order;

  @override
  Widget build(BuildContext context) {
    final courier = _courierProfile(order);
    final accentColor = _statusAccent(order);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEAE2D7)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: const Color(0xFF191714),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(
                    courier.initials,
                    style: const TextStyle(
                      color: Color(0xFFE0B15A),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Courier',
                      style: TextStyle(
                        color: Color(0xFF8B847A),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      courier.name,
                      style: const TextStyle(
                        color: Color(0xFF171717),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      courier.phone,
                      style: const TextStyle(
                        color: Color(0xFF6F695F),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _CourierChatPage(
                          order: order,
                          courier: courier,
                        ),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF171717),
                    side: const BorderSide(color: Color(0xFFE5D7C4)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Chat'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Calling ${courier.name}...'),
                        backgroundColor: accentColor,
                      ),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.call_outlined, size: 18),
                  label: const Text('Call'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CourierChatPage extends StatefulWidget {
  const _CourierChatPage({
    required this.order,
    required this.courier,
  });

  final PaymentRecord order;
  final _CourierProfile courier;

  @override
  State<_CourierChatPage> createState() => _CourierChatPageState();
}

class _CourierChatPageState extends State<_CourierChatPage> {
  late final TextEditingController _messageController;
  late final List<_ChatMessage> _messages;
  bool _isCourierTyping = false;
  _ChatAttachment? _pendingAttachment;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _messages = List<_ChatMessage>.from(
      _demoCourierMessages(widget.order, widget.courier),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty && _pendingAttachment == null) return;

    final outgoingText = text.isNotEmpty
        ? text
        : _pendingAttachment!.type == 'image'
            ? '[Photo] ${_pendingAttachment!.label}'
            : '[Voice] ${_pendingAttachment!.label}';

    setState(() {
      _messages.add(
        _ChatMessage(
          text: outgoingText,
          time: _chatTimestamp(),
          isCourier: false,
          deliveryState: 'sent',
        ),
      );
      _messageController.clear();
      _pendingAttachment = null;
      _isCourierTyping = true;
    });

    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        for (var i = _messages.length - 1; i >= 0; i--) {
          final message = _messages[i];
          if (!message.isCourier) {
            _messages[i] = message.copyWith(deliveryState: 'seen');
            break;
          }
        }
        _messages.add(
          _ChatMessage(
            text: _autoReplyForMessage(widget.order, outgoingText),
            time: _chatTimestamp(),
            isCourier: true,
          ),
        );
        _isCourierTyping = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final courier = widget.courier;
    final accentColor = _statusAccent(order);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F4F1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF191714),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  courier.initials,
                  style: const TextStyle(
                    color: Color(0xFFE0B15A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  courier.name,
                  style: const TextStyle(
                    color: Color(0xFF171717),
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  _statusProgressLabel(order),
                  style: const TextStyle(
                    color: Color(0xFF8B847A),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Calling ${courier.name}...'),
                  backgroundColor: accentColor,
                ),
              );
            },
            icon: const Icon(Icons.call_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF171717),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order Chat',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.title,
                        style: const TextStyle(
                          color: Color(0xFFD0C6B8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _estimatedDeliveryTime(order),
                    style: TextStyle(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: _messages.length + (_isCourierTyping ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    children: [
                      const _ChatDateSeparator(label: 'Today'),
                      const SizedBox(height: 10),
                      _buildChatItem(context, index, accentColor),
                    ],
                  );
                }
                return _buildChatItem(context, index, accentColor);
              },
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFEAE2D7)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_pendingAttachment != null) ...[
                    _AttachmentPreviewChip(
                      attachment: _pendingAttachment!,
                      onRemove: () => setState(() => _pendingAttachment = null),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      _ChatActionButton(
                        icon: Icons.image_outlined,
                        onTap: () {
                          setState(() {
                            _pendingAttachment = const _ChatAttachment(
                              type: 'image',
                              label: 'delivery_photo.jpg',
                            );
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      _ChatActionButton(
                        icon: Icons.mic_none_rounded,
                        onTap: () {
                          setState(() {
                            _pendingAttachment = const _ChatAttachment(
                              type: 'voice',
                              label: 'Voice note 0:08',
                            );
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: const InputDecoration(
                            hintText: 'Message courier...',
                            hintStyle: TextStyle(
                              color: Color(0xFF8B847A),
                              fontWeight: FontWeight.w500,
                            ),
                            border: InputBorder.none,
                            isCollapsed: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10),
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: _sendMessage,
                        style: FilledButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Send'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatItem(BuildContext context, int index, Color accentColor) {
    if (_isCourierTyping && index == _messages.length) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 120),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TypingDot(delay: 0),
              SizedBox(width: 4),
              _TypingDot(delay: 120),
              SizedBox(width: 4),
              _TypingDot(delay: 240),
            ],
          ),
        ),
      );
    }
    final message = _messages[index];
    return Align(
      alignment: message.isCourier
          ? Alignment.centerLeft
          : Alignment.centerRight,
      child: Column(
        crossAxisAlignment: message.isCourier
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 280),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: message.isCourier
                  ? Colors.white
                  : accentColor,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 16,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message.text,
                  style: TextStyle(
                    color: message.isCourier
                        ? const Color(0xFF171717)
                        : Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message.time,
                  style: TextStyle(
                    color: message.isCourier
                        ? const Color(0xFF8B847A)
                        : Colors.white.withValues(alpha: 0.78),
                    fontSize: 11,
                  ),
                ),
                if (!message.isCourier) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _deliveryStateIcon(message.deliveryState),
                        size: 13,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _deliveryStateLabel(message.deliveryState),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (message.reaction != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFEAE2D7)),
              ),
              child: Text(
                message.reaction!,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChatDateSeparator extends StatelessWidget {
  const _ChatDateSeparator({
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: Color(0xFFE5DDD1))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8B847A),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const Expanded(child: Divider(color: Color(0xFFE5DDD1))),
      ],
    );
  }
}

class _TypingDot extends StatefulWidget {
  const _TypingDot({
    required this.delay,
  });

  final int delay;

  @override
  State<_TypingDot> createState() => _TypingDotState();
}

class _TypingDotState extends State<_TypingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _animation = Tween<double>(begin: 0.35, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    Future<void>.delayed(Duration(milliseconds: widget.delay), () {
      if (!mounted) return;
      _controller.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: _animation.value,
          child: child,
        );
      },
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: const Color(0xFF8B847A),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _ChatActionButton extends StatelessWidget {
  const _ChatActionButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: const Color(0xFFF8F2E8),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icon,
          color: const Color(0xFF171717),
          size: 20,
        ),
      ),
    );
  }
}

class _AttachmentPreviewChip extends StatelessWidget {
  const _AttachmentPreviewChip({
    required this.attachment,
    required this.onRemove,
  });

  final _ChatAttachment attachment;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isImage = attachment.type == 'image';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F2E8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            isImage ? Icons.image_outlined : Icons.mic_none_rounded,
            color: const Color(0xFF171717),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              attachment.label,
              style: const TextStyle(
                color: Color(0xFF171717),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(999),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(
                Icons.close,
                size: 18,
                color: Color(0xFF6F695F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 12,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(maxWidth: 96),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2C2722)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (double x = 24; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 22; y < size.height; y += 38) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({
    required this.accentColor,
  });

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(54, 52)
      ..cubicTo(
        size.width * 0.38,
        size.height * 0.18,
        size.width * 0.42,
        size.height * 0.68,
        size.width - 56,
        size.height - 46,
      );

    final routePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final shadowPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, shadowPaint);
    canvas.drawPath(path, routePaint);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.accentColor != accentColor;
  }
}

class _TrackingStep {
  const _TrackingStep({
    required this.icon,
    required this.label,
    required this.isActive,
  });

  final IconData icon;
  final String label;
  final bool isActive;
}

class _CourierProfile {
  const _CourierProfile({
    required this.name,
    required this.phone,
    required this.initials,
  });

  final String name;
  final String phone;
  final String initials;
}

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.time,
    required this.isCourier,
    this.deliveryState = 'seen',
    this.reaction,
  });

  final String text;
  final String time;
  final bool isCourier;
  final String deliveryState;
  final String? reaction;

  _ChatMessage copyWith({
    String? text,
    String? time,
    bool? isCourier,
    String? deliveryState,
    String? reaction,
  }) {
    return _ChatMessage(
      text: text ?? this.text,
      time: time ?? this.time,
      isCourier: isCourier ?? this.isCourier,
      deliveryState: deliveryState ?? this.deliveryState,
      reaction: reaction ?? this.reaction,
    );
  }
}

class _ChatAttachment {
  const _ChatAttachment({
    required this.type,
    required this.label,
  });

  final String type;
  final String label;
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: const Color(0xFFF9F5EE),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFFE0B15A), size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF8B847A),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF171717),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoStat extends StatelessWidget {
  const _InfoStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8B847A),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF171717),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTimeline extends StatelessWidget {
  const _OrderTimeline({
    required this.stages,
    required this.activeIndex,
    required this.accentColor,
  });

  final List<String> stages;
  final int activeIndex;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Order Status',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF171717),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (var i = 0; i < stages.length; i++) ...[
              _TimelineNode(
                label: stages[i],
                isActive: i <= activeIndex,
                accentColor: accentColor,
              ),
              if (i != stages.length - 1)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 18),
                    color: i < activeIndex
                        ? accentColor
                        : const Color(0xFFE8DED2),
                  ),
                ),
            ],
          ],
        ),
      ],
    );
  }
}

class _OrderProgressPanel extends StatelessWidget {
  const _OrderProgressPanel({
    required this.label,
    required this.progress,
    required this.accentColor,
  });

  final String label;
  final double progress;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final progressPercent = (progress * 100).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFCFAF6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0E7DA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF171717),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$progressPercent%',
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: const Color(0xFFEAE1D4),
              valueColor: AlwaysStoppedAnimation<Color>(accentColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.label,
    required this.isActive,
    required this.accentColor,
  });

  final String label;
  final bool isActive;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: Column(
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: isActive ? accentColor : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isActive ? accentColor : const Color(0xFFD8CCBE),
                width: 2,
              ),
            ),
            child: isActive
                ? const Icon(
                    Icons.check,
                    size: 11,
                    color: Colors.white,
                  )
                : null,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? const Color(0xFF171717) : const Color(0xFF8B847A),
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

bool _isCompleted(PaymentRecord order) => order.status == 'completed';

bool _isCanceled(PaymentRecord order) =>
    order.status == 'canceled' || order.status == 'cancelled';

String? _nextSimulatedStatus(PaymentRecord order) {
  if (order.status == 'pending') return 'processing';
  if (order.status == 'paid' || order.status == 'demo_paid') return 'processing';
  if (order.status == 'processing') return 'on_the_way';
  if (order.status == 'on_the_way') return 'completed';
  return null;
}

String _labelForStatus(String status) {
  if (status == 'pending') return 'Pending';
  if (status == 'paid' || status == 'demo_paid') return 'Confirmed';
  if (status == 'processing') return 'Preparing';
  if (status == 'on_the_way') return 'On the way';
  if (status == 'completed') return 'Delivered';
  if (status == 'canceled' || status == 'cancelled') return 'Canceled';
  return status;
}

String _statusLabel(PaymentRecord order) {
  if (_isCanceled(order)) return 'Canceled';
  if (order.status == 'demo_paid' || order.status == 'paid') return 'Confirmed';
  if (order.status == 'processing') return 'Preparing';
  if (order.status == 'on_the_way') return 'On the way';
  if (order.status == 'completed') return 'Delivered';
  if (order.status == 'pending') return 'Pending';
  return order.status;
}

Color _statusBackground(PaymentRecord order) {
  if (_isCanceled(order)) return const Color(0xFFFBE9E7);
  if (order.status == 'demo_paid' || order.status == 'paid') {
    return const Color(0xFFE8F7EE);
  }
  if (order.status == 'processing') return const Color(0xFFEAF2FF);
  if (order.status == 'on_the_way') return const Color(0xFFEAF7F6);
  if (order.status == 'completed') return const Color(0xFFE8F7EE);
  if (order.status == 'pending') return const Color(0xFFFFF1D6);
  return const Color(0xFF171717);
}

Color _statusForeground(PaymentRecord order) {
  if (_isCanceled(order)) return const Color(0xFFB24134);
  if (order.status == 'demo_paid' || order.status == 'paid') {
    return const Color(0xFF1F7A45);
  }
  if (order.status == 'processing') return const Color(0xFF2957A4);
  if (order.status == 'on_the_way') return const Color(0xFF16706B);
  if (order.status == 'completed') return const Color(0xFF1F7A45);
  if (order.status == 'pending') return const Color(0xFF9A6700);
  return Colors.white;
}

Color _statusAccent(PaymentRecord order) {
  if (_isCanceled(order)) return const Color(0xFFB24134);
  if (order.status == 'pending') return const Color(0xFFE49A36);
  if (order.status == 'processing') return const Color(0xFF4E7DD8);
  if (order.status == 'on_the_way') return const Color(0xFF1C8C84);
  return const Color(0xFF2D9B5F);
}

double _statusProgress(PaymentRecord order) {
  if (_isCanceled(order)) return 1;
  if (order.status == 'pending') return 0.2;
  if (order.status == 'processing') return 0.5;
  if (order.status == 'on_the_way') return 0.8;
  if (order.status == 'completed') return 1;
  if (order.status == 'demo_paid' || order.status == 'paid') return 0.2;
  return 0.2;
}

String _statusProgressLabel(PaymentRecord order) {
  if (_isCanceled(order)) return 'Order canceled successfully';
  if (order.status == 'pending') return 'Order placed, waiting for kitchen confirmation';
  if (order.status == 'processing') return 'Your order is being prepared now';
  if (order.status == 'on_the_way') return 'Courier is on the way to your address';
  if (order.status == 'completed') return 'Order delivered successfully';
  if (order.status == 'demo_paid' || order.status == 'paid') {
    return 'Payment confirmed, kitchen will start shortly';
  }
  return 'Order status is being updated';
}

int _statusStageIndex(PaymentRecord order) {
  if (_isCanceled(order)) return 3;
  if (order.status == 'pending') return 0;
  if (order.status == 'processing') return 1;
  if (order.status == 'on_the_way') return 2;
  if (order.status == 'completed') return 3;
  if (order.status == 'demo_paid' || order.status == 'paid') return 0;
  return 0;
}

List<String> _statusStages(PaymentRecord order) {
  if (_isCanceled(order)) {
    return const ['Confirmed', 'Preparing', 'Stopped', 'Canceled'];
  }
  return const ['Confirmed', 'Preparing', 'On the way', 'Delivered'];
}

List<_TrackingStep> _trackingSteps(PaymentRecord order) {
  if (_isCanceled(order)) {
    return const [
      _TrackingStep(
        icon: Icons.receipt_long_outlined,
        label: 'Order request accepted',
        isActive: true,
      ),
      _TrackingStep(
        icon: Icons.pause_circle_outline,
        label: 'Preparation was stopped',
        isActive: true,
      ),
      _TrackingStep(
        icon: Icons.cancel_outlined,
        label: 'Order canceled',
        isActive: true,
      ),
    ];
  }
  final isPending = order.status == 'pending';
  final isOnTheWay = order.status == 'on_the_way';

  return [
    _TrackingStep(
      icon: Icons.receipt_long_outlined,
      label: 'Order request accepted',
      isActive: true,
    ),
    _TrackingStep(
      icon: Icons.restaurant_outlined,
      label: 'Kitchen is preparing your order',
      isActive: !isPending,
    ),
    _TrackingStep(
      icon: Icons.delivery_dining,
      label: 'Courier is heading to your address',
      isActive: isOnTheWay || order.status == 'completed',
    ),
    _TrackingStep(
      icon: Icons.check_circle_outline,
      label: 'Delivered to your location',
      isActive: order.status == 'completed',
    ),
  ];
}

_CourierProfile _courierProfile(PaymentRecord order) {
  if (_isCanceled(order)) {
    return const _CourierProfile(
      name: 'Order support',
      phone: 'Cancellation completed',
      initials: 'CS',
    );
  }
  if (order.status == 'on_the_way') {
    return const _CourierProfile(
      name: 'Nihat S.',
      phone: '+994 70 *** ** 14',
      initials: 'NS',
    );
  }
  if (order.status == 'completed') {
    return const _CourierProfile(
      name: 'Murad A.',
      phone: '+994 50 *** ** 21',
      initials: 'MA',
    );
  }
  if (order.status == 'processing') {
    return const _CourierProfile(
      name: 'Elvin R.',
      phone: '+994 55 *** ** 84',
      initials: 'ER',
    );
  }
  return const _CourierProfile(
    name: 'Courier will be assigned',
    phone: 'Updated after preparation',
    initials: '--',
  );
}
List<_ChatMessage> _demoCourierMessages(
  PaymentRecord order,
  _CourierProfile courier,
) {
  if (order.status == 'completed') {
    return const [
      _ChatMessage(
        text: 'Salam, sifarisi qapiya catdirdim.',
        time: '19:18',
        isCourier: true,
        reaction: 'OK',
      ),
      _ChatMessage(
        text: 'Tesekkurler, qebul etdim.',
        time: '19:19',
        isCourier: false,
        deliveryState: 'seen',
        reaction: 'Ela',
      ),
    ];
  }
  if (order.status == 'processing') {
    return [
      _ChatMessage(
        text: 'Salam, men kuryerem. Trafike gore gecikme var.',
        time: '18:42',
        isCourier: true,
        reaction: 'Yoldayam',
      ),
      const _ChatMessage(
        text: 'Problem deyil, gozleyirem.',
        time: '18:43',
        isCourier: false,
        deliveryState: 'seen',
        reaction: 'Oldu',
      ),
      const _ChatMessage(
        text: 'Tesekkurler, texmini catdirilma vaxti 10-15 deqiqe erzinde olacaq.',
        time: '18:44',
        isCourier: true,
      ),
    ];
  }
  return const [
    _ChatMessage(
      text: 'Kuryer hele teyin olunmayib. Hazirlanandan sonra burada mesajlar gorunecek.',
      time: 'Now',
      isCourier: true,
    ),
  ];
}

IconData _deliveryStateIcon(String state) {
  switch (state) {
    case 'sent':
      return Icons.check;
    case 'delivered':
      return Icons.done_all;
    case 'seen':
      return Icons.done_all;
    default:
      return Icons.check;
  }
}

String _deliveryStateLabel(String state) {
  switch (state) {
    case 'sent':
      return 'Sent';
    case 'delivered':
      return 'Delivered';
    case 'seen':
      return 'Seen';
    default:
      return 'Sent';
  }
}

String _chatTimestamp() {
  final now = DateTime.now();
  final hour = now.hour.toString().padLeft(2, '0');
  final minute = now.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _autoReplyForMessage(PaymentRecord order, String message) {
  final text = message.toLowerCase();
  if (text.contains('harada') || text.contains('where')) {
    return 'Hazirda marsrut uzre hereket edirem, texmini catma vaxti ${_estimatedDeliveryTime(order)} erzindedir.';
  }
  if (text.contains('delay') || text.contains('gec') || text.contains('late')) {
    return 'Musterini gecikme barede melumatlandiracam.';
  }
  if (text.contains('zeng') || text.contains('call')) {
    return 'Mesajinizi gonderdim, sifarisle bagli butun yenilikleri paylasacam.';
  }
  return 'Mesajinizi gonderdim, sifarisle bagli butun yenilikleri paylasacam.';
}

String _estimatedDeliveryTime(PaymentRecord order) {
  if (_isCanceled(order)) return 'Canceled';
  if (order.status == 'completed') return 'Delivered';
  if (order.status == 'on_the_way') return '6-12 min';
  if (order.status == 'processing') return '10-18 min';
  if (order.status == 'pending') return '25-35 min';
  if (order.status == 'demo_paid' || order.status == 'paid') {
    return '15-25 min';
  }
  return 'Updating...';
}
