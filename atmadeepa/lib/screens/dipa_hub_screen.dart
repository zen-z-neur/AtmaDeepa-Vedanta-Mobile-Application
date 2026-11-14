import '../widgets/account_required.dart';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/dipti_credit_service.dart';
import '../ui_components.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/daily_check_in_card.dart';
import '../widgets/daily_quiz_card.dart';
import '../widgets/reward_entry.dart';
import '../services/rewarded_ad_service.dart';
import 'sankalpa_screen.dart';
import 'login_screen.dart';

/// Dipa Offerings Hub
///
/// Minimal, borderless, single-language UI with clean iconography and badges.
/// Streak options are kept separate on the Home top bar (`StreakBalancePill`).
class DipaHubScreen extends StatefulWidget {
  const DipaHubScreen({super.key, required this.app, this.initialTab});
  final AppController app;
  final int? initialTab;

  @override
  State<DipaHubScreen> createState() => _DipaHubScreenState();
}

class _DipaHubScreenState extends State<DipaHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _referralController = TextEditingController();
  final _ads = RewardedAdService();
  bool _loadingAd = false;
  bool _showAdPrivacy = false;
  String? _owner;

  void _identityChanged() {
    final owner = app.auth.currentUser?.id;
    if (owner == _owner) return;
    _owner = owner;
    _referralController.clear();
    _loadingAd = false;
    if (mounted) setState(() {});
  }

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _owner = app.auth.currentUser?.id;
    app.auth.addListener(_identityChanged);
    _ads.privacyOptionsRequired().then((required) {
      if (mounted) setState(() => _showAdPrivacy = required);
    });
    final initial = widget.initialTab ?? app.consumeDipaHubInitialTab();
    final clamped = initial.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: clamped,
    );
  }

  @override
  void dispose() {
    app.auth.removeListener(_identityChanged);
    _tabController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  void _requireAuthThen(VoidCallback action) {
    if (!app.auth.isAuthenticated) {
      showGlassDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Row(
            children: const [
              DipaIcon(size: 22),
              SizedBox(width: 10),
              AtmaText('Sign In Required'),
            ],
          ),
          content: const AtmaText(
            'Please sign in to offer or receive Dipas.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const AtmaText('Cancel'),
            ),
            AtmaFilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _openLogin();
              },
              child: const AtmaText('Sign In'),
            ),
          ],
        ),
      );
      return;
    }
    action();
  }

  void _openLogin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => LoginScreen(app: app, isPushed: true),
      ),
    );
  }

  void _openSankalpa() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => SankalpaScreen(app: app)));

  Future<void> _watchAd() async {
    _requireAuthThen(() async {
      if (_loadingAd) return;
      if (!app.connectivity.isOnline) {
        showMessage(context, 'Connect to the internet to watch an ad.');
        return;
      }
      final owner = app.auth.currentUser!.id;
      setState(() => _loadingAd = true);
      final result = await _ads.show(
        userId: owner,
        onEarned: () {
          if (!app.auth.isAuthenticated || app.auth.currentUser?.id != owner) {
            return;
          }
          app.dipti.replenish(
            DiptiCreditService.rewardedAdAmount,
            reason: 'Rewarded ad',
          );
        },
      );
      final privacy = await _ads.privacyOptionsRequired();
      if (!mounted) return;
      setState(() {
        _loadingAd = false;
        _showAdPrivacy = privacy;
      });
      if (result == RewardedAdResult.unavailable) {
        showMessage(
          context,
          'No ad available right now. Please try again later.',
        );
      } else if (result == RewardedAdResult.dismissed) {
        showMessage(context, 'Finish the ad to receive 20 Dipas.');
      }
    });
  }

  void _showInviteCode() {
    _requireAuthThen(() {
      showGlassDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const AtmaText('Have an invite code?'),
          content: TextField(
            controller: _referralController,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: context.tr('Enter referral code…'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const AtmaText('Cancel'),
            ),
            AtmaFilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _redeemReferral();
              },
              child: const AtmaText('Apply'),
            ),
          ],
        ),
      );
    });
  }

  void _redeemReferral() {
    final code = _referralController.text.trim();
    if (code.isEmpty) return;

    _requireAuthThen(() {
      final success = app.dipti.redeemInviteCode(code);

      if (success) {
        _referralController.clear();
        setState(() {});
      } else {
        showMessage(
          context,
          'Invalid or already redeemed invite code. Please verify.',
        );
      }
    });
  }

  void _shareAppWithFriends() {
    final code =
        app.auth.currentUser?.id.substring(0, 6).toUpperCase() ?? 'VEDANTA';
    final box = context.findRenderObject() as RenderBox?;
    SharePlus.instance.share(
      ShareParams(
        text:
            'Join me on AtmaDeepa for Vedanta study and AI Acharya contemplation. Use my invite code: $code to receive 50 Dipas!',
        subject: 'AtmaDeepa',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  void _purchasePack(DipaPack pack) {
    _requireAuthThen(() {
      showGlassDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Row(
            children: [
              const DipaIcon(size: 24),
              const SizedBox(width: 10),
              Flexible(
                child: AtmaText(pack.name, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const AtmaText('Dipas'),
                  Row(
                    children: [
                      const DipaIcon(size: 16),
                      const SizedBox(width: 4),
                      AtmaText(
                        '${pack.totalDipas}',
                        translate: false,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const AtmaText('Price'),
                  AtmaText(
                    pack.formattedPrice,
                    translate: false,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const AtmaText('Cancel'),
            ),
            AtmaFilledButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                app.dipti.purchasePack(pack);
                setState(() {});
              },
              child: const AtmaText('Confirm Offering'),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => _buildHub(context),
  );

  Widget _buildHub(BuildContext context) {
    if (!app.auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const AtmaText('Dipa Offerings')),
        body: AccountRequired(app: app),
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAuthenticated = app.auth.isAuthenticated;

    final titleColor = isDark
        ? const Color(0xFFF3ECE6)
        : const Color(0xFF1A1A1A);
    final subtitleColor = isDark
        ? const Color(0xFFA5988E)
        : const Color(0xFF6B6560);
    final cardBg = isDark
        ? AtmaColors.surfaceDark.withValues(alpha: 0.78)
        : AtmaColors.surfaceLight.withValues(alpha: 0.88);

    return ListenableBuilder(
      listenable: Listenable.merge([app, app.dipti]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.chevron_left_rounded, size: 28, color: titleColor),
            tooltip: context.tr('Back'),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: AtmaText(
            'Dipa Offerings',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                child: Column(
                  children: [
                    _TopBalanceHeader(
                      key: const ValueKey('dipa-balance-pill'),
                      app: app,
                      isDark: isDark,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 2, bottom: 6),
                      height: 40,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF19120E)
                            : const Color(0xFFF2ECE5),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF64483A).withValues(alpha: 0.25)
                              : const Color(0xFFD9C6B8).withValues(alpha: 0.40),
                          width: 0.8,
                        ),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicator: BoxDecoration(
                          gradient: AtmaColors.actionFill(context),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        labelColor: Colors.white,
                        unselectedLabelColor: subtitleColor,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                        tabs: [
                          Tab(text: context.tr('Rewards')),
                          Tab(text: context.tr('Shop & Offer')),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildRewardsTab(
                      context,
                      isDark,
                      isAuthenticated,
                      titleColor,
                      subtitleColor,
                      cardBg,
                    ),
                    _buildShopTab(
                      context,
                      isDark,
                      isAuthenticated,
                      titleColor,
                      subtitleColor,
                      cardBg,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- REWARDS TAB ---
  Widget _buildRewardsTab(
    BuildContext context,
    bool isDark,
    bool isAuthenticated,
    Color titleColor,
    Color subtitleColor,
    Color cardBg,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // 1. Slidable Daily Check-in (-7 to +7 days, with Month Day on small card)
        DailyCheckInCard(app: app),
        const SizedBox(height: 12),

        // 2. Daily Quiz Card
        DailyQuizCard(app: app),
        const SizedBox(height: 12),

        // 3. Sankalpa Challenges (Clean preview card without raw child vows outside)
        _SankalpaHubSectionCard(
          app: app,
          isDark: isDark,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          onOpenDedicatedPage: _openSankalpa,
        ),
        const SizedBox(height: 16),

        // 4. Bonus Activities Header
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Icon(
                Icons.card_giftcard_rounded,
                size: 16,
                color: AtmaColors.accent(context),
              ),
              const SizedBox(width: 6),
              AtmaText(
                'Bonus Activities',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: subtitleColor,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),

        // Bonus Entries
        RewardEntry(
          key: const ValueKey('watch-ad-entry'),
          title: 'Watch an ad',
          subtitle: 'Receive 20 Dipas for watching a contemplative offering',
          icon: Icons.ondemand_video_rounded,
          reward: 20,
          busy: _loadingAd,
          onTap: _watchAd,
        ),
        if (_showAdPrivacy)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _ads.showPrivacyOptions,
              child: const AtmaText('Ad privacy choices'),
            ),
          ),
        const SizedBox(height: 8),
        RewardEntry(
          title: 'Invite Friends',
          subtitle: 'Share AtmaDeepa with fellow seekers for +50 Dipas',
          icon: Icons.group_add_rounded,
          reward: 50,
          onTap: () => _requireAuthThen(_shareAppWithFriends),
        ),
        const SizedBox(height: 8),
        RewardEntry(
          title: 'Have an invite code?',
          subtitle: 'Redeem a referral code for 50 welcome Dipas',
          icon: Icons.redeem_rounded,
          reward: 50,
          onTap: _showInviteCode,
        ),
        const SizedBox(height: 20),

        // 5. Recent Transactions
        _RecentHistorySection(
          app: app,
          isDark: isDark,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
        ),
      ],
    );
  }

  // --- SHOP TAB ---
  Widget _buildShopTab(
    BuildContext context,
    bool isDark,
    bool isAuthenticated,
    Color titleColor,
    Color subtitleColor,
    Color cardBg,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AtmaColors.primaryCta.withValues(alpha: isDark ? 0.20 : 0.12),
                  AtmaColors.gold.withValues(alpha: isDark ? 0.10 : 0.06),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AtmaColors.primaryCta.withValues(alpha: isDark ? 0.30 : 0.20),
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                const DipaIcon(size: 28, glow: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        'Illuminate Your Contemplation',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AtmaText(
                        'Offerings fuel spiritual compute for in-depth AI Acharya guidance & chant synthesis.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final pack in DipaPack.standardPacks) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: KeyedSubtree(
              key: ValueKey('dipa_pack_${pack.id}'),
              child: _DipaOfferingTile(
                pack: pack,
                isDark: isDark,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
                cardBg: cardBg,
                onBuy: () => _purchasePack(pack),
              ),
            ),
          ),
        ],
        const SizedBox(height: 4),
        _GoldMembershipCard(
          isDark: isDark,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          onTap: () {
            showMessage(
              context,
              'AtmaDeepa Gold: Coming soon.',
            );
          },
        ),
      ],
    );
  }
}

/// Minimal borderless tile for Dipa offerings
class _DipaOfferingTile extends StatelessWidget {
  const _DipaOfferingTile({
    required this.pack,
    required this.isDark,
    required this.titleColor,
    required this.subtitleColor,
    required this.cardBg,
    required this.onBuy,
  });

  final DipaPack pack;
  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;
  final Color cardBg;
  final VoidCallback onBuy;

  Color _accentColor(BuildContext context) {
    switch (pack.id) {
      case 'pack_pradipa':
        return const Color(0xFFE89838);
      case 'pack_sadhana':
        return AtmaColors.accent(context);
      case 'pack_maha_jnana':
        return const Color(0xFF8E63DE);
      case 'pack_akhanda':
      default:
        return const Color(0xFFD4AF37);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor(context);
    final isPopular = pack.isPopular;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isPopular
            ? (isDark ? const Color(0xFF281912) : const Color(0xFFFFF6EE))
            : (isDark ? const Color(0xFF1E1612) : const Color(0xFFFFFFFF)),
        border: isPopular
            ? Border.all(
                color: accent.withValues(alpha: isDark ? 0.45 : 0.35),
                width: 1.2,
              )
            : Border.all(
                color: isDark
                    ? const Color(0xFF64483A).withValues(alpha: 0.35)
                    : const Color(0xFFD9C6B8).withValues(alpha: 0.50),
                width: 1,
              ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: isDark ? 0.22 : 0.14),
            ),
            child: const Center(child: DipaIcon(size: 22, glow: true)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AtmaText(
                      pack.name,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                      ),
                    ),
                    if (pack.isPopular)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.local_fire_department_rounded,
                          color: Colors.white,
                          size: 11,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AtmaText(
                      '${pack.dipaAmount} Dipas',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                      ),
                    ),
                    if (pack.bonusDipas > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E7D32).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: AtmaText(
                          '+${pack.bonusDipas}',
                          translate: false,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AtmaFilledButton(
            onPressed: onBuy,
            style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: AtmaColors.primaryCta,
              foregroundColor: AtmaColors.onAction,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            child: AtmaText(
              pack.formattedPrice,
              translate: false,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prominent, elegant balance header at top of Dipa Hub with larger Dipa and balance below
class _TopBalanceHeader extends StatelessWidget {
  const _TopBalanceHeader({
    super.key,
    required this.app,
    required this.isDark,
    required this.titleColor,
    required this.subtitleColor,
  });

  final AppController app;
  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.dipti]),
      builder: (context, _) {
        final isAuthenticated = app.auth.isAuthenticated;
        final balance = isAuthenticated ? app.diptiBalance : 0;
        final accent = AtmaColors.accent(context);

        return Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Bigger Dipa at the top with radiant glow aura
              Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: isDark ? 0.32 : 0.22),
                      AtmaColors.gold.withValues(alpha: isDark ? 0.14 : 0.09),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.65, 1.0],
                  ),
                ),
                child: const Center(
                  child: DipaIcon(size: 136, glow: true, animate: true),
                ),
              ),
              // 2. Centered balance number placed close to the Dipa
              Transform.translate(
                offset: const Offset(0, -6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AtmaText(
                      context.localizeNumbers('$balance'),
                      translate: false,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: titleColor,
                        letterSpacing: -1.0,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    // 3. 'Dipas' text just below the balance
                    AtmaText(
                      'Dipas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),

              // 4. Sacred Dipti indicator pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.15 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: accent.withValues(alpha: isDark ? 0.28 : 0.18),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 11.5,
                      color: accent,
                    ),
                    const SizedBox(width: 4.5),
                    AtmaText(
                      'Sacred Dipti Offering Balance',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// AtmaDeepa Gold card (Borderless)
class _GoldMembershipCard extends StatelessWidget {
  const _GoldMembershipCard({
    required this.isDark,
    required this.titleColor,
    required this.subtitleColor,
    required this.onTap,
  });

  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1D1612) : const Color(0xFFF6F1EA),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFE59828).withValues(alpha: 0.16),
              ),
              child: const Center(
                child: Icon(
                  Icons.stars_rounded,
                  color: Color(0xFFE59828),
                  size: 19,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AtmaText(
                'AtmaDeepa Gold',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
              decoration: BoxDecoration(
                color: const Color(0xFFE59828).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const AtmaText(
                'Soon',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFE59828),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: subtitleColor, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Ultra-minimal, clean Recent Transactions section (unboxed rows)
class _RecentHistorySection extends StatelessWidget {
  const _RecentHistorySection({
    required this.app,
    required this.isDark,
    required this.titleColor,
    required this.subtitleColor,
  });

  final AppController app;
  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;

  @override
  Widget build(BuildContext context) {
    if (!app.auth.isAuthenticated) return const SizedBox.shrink();
    final history = app.dipti.history.where((item) => item.amount != 0).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final accent = AtmaColors.accent(context);
    final positiveColor = isDark
        ? const Color(0xFF66BB6A)
        : const Color(0xFF2E7D32);

    Widget transactionRow(DiptiTransaction item) {
      final local = item.timestamp.toLocal();
      final locale = MaterialLocalizations.of(context);
      final date = locale.formatShortMonthDay(local);
      final isCredit = item.amount > 0;
      final rowAccent = isCredit ? positiveColor : accent;

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: rowAccent.withValues(alpha: isDark ? 0.18 : 0.11),
              ),
              child: Icon(
                isCredit ? Icons.add_rounded : Icons.remove_rounded,
                size: 16,
                color: rowAccent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: AtmaText(
                item.actionName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            AtmaText(
              date,
              translate: false,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 10),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AtmaText(
                  context.localizeNumbers(
                    '${isCredit ? '+' : ''}${item.amount}',
                  ),
                  translate: false,
                  style: TextStyle(
                    color: isCredit ? positiveColor : titleColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(width: 3),
                const DipaIcon(size: 15, animate: false),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AtmaText(
                  'Recent Transactions',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: subtitleColor,
                  ),
                ),
              ),
              if (history.isNotEmpty)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => showGlassDialog<void>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const AtmaText('Recent Transactions'),
                      content: SizedBox(
                        width: double.maxFinite,
                        child: FutureBuilder<List<Map<String, dynamic>>>(
                          future: app.syncService.loadDipaTransactions(
                            app.auth.currentUser!.id,
                          ),
                          builder: (context, snapshot) {
                            if (!app.auth.isAuthenticated) {
                              return AccountRequired(app: app);
                            }
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const SizedBox(
                                height: 80,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            final items = <String, DiptiTransaction>{
                              for (final item in history) item.id: item,
                            };
                            for (final row
                                in snapshot.data ?? <Map<String, dynamic>>[]) {
                              final item = DiptiTransaction.fromJson(row);
                              items.putIfAbsent(item.id, () => item);
                            }
                            final rows = items.values.toList()
                              ..sort(
                                (a, b) => b.timestamp.compareTo(a.timestamp),
                              );
                            return Flexible(
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: rows.length,
                                itemBuilder: (_, index) =>
                                    transactionRow(rows[index]),
                              ),
                            );
                          },
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const AtmaText('Close'),
                        ),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: AtmaText(
                      'View all',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: AtmaText(
                'No transactions yet.',
                style: TextStyle(color: subtitleColor, fontSize: 12),
              ),
            ),
          for (final item in history.take(10)) transactionRow(item),
        ],
      ),
    );
  }
}

/// Magnetic, intuitive Sankalpa preview hero card that does NOT display
/// raw child sankalpas outside, but engages the seeker with a 3-tier dynamic
/// progress indicator, reward highlight, and direct CTA to take vows.
class _SankalpaHubSectionCard extends StatelessWidget {
  const _SankalpaHubSectionCard({
    required this.app,
    required this.isDark,
    required this.titleColor,
    required this.subtitleColor,
    required this.onOpenDedicatedPage,
  });

  final AppController app;
  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onOpenDedicatedPage;

  @override
  Widget build(BuildContext context) {
    final dipti = app.dipti;
    final sankalpa = dipti.sankalpa;
    final progressList = sankalpa.todayProgressList(dipti.completedChallenges);
    final completedCount = sankalpa.completedTodayCount(
      dipti.completedChallenges,
    );
    final onCooldown = sankalpa.isOnCooldownToday;
    final triadReward = sankalpa.todayTriadReward;
    final accent = AtmaColors.accent(context);
    final claimedGreen = isDark
        ? const Color(0xFF66BB6A)
        : const Color(0xFF2E7D32);
    final stateColor = onCooldown ? claimedGreen : accent;

    final cardBg = onCooldown
        ? (isDark ? const Color(0xFF14261B) : const Color(0xFFEAF7EE))
        : (isDark ? const Color(0xFF1E1612) : const Color(0xFFFFFFFF));
    final cardBorder = onCooldown
        ? Border.all(
            color: claimedGreen.withValues(alpha: isDark ? 0.35 : 0.25),
            width: 1,
          )
        : Border.all(
            color: isDark
                ? const Color(0xFF64483A).withValues(alpha: 0.35)
                : const Color(0xFFD9C6B8).withValues(alpha: 0.50),
            width: 1,
          );

    return Container(
      key: const ValueKey('sankalpa-hub-entry'),
      decoration: BoxDecoration(
        color: cardBg,
        border: cardBorder,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('open-sankalpa-screen'),
          borderRadius: BorderRadius.circular(20),
          onTap: onOpenDedicatedPage,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Row: Sacred Icon + Title + Progress Pill + Reward Badge
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: stateColor.withValues(
                          alpha: isDark ? 0.20 : 0.12,
                        ),
                      ),
                      child: Icon(
                        onCooldown
                            ? Icons.verified_rounded
                            : Icons.self_improvement_rounded,
                        color: stateColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: AtmaText(
                                  'Sankalpa',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: stateColor.withValues(
                                    alpha: isDark ? 0.20 : 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: AtmaText(
                                  context.localizeNumbers(
                                    '${onCooldown ? 3 : completedCount}/3',
                                  ),
                                  translate: false,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: stateColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          AtmaText(
                            onCooldown
                                ? 'All 3 daily vows accomplished today'
                                : '3 Sacred Daily Vows · Steady the Mind',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: stateColor.withValues(
                          alpha: isDark ? 0.18 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: stateColor.withValues(
                            alpha: isDark ? 0.35 : 0.25,
                          ),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const DipaIcon(size: 15),
                          const SizedBox(width: 4),
                          Text(
                            '+${context.localizeNumbers('$triadReward')}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: stateColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Dynamic 3-Step Vows Progress Segments
                Row(
                  children: List.generate(3, (index) {
                    final isDone = onCooldown ||
                        (index < progressList.length &&
                            progressList[index].isCompleted);
                    final segColor = isDone
                        ? (onCooldown ? claimedGreen : accent)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.06));

                    return Expanded(
                      child: Container(
                        height: 5.5,
                        margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
                        decoration: BoxDecoration(
                          color: segColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 6),

                // 3 Tier Markers (Easy · Medium · Hard)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _tierLabel(context, 'Easy', 0, progressList, onCooldown, isDark, claimedGreen, subtitleColor),
                    _tierLabel(context, 'Medium', 1, progressList, onCooldown, isDark, claimedGreen, subtitleColor),
                    _tierLabel(context, 'Hard', 2, progressList, onCooldown, isDark, claimedGreen, subtitleColor),
                  ],
                ),
                const SizedBox(height: 12),

                // Bottom Engaging CTA Banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8.5,
                  ),
                  decoration: BoxDecoration(
                    color: stateColor.withValues(alpha: isDark ? 0.12 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        onCooldown
                            ? Icons.check_circle_rounded
                            : Icons.bolt_rounded,
                        size: 16,
                        color: stateColor,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: AtmaText(
                          onCooldown
                              ? 'Vows Complete · Tap to review dedicated vows'
                              : 'Take Today\'s Vows · Earn +$triadReward Dipas',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: stateColor,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: stateColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tierLabel(
    BuildContext context,
    String label,
    int index,
    List<SankalpaProgress> progressList,
    bool onCooldown,
    bool isDark,
    Color claimedGreen,
    Color subtitleColor,
  ) {
    final isDone = onCooldown ||
        (index < progressList.length && progressList[index].isCompleted);
    final color = isDone ? claimedGreen : subtitleColor;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isDone
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          size: 11,
          color: color,
        ),
        const SizedBox(width: 3.5),
        AtmaText(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
