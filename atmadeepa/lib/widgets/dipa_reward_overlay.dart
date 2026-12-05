import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/dipti_credit_service.dart';
import '../services/splash_sound.dart';
import '../ui_components.dart';
import 'dipa_widgets.dart';

/// Above the root Navigator, including pushed pages and dialogs.
class DipaRewardHost extends StatefulWidget {
  const DipaRewardHost({
    super.key,
    required this.wallet,
    required this.owner,
    required this.enabled,
    required this.child,
  });
  final DiptiCreditService? wallet;
  final String owner;
  final bool enabled;
  final Widget child;
  @override
  State<DipaRewardHost> createState() => _DipaRewardHostState();
}

class _DipaRewardHostState extends State<DipaRewardHost>
    with WidgetsBindingObserver {
  final _pending = <int>[];
  final _bonusSound = SplashSoundPlayer(
    asset: 'audio/dipa_bonus.mp3',
    volume: 0.90,
  );
  int? _amount;
  int _sequence = 0;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) {
      unawaited(_bonusSound.preload());
    }
    widget.wallet?.addListener(_walletChanged);
    _walletChanged();
  }

  @override
  void didUpdateWidget(covariant DipaRewardHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wallet != widget.wallet) {
      oldWidget.wallet?.removeListener(_walletChanged);
      widget.wallet?.addListener(_walletChanged);
    }
    if (oldWidget.wallet != widget.wallet || oldWidget.owner != widget.owner) {
      _pending.clear();
      _amount = null;
    }
    if (widget.enabled && !oldWidget.enabled) {
      unawaited(_bonusSound.preload());
    }
    _walletChanged();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _walletChanged();
  }

  void _walletChanged() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || !widget.enabled) return;
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
      final amount = widget.wallet?.takeEarnedReward() ?? 0;
      if (amount <= 0) return;
      _pending.add(amount);
      if (_amount == null) _next();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _next() {
    if (!mounted) return;
    setState(() {
      _amount = _pending.isEmpty ? null : _pending.removeAt(0);
      _sequence++;
    });
    if (_amount != null) {
      HapticFeedback.mediumImpact();
      unawaited(_bonusSound.replay());
    }
  }

  @override
  void dispose() {
    _bonusSound.disposeNow();
    WidgetsBinding.instance.removeObserver(this);
    widget.wallet?.removeListener(_walletChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (widget.enabled && _amount != null)
        Positioned.fill(
          child: DipaRewardOverlay(
            key: ValueKey('dipa-reward-$_sequence'),
            rewardAmount: _amount!,
            onDismiss: _next,
          ),
        ),
    ],
  );
}

/// The existing check-in celebration, reused for every earned reward.
class DipaRewardOverlay extends StatefulWidget {
  const DipaRewardOverlay({
    super.key,
    required this.rewardAmount,
    required this.onDismiss,
  });

  final int rewardAmount;
  final VoidCallback onDismiss;

  @override
  State<DipaRewardOverlay> createState() => DipaRewardOverlayState();
}

class DipaRewardOverlayState extends State<DipaRewardOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.25,
        ).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.25,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 40,
      ),
    ]).animate(_controller);

    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.linear));

    _fadeAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 15,
      ),
      TweenSequenceItem(tween: ConstantTween<double>(1.0), weight: 65),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
    ]).animate(_controller);

    _controller.forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onDismiss();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final label =
        '${context.localizeNumbers('+${widget.rewardAmount}')} ${context.tr('Dipas')}';
    return BlockSemantics(
      child: Material(
        color: Colors.transparent,
        child: Semantics(
          liveRegion: true,
          label: label,
          excludeSemantics: true,
          onTap: widget.onDismiss,
          child: GestureDetector(
            onTap: widget.onDismiss,
            behavior: HitTestBehavior.opaque,
            child: FadeTransition(
              opacity: reducedMotion
                  ? const AlwaysStoppedAnimation<double>(1.0)
                  : _fadeAnimation,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: .78),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final scale = reducedMotion
                            ? 1.0
                            : _scaleAnimation.value;
                        final haloSize = math.min(
                          170.0,
                          MediaQuery.sizeOf(context).height * .45,
                        );
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.rotate(
                                  angle: reducedMotion
                                      ? 0
                                      : _rotationAnimation.value,
                                  child: Container(
                                    width: haloSize,
                                    height: haloSize,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          const Color(0xFFFFB300)
                                              .withValues(alpha: .45),
                                          AtmaColors.accent(context)
                                              .withValues(alpha: .20),
                                          Colors.transparent,
                                        ],
                                        stops: const [0, .55, 1],
                                      ),
                                    ),
                                  ),
                                ),
                                Transform.scale(
                                  scale: scale,
                                  child: Container(
                                    width: haloSize * 104 / 170,
                                    height: haloSize * 104 / 170,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFF2B160C),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFFFA726)
                                              .withValues(alpha: .7),
                                          blurRadius: 36,
                                          spreadRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: DipaIcon(
                                        size: haloSize * 64 / 170,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Transform.scale(
                              scale: scale.clamp(0, 1.1),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: AtmaText(
                                  label,
                                  translate: false,
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFFFCC80),
                                    letterSpacing: .5,
                                    shadows: [
                                      Shadow(
                                        color: Color(0xFFE65100),
                                        blurRadius: 18,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
