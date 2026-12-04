import 'dart:async';

import '../widgets/access_notice.dart';
import '../widgets/account_required.dart';
import '../widgets/atma_skeletons.dart';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/dipa_payment_service.dart';
import '../services/dipti_credit_service.dart';
import '../services/practice_milestone.dart';
import '../ui_components.dart';
import '../widgets/dipa_gpay_checkout_sheet.dart';
import '../widgets/dipa_widgets.dart';
import '../widgets/daily_check_in_card.dart';
import '../widgets/daily_quiz_card.dart';
import '../widgets/reward_entry.dart';
import '../services/rewarded_ad_service.dart';
import 'sankalpa_screen.dart';
import 'streak_screen.dart';
import 'login_screen.dart';

/// Dipa Offerings Hub
///
/// Minimal, borderless, single-language UI with clean iconography and badges.
/// Streak options are kept separate on the Home top bar (`StreakBalancePill`).
class DipaHubScreen extends StatefulWidget {
  const DipaHubScreen({
    super.key,
    required this.app,
    this.initialTab,
    this.paymentService,
  });
  final AppController app;
  final int? initialTab;
  final DipaPaymentService? paymentService;

  @override
  State<DipaHubScreen> createState() => _DipaHubScreenState();
}

class _DipaHubScreenState extends State<DipaHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late int _selectedTab;
  DipaPaymentService? _paymentServiceInstance;
  DipaPaymentService get _paymentService =>
      _paymentServiceInstance ??= widget.paymentService ?? DipaPaymentService();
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

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    if (_selectedTab != _tabController.index && mounted) {
      setState(() => _selectedTab = _tabController.index);
    }
  }

  void _onAppChanged() {
    if (app.route.destination == Destination.dipaHub &&
        app.dipaHubInitialTab != 0) {
      final target = app.consumeDipaHubInitialTab().clamp(0, 1);
      if (_selectedTab != target && mounted) {
        _tabController.animateTo(target);
        setState(() => _selectedTab = target);
      }
    }
  }

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _paymentServiceInstance = widget.paymentService ?? DipaPaymentService();
    _owner = app.auth.currentUser?.id;
    app.auth.addListener(_identityChanged);
    app.addListener(_onAppChanged);
    _ads.privacyOptionsRequired().then((required) {
      if (mounted) setState(() => _showAdPrivacy = required);
    });
    final initial = widget.initialTab ?? app.consumeDipaHubInitialTab();
    _selectedTab = initial.clamp(0, 1);
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: _selectedTab,
    )..addListener(_onTabChanged);
  }

  @override
  void dispose() {
    app.auth.removeListener(_identityChanged);
    app.removeListener(_onAppChanged);
    _tabController
      ..removeListener(_onTabChanged)
      ..dispose();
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
          content: const AtmaText('Please sign in to offer or receive Dipas.'),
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
      AtmaPageRoute<void>(
        builder: (ctx) => LoginScreen(app: app, isPushed: true),
      ),
    );
  }

  void _openSankalpa() => Navigator.of(context)
      .push(AtmaPageRoute<void>(builder: (_) => SankalpaScreen(app: app)));

  void _openStreaksAndMilestones() => Navigator.of(context)
      .push(AtmaPageRoute<void>(builder: (_) => StreakScreen(app: app)));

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
        showMessage(
          context,
          'Finish the ad to receive ${DiptiCreditService.rewardedAdAmount} Dipas.',
        );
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
            'Join me on AtmaDeepa for Vedanta study and AI Acharya contemplation. Use my invite code: $code to receive ${DiptiCreditService.referralRewardAmount} Dipas!',
        subject: 'AtmaDeepa',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  void _purchasePack(DipaPack pack) {
    _requireAuthThen(() async {
      final owner = app.auth.currentUser?.id;
      if (owner == null || owner.isEmpty) return;

      final result = await showDipaGpayCheckoutSheet(
        context: context,
        pack: pack,
        userId: owner,
        paymentService: _paymentService,
      );
      if (!mounted || result == null) return;

      if (result.status == DipaPaymentStatus.succeeded &&
          result.receipt != null) {
        if (!app.auth.isAuthenticated || app.auth.currentUser?.id != owner) {
          return;
        }
        final receipt = result.receipt!;
        final credited = app.dipti.purchasePackWithReceipt(
          pack: pack,
          transactionId: receipt.transactionId,
          paymentSummary: receipt.paymentMethodLabel,
          isTestMode: receipt.isTestMode,
        );
        if (credited) {
          setState(() {});
          unawaited(app.triggerCloudSync());
          showMessage(
            context,
            'Added ${receipt.dipasCredited} Dipas via ${receipt.paymentMethodLabel}.',
          );
        }
      } else if (result.status == DipaPaymentStatus.canceled) {
        showMessage(
          context,
          result.errorMessage ?? 'Payment canceled. No Dipas were charged.',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, app.auth, app.connectivity]),
    builder: (context, _) => _buildHub(context),
  );

  Widget _buildHub(BuildContext context) {
    if (app.isLimitedAccessMode) {
      return FeatureUnavailableScaffold(
        app: app,
        feature: RestrictedFeature.dipa,
        onBack: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            app.back();
          }
        },
      );
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAuthenticated = app.auth.isAuthenticated;

    final titleColor = isDark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;
    final subtitleColor = AtmaColors.muted(context);
    final cardBg = isDark ? AtmaColors.surfaceDark : AtmaColors.surfaceLight;

    return ListenableBuilder(
      listenable: Listenable.merge([app, app.dipti]),
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.chevron_left_rounded, size: 28, color: titleColor),
            tooltip: context.tr('Back'),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                app.back();
              }
            },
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
                      margin: const EdgeInsets.only(top: 6, bottom: 6),
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? const [
                                  AtmaColors.elevatedDark,
                                  AtmaColors.surfaceDark,
                                ]
                              : [
                                  AtmaColors.accentTintLight.withValues(
                                    alpha: 0.90,
                                  ),
                                  const Color(0xFFF3DFD2),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        onTap: (index) {
                          if (_selectedTab != index) {
                            setState(() => _selectedTab = index);
                          }
                        },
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
                child: _selectedTab == 0
                    ? _buildRewardsTab(
                        context,
                        isDark,
                        isAuthenticated,
                        titleColor,
                        subtitleColor,
                        cardBg,
                      )
                    : _buildShopTab(
                        context,
                        isDark,
                        isAuthenticated,
                        titleColor,
                        subtitleColor,
                        cardBg,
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

        // 3. Today's Sankalpa (Clean preview card opening Today's Sankalpa)
        _SankalpaHubSectionCard(
          app: app,
          isDark: isDark,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          onOpenDedicatedPage: _openSankalpa,
        ),
        const SizedBox(height: 12),

        // 4. Streaks & Milestones (Opens Streaks/Milestones page to claim Dipas)
        _StreaksMilestonesHubCard(
          app: app,
          isDark: isDark,
          titleColor: titleColor,
          subtitleColor: subtitleColor,
          onTap: _openStreaksAndMilestones,
        ),
        const SizedBox(height: 16),

        // Bonus Activities Header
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
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: subtitleColor,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),

        // Bonus Entries (minimal: icon + heading + reward)
        RewardEntry(
          key: const ValueKey('watch-ad-entry'),
          title: 'Watch an ad',
          subtitle: '',
          icon: Icons.ondemand_video_rounded,
          reward: DiptiCreditService.rewardedAdAmount,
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
          subtitle: '',
          icon: Icons.group_add_rounded,
          reward: DiptiCreditService.referralRewardAmount,
          onTap: () => _requireAuthThen(_shareAppWithFriends),
        ),
        const SizedBox(height: 8),
        RewardEntry(
          title: 'Have an invite code?',
          subtitle: '',
          icon: Icons.redeem_rounded,
          reward: DiptiCreditService.referralRewardAmount,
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
    final packs = DipaPack.standardPacks;
    final rows = <List<DipaPack>>[];
    for (var i = 0; i < packs.length; i += 2) {
      rows.add(packs.sublist(i, (i + 2).clamp(0, packs.length)));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var c = 0; c < rows[r].length; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey('dipa_pack_${rows[r][c].id}'),
                      child: _DipaPriceTagCard(
                        pack: rows[r][c],
                        isDark: isDark,
                        titleColor: titleColor,
                        onBuy: () => _purchasePack(rows[r][c]),
                      ),
                    ),
                  ),
                ],
                if (rows[r].length == 1) ...[
                  const SizedBox(width: 12),
                  const Expanded(child: SizedBox.shrink()),
                ],
              ],
            ),
          ),
          if (r < rows.length - 1) const SizedBox(height: 12),
        ],
        const SizedBox(height: 16),
        _GoldMembershipCard(
          isDark: isDark,
          onTap: () {
            showMessage(context, 'AtmaDeepa Gold: Coming soon.');
          },
        ),
        if (_paymentService.isTestEnvironment) ...[
          const SizedBox(height: 12),
          Container(
            key: const ValueKey('dipa-shop-gpay-test-banner'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: isDark ? 0.14 : 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.32)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AtmaText(
                    'Google Pay TEST mode is active for Dipa purchases.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: subtitleColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PackStyle {
  const _PackStyle({
    required this.accent,
    required this.tagTextColor,
    required this.headingColor,
    required this.gradientColors,
    required this.emblemIcon,
  });

  final Color accent;
  final Color tagTextColor;
  final Color headingColor;
  final List<Color> gradientColors;
  final IconData emblemIcon;

  static _PackStyle of(BuildContext context, DipaPack pack, bool isDark) {
    switch (pack.id) {
      case 'pack_pradipa':
        final accent = isDark
            ? const Color(0xFFF2AA52)
            : const Color(0xFFB35414);
        return _PackStyle(
          accent: accent,
          tagTextColor: isDark ? const Color(0xFF1B1006) : Colors.white,
          headingColor: isDark
              ? const Color(0xFFFFF5E8)
              : const Color(0xFF211309),
          gradientColors: isDark
              ? const [Color(0xFF362416), Color(0xFF23170E)]
              : const [Color(0xFFFCEFD9), Color(0xFFF6DEB8)],
          emblemIcon: Icons.wb_twilight_rounded,
        );
      case 'pack_sadhana':
        final accent = AtmaColors.accent(context);
        return _PackStyle(
          accent: accent,
          tagTextColor: Colors.white,
          headingColor: isDark
              ? const Color(0xFFFFF2EC)
              : const Color(0xFF240F08),
          gradientColors: isDark
              ? const [Color(0xFF422116), Color(0xFF28130C)]
              : const [Color(0xFFFCE4D6), Color(0xFFF8CCB6)],
          emblemIcon: Icons.local_fire_department_rounded,
        );
      case 'pack_maha_jnana':
        final accent = isDark
            ? const Color(0xFFADC496)
            : const Color(0xFF3E5631);
        return _PackStyle(
          accent: accent,
          tagTextColor: isDark ? const Color(0xFF11180D) : Colors.white,
          headingColor: isDark
              ? const Color(0xFFF1F7EC)
              : const Color(0xFF121C0D),
          gradientColors: isDark
              ? const [Color(0xFF232F1E), Color(0xFF161E13)]
              : const [Color(0xFFE7EFE0), Color(0xFFD5E3CA)],
          emblemIcon: Icons.eco_outlined,
        );
      case 'pack_akhanda':
      default:
        final accent = isDark
            ? const Color(0xFFE7C26B)
            : const Color(0xFF8C5E10);
        return _PackStyle(
          accent: accent,
          tagTextColor: isDark ? const Color(0xFF1A1205) : Colors.white,
          headingColor: isDark
              ? const Color(0xFFFFF7E2)
              : const Color(0xFF1E1504),
          gradientColors: isDark
              ? const [Color(0xFF382A13), Color(0xFF22190B)]
              : const [Color(0xFFF7EACC), Color(0xFFEDD6A4)],
          emblemIcon: Icons.temple_hindu_rounded,
        );
    }
  }
}

/// Minimal, jewel-toned borderless price-tag card for Dipa packs.
class _DipaPriceTagCard extends StatelessWidget {
  const _DipaPriceTagCard({
    required this.pack,
    required this.isDark,
    required this.titleColor,
    required this.onBuy,
  });

  final DipaPack pack;
  final bool isDark;
  final Color titleColor;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final style = _PackStyle.of(context, pack, isDark);
    final isPopular = pack.isPopular;
    final bonusColor = isDark
        ? const Color(0xFF81C784)
        : const Color(0xFF246928);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: style.gradientColors,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: style.accent.withValues(alpha: isDark ? 0.16 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onBuy,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: Emblem + Bonus / Popular badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: style.accent.withValues(
                          alpha: isDark ? 0.22 : 0.16,
                        ),
                      ),
                      child: const Center(
                        child: DipaIcon(size: 21, glow: true),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (isPopular)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: AtmaColors.actionFill(context),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                style.emblemIcon,
                                color: Colors.white,
                                size: 11,
                              ),
                              const SizedBox(width: 3),
                              const Flexible(
                                child: AtmaText(
                                  'Popular',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (pack.bonusDipas > 0)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: bonusColor.withValues(
                              alpha: isDark ? 0.22 : 0.15,
                            ),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: AtmaText(
                            '+${context.localizeNumbers('${pack.bonusDipas}')}',
                            translate: false,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: bonusColor,
                            ),
                          ),
                        ),
                      )
                    else
                      Icon(
                        style.emblemIcon,
                        size: 17,
                        color: style.accent.withValues(alpha: 0.80),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Pack Heading
                AtmaText(
                  pack.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    color: style.headingColor,
                  ),
                ),
                const SizedBox(height: 6),

                // Hero Dipa Count + inline bonus for popular
                Wrap(
                  spacing: 5,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.localizeNumbers('${pack.dipaAmount}'),
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                        height: 1.0,
                        color: style.headingColor,
                      ),
                    ),
                    AtmaText(
                      'Dipas',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: style.accent,
                      ),
                    ),
                    if (isPopular && pack.bonusDipas > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: bonusColor.withValues(
                            alpha: isDark ? 0.22 : 0.16,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: AtmaText(
                          '+${context.localizeNumbers('${pack.bonusDipas}')}',
                          translate: false,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: bonusColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                const SizedBox(height: 14),

                // Bottom Price-Tag Pill
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: isPopular ? AtmaColors.actionFill(context) : null,
                    color: isPopular ? null : style.accent,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_offer_rounded,
                        size: 13,
                        color: style.tagTextColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: AtmaText(
                          pack.formattedPrice,
                          translate: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: style.tagTextColor,
                          ),
                        ),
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
          padding: const EdgeInsets.only(top: 2, bottom: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: isDark ? 0.30 : 0.20),
                      AtmaColors.gold.withValues(alpha: isDark ? 0.12 : 0.08),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.65, 1.0],
                  ),
                ),
                child: const Center(
                  child: DipaIcon(size: 76, glow: true, animate: true),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AtmaText(
                      context.localizeNumbers('$balance'),
                      translate: false,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: titleColor,
                        letterSpacing: -0.8,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AtmaText(
                      'Dipas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: subtitleColor,
                        letterSpacing: 0.3,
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

/// High-contrast AtmaDeepa Gold membership card with classical icons and Coming soon badge.
class _GoldMembershipCard extends StatelessWidget {
  const _GoldMembershipCard({required this.isDark, required this.onTap});

  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const goldBright = Color(0xFFF5CE6E);
    const goldDeep = Color(0xFFC48B28);
    const inkOnGold = Color(0xFF1F1507);

    return Container(
      key: const ValueKey('atmadeepa-gold-card'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF422E12), Color(0xFF241809)]
              : const [Color(0xFF2E200E), Color(0xFF1B1208)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: goldDeep.withValues(alpha: isDark ? 0.28 : 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [goldBright, goldDeep],
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      color: inkOnGold,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          const AtmaText(
                            'AtmaDeepa Gold',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFFFF7E2),
                              letterSpacing: 0.15,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [goldBright, Color(0xFFE5B34B)],
                              ),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 12,
                                  color: inkOnGold,
                                ),
                                SizedBox(width: 4),
                                AtmaText(
                                  'Coming soon',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: inkOnGold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.temple_hindu_rounded,
                            size: 14,
                            color: goldBright.withValues(alpha: 0.85),
                          ),
                          const SizedBox(width: 10),
                          Icon(
                            Icons.menu_book_rounded,
                            size: 14,
                            color: goldBright.withValues(alpha: 0.85),
                          ),
                          const SizedBox(width: 10),
                          Icon(
                            Icons.graphic_eq_rounded,
                            size: 14,
                            color: goldBright.withValues(alpha: 0.85),
                          ),
                        ],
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
                              return const AtmaListSkeleton(
                                itemCount: 3,
                                padding: EdgeInsets.symmetric(vertical: 8),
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
                            return ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight:
                                    MediaQuery.sizeOf(context).height * 0.55,
                              ),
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
          for (final item in history.take(5)) transactionRow(item),
        ],
      ),
    );
  }
}

