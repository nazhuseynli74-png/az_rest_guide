import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/growth_store.dart';
import '../../../data/loyalty_store.dart';
import '../../../theme/app_design_system.dart';

class LoyaltyPage extends ConsumerStatefulWidget {
  const LoyaltyPage({super.key});

  @override
  ConsumerState<LoyaltyPage> createState() => _LoyaltyPageState();
}

class _LoyaltyPageState extends ConsumerState<LoyaltyPage> {
  final TextEditingController _promoController = TextEditingController();
  final TextEditingController _referralController = TextEditingController();

  bool _isLoading = true;
  bool _isPromoBusy = false;
  bool _isReferralBusy = false;
  LoyaltyState _state = const LoyaltyState(
    points: 0,
    entries: [],
    coupons: [],
    redemptions: [],
  );
  GrowthProfile _growth = GrowthProfile.empty();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _reload();
    });
  }

  @override
  void dispose() {
    _promoController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() => _isLoading = true);
    final loyalty = await ref.read(loyaltyStoreProvider).load();
    final growth = await ref.read(growthStoreProvider).load();
    if (!mounted) return;
    setState(() {
      _state = loyalty;
      _growth = growth;
      _isLoading = false;
    });
  }

  Future<void> _claimCoupon(LoyaltyCoupon coupon) async {
    await ref.read(loyaltyStoreProvider).claimCoupon(coupon.code);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${coupon.title}: ${coupon.code}')),
    );
    await _reload();
  }

  Future<void> _applyPromoCode() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isPromoBusy = true);
    try {
      final message = await ref
          .read(growthStoreProvider)
          .applyPromoCode(_promoController.text);
      _promoController.clear();
      messenger.showSnackBar(SnackBar(content: Text(message)));
      await _reload();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _isPromoBusy = false);
      }
    }
  }

  Future<void> _redeemReferralCode() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isReferralBusy = true);
    try {
      final message = await ref
          .read(growthStoreProvider)
          .redeemReferralCode(_referralController.text);
      _referralController.clear();
      messenger.showSnackBar(SnackBar(content: Text(message)));
      await _reload();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) {
        setState(() => _isReferralBusy = false);
      }
    }
  }

  Future<void> _copyReferralCode() async {
    await Clipboard.setData(ClipboardData(text: _growth.referralCode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Davet kodu kopyalandi.')),
    );
  }

  String _tierFor(int points) {
    if (points >= 150) return 'VIP';
    if (points >= 80) return 'Gold';
    if (points >= 40) return 'Silver';
    return 'Bronze';
  }

  String _tierBenefit(String tier) {
    switch (tier) {
      case 'VIP':
        return 'Premium kuponlar, daha guclu bonuslar ve prioritet kampaniyalar.';
      case 'Gold':
        return 'Daha yuksek endirimler ve daha suretli xal toplama.';
      case 'Silver':
        return 'Ilk endirim kuponlari ve bonus sistemi acilir.';
      default:
        return 'Ilk kuponlara dogru xal topla ve loyalliq statusunu yukselt.';
    }
  }

  int _nextMilestone(int points) {
    if (points < 40) return 40;
    if (points < 80) return 80;
    if (points < 150) return 150;
    return points;
  }

  int _pointsToCoupon(LoyaltyCoupon coupon) {
    final remaining = coupon.requiredPoints - _state.points;
    return remaining < 0 ? 0 : remaining;
  }

  @override
  Widget build(BuildContext context) {
    final tier = _tierFor(_state.points);
    final nextMilestone = _nextMilestone(_state.points);
    final progress = nextMilestone == _state.points
        ? 1.0
        : (_state.points / nextMilestone).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppDesignSystem.background,
      appBar: AppBar(title: const Text('Bonuslar ve kuponlar')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _LoyaltyHeroCard(
                    tier: tier,
                    points: _state.points,
                    progress: progress,
                    subtitle: nextMilestone == _state.points
                        ? 'Maksimum seviyyedesen.'
                        : 'Novbeti seviye ucun ${nextMilestone - _state.points} xal qalib.',
                    benefit: _tierBenefit(tier),
                  ),
                  const SizedBox(height: 16),
                  _PromoCard(
                    controller: _promoController,
                    busy: _isPromoBusy,
                    onApply: _applyPromoCode,
                  ),
                  const SizedBox(height: 16),
                  _ReferralCard(
                    ownCode: _growth.referralCode,
                    shareCount: _growth.shareCount,
                    controller: _referralController,
                    busy: _isReferralBusy,
                    onCopy: _copyReferralCode,
                    onRedeem: _redeemReferralCode,
                  ),
                  const SizedBox(height: 24),
                  const _SectionTitle(title: 'Aktiv kuponlar'),
                  const SizedBox(height: 12),
                  ..._state.coupons.map((coupon) {
                    final unlocked = _state.points >= coupon.requiredPoints;
                    return _GlassTile(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          coupon.claimed
                              ? Icons.verified_rounded
                              : unlocked
                                  ? Icons.local_offer_outlined
                                  : Icons.lock_outline,
                          color: AppDesignSystem.primary,
                        ),
                        title: Text(
                          coupon.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          coupon.claimed
                              ? 'Kod: ${coupon.code}'
                              : unlocked
                                  ? 'Hazirdir, goture bilersen'
                                  : '${_pointsToCoupon(coupon)} xal qalib',
                          style: const TextStyle(color: AppDesignSystem.textMuted),
                        ),
                        trailing: unlocked && !coupon.claimed
                            ? FilledButton(
                                onPressed: () => _claimCoupon(coupon),
                                child: const Text('Gotur'),
                              )
                            : null,
                      ),
                    );
                  }),
                  const SizedBox(height: 24),
                  const _SectionTitle(title: 'Kupon detallari'),
                  const SizedBox(height: 12),
                  ..._state.coupons.map(
                    (coupon) => _GlassTile(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.workspace_premium_outlined,
                          color: AppDesignSystem.primary,
                        ),
                        title: Text(
                          '${coupon.code} - ${coupon.requiredPoints} xal',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          coupon.description,
                          style: const TextStyle(color: AppDesignSystem.textMuted),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _SectionTitle(title: 'Son bonus hereketleri'),
                  const SizedBox(height: 12),
                  if (_state.entries.isEmpty)
                    const _GlassTile(
                      child: Text(
                        'Hele bonus hereketi yoxdur.',
                        style: TextStyle(color: AppDesignSystem.textMuted),
                      ),
                    )
                  else
                    ..._state.entries.map(
                      (entry) => _GlassTile(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.bolt_outlined,
                            color: AppDesignSystem.primary,
                          ),
                          title: Text(
                            entry.action,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            entry.createdAt.toLocal().toString().split('.').first,
                            style: const TextStyle(color: AppDesignSystem.textMuted),
                          ),
                          trailing: Text(
                            '+${entry.points}',
                            style: const TextStyle(
                              color: AppDesignSystem.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _LoyaltyHeroCard extends StatelessWidget {
  const _LoyaltyHeroCard({
    required this.tier,
    required this.points,
    required this.progress,
    required this.subtitle,
    required this.benefit,
  });

  final String tier;
  final int points;
  final double progress;
  final String subtitle;
  final String benefit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppDesignSystem.surface, AppDesignSystem.secondary],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$tier status',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppDesignSystem.textMuted,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            '$points xal',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: AppDesignSystem.primary,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            borderRadius: BorderRadius.circular(999),
          ),
          const SizedBox(height: 10),
          Text(subtitle, style: const TextStyle(color: Colors.white)),
          const SizedBox(height: 10),
          Text(
            benefit,
            style: const TextStyle(color: AppDesignSystem.textMuted),
          ),
        ],
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.controller,
    required this.busy,
    required this.onApply,
  });

  final TextEditingController controller;
  final bool busy;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    return _GlassTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Promo kod'),
          const SizedBox(height: 8),
          const Text(
            'Promo kod daxil et ve bonus xal qazan.',
            style: TextStyle(color: AppDesignSystem.textMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Meselen: WELCOME10',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: busy ? null : onApply,
                child: Text(busy ? 'Yoxlanir...' : 'Tetbiq et'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReferralCard extends StatelessWidget {
  const _ReferralCard({
    required this.ownCode,
    required this.shareCount,
    required this.controller,
    required this.busy,
    required this.onCopy,
    required this.onRedeem,
  });

  final String ownCode;
  final int shareCount;
  final TextEditingController controller;
  final bool busy;
  final VoidCallback onCopy;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    return _GlassTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Davet sistemi'),
          const SizedBox(height: 8),
          Text(
            'Kodun: $ownCode',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Paylasim sayi: $shareCount',
            style: const TextStyle(color: AppDesignSystem.textMuted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.copy_all_outlined),
                label: const Text('Kodu kopyala'),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Dostunu davet et, o istifade etdikde sen de bonus qazan.',
                  style: TextStyle(color: AppDesignSystem.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Davet kodunu daxil et',
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: busy ? null : onRedeem,
              child: Text(busy ? 'Gonderilir...' : 'Istifade et'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _GlassTile extends StatelessWidget {
  const _GlassTile({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppDesignSystem.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppDesignSystem.borderSoft),
      ),
      child: child,
    );
  }
}