/// Minimal Sankalpa card matching the Rewards visual language:
/// icon, heading, 3-step progress indicator, reward amount and chevron.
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

    final cardGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: onCooldown
          ? (isDark
                ? const [Color(0xFF182C1E), Color(0xFF111F15)]
                : const [Color(0xFFE8F5EC), Color(0xFFDDF0E3)])
          : (isDark
                ? const [AtmaColors.elevatedDark, AtmaColors.surfaceDark]
                : [
                    AtmaColors.surfaceLight,
                    AtmaColors.accentTintLight.withValues(alpha: 0.60),
                  ]),
    );

    return Container(
      key: const ValueKey('sankalpa-hub-entry'),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('open-sankalpa-screen'),
          borderRadius: BorderRadius.circular(18),
          onTap: onOpenDedicatedPage,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: stateColor.withValues(alpha: isDark ? 0.20 : 0.12),
                  ),
                  child: Icon(
                    onCooldown
                        ? Icons.verified_rounded
                        : Icons.self_improvement_rounded,
                    color: stateColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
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
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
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
                      const SizedBox(height: 8),
                      Row(
                        children: List.generate(3, (index) {
                          final isDone =
                              onCooldown ||
                              (index < progressList.length &&
                                  progressList[index].isCompleted);
                          final segColor = isDone
                              ? (onCooldown ? claimedGreen : accent)
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.black.withValues(alpha: 0.06));

                          return Expanded(
                            child: Container(
                              height: 4.5,
                              margin: EdgeInsets.only(right: index < 2 ? 5 : 0),
                              decoration: BoxDecoration(
                                color: segColor,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (onCooldown)
                  Icon(Icons.check_rounded, color: claimedGreen, size: 18)
                else
                  DipaRewardAmount(amount: triadReward),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded, color: stateColor, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Minimal Streaks & Milestones entry card on Dipa Hub Rewards tab.
/// Tapping opens [StreakScreen] to view streaks and claim milestone Dipas.
class _StreaksMilestonesHubCard extends StatelessWidget {
  const _StreaksMilestonesHubCard({
    required this.app,
    required this.isDark,
    required this.titleColor,
    required this.subtitleColor,
    required this.onTap,
  });

  final AppController app;
  final bool isDark;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dipti = app.dipti;
    final unclaimedCount = dipti.unclaimedMilestoneCount;
    final unclaimedDipas = dipti.unclaimedMilestoneDipas;
    final earnedCount = dipti.badgeDates.length;
    final totalCount = PracticeMilestone.all.length;
    final streakCount = dipti.streak.count;
    final accent = AtmaColors.accent(context);
    final readyAmber = isDark
        ? const Color(0xFFFFB74D)
        : const Color(0xFFD97706);
    final hasClaimable = unclaimedCount > 0;
    final stateColor = hasClaimable ? readyAmber : accent;

    final cardGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: hasClaimable
          ? (isDark
                ? const [Color(0xFF362113), Color(0xFF24160D)]
                : const [Color(0xFFFFF3E4), Color(0xFFFDE6CB)])
          : (isDark
                ? const [AtmaColors.elevatedDark, AtmaColors.surfaceDark]
                : [
                    AtmaColors.surfaceLight,
                    AtmaColors.accentTintLight.withValues(alpha: 0.60),
                  ]),
    );

    return Container(
      key: const ValueKey('streaks-milestones-entry'),
      decoration: BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('open-streaks-milestones'),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: stateColor.withValues(alpha: isDark ? 0.22 : 0.13),
                  ),
                  child: Icon(
                    hasClaimable
                        ? Icons.redeem_rounded
                        : Icons.local_fire_department_rounded,
                    color: stateColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AtmaText(
                        'Streaks & milestones',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: stateColor.withValues(
                                alpha: isDark ? 0.20 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: AtmaText(
                              hasClaimable
                                  ? '${context.localizeNumbers('$unclaimedCount')} ${context.tr('Ready to claim')}'
                                  : '${context.localizeNumbers('$streakCount')} ${context.tr('day streak')}',
                              translate: false,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: stateColor,
                              ),
                            ),
                          ),
                          AtmaText(
                            context.localizeNumbers('$earnedCount/$totalCount'),
                            translate: false,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (hasClaimable && unclaimedDipas > 0)
                  DipaRewardAmount(amount: unclaimedDipas, color: stateColor),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded, color: stateColor, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
