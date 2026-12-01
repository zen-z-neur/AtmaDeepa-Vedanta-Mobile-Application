import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../content_catalog.dart';
import '../ui_components.dart';

/// Animated equalizer / speaker bars echoing the `graphic_eq` silhouette.
///
/// Undulates smoothly when [isPlaying] is true and rests calmly when paused.
class AnimatedSpeakerBars extends StatefulWidget {
  const AnimatedSpeakerBars({
    super.key,
    required this.isPlaying,
    required this.color,
    this.size = 20,
    this.barCount = 5,
  });

  final bool isPlaying;
  final Color color;
  final double size;
  final int barCount;

  @override
  State<AnimatedSpeakerBars> createState() => _AnimatedSpeakerBarsState();
}

class _AnimatedSpeakerBarsState extends State<AnimatedSpeakerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Natural graphic_eq envelope: short, medium, tall, medium, short.
  static const List<double> _baseHeights = [0.34, 0.66, 0.96, 0.72, 0.40];
  static const List<double> _phaseOffsets = [0.0, 1.35, 2.6, 4.1, 5.2];
  static const List<double> _speedMultipliers = [1.0, 1.4, 1.15, 1.55, 1.25];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedSpeakerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final count = widget.barCount.clamp(3, 5);
    final barWidth = (widget.size / (count * 2.05)).clamp(2.0, 3.4);

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value * math.pi * 2;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(count, (i) {
              final base = _baseHeights[i % _baseHeights.length];
              final double factor;
              if (!widget.isPlaying) {
                // Calm resting bars when paused.
                factor = 0.24 + (base * 0.24);
              } else if (disableAnimations) {
                factor = base;
              } else {
                final phase = _phaseOffsets[i % _phaseOffsets.length];
                final speed = _speedMultipliers[i % _speedMultipliers.length];
                final wave = (math.sin(t * speed + phase) + 1.0) * 0.5;
                factor = (0.24 + (0.76 * base * (0.38 + 0.62 * wave))).clamp(
                  0.22,
                  1.0,
                );
              }
              return Container(
                width: barWidth,
                height: (widget.size * factor).clamp(3.0, widget.size),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(barWidth),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

/// Messenger-chat-head-style floating chanting controller that sticks to the
/// screen edge when chanting continues in the background, and smoothly opens
/// into a screen-width capsule with Play/Pause, Previous, Next, Go-to-Source,
/// and Stop controls.
class FloatingChantHead extends StatefulWidget {
  const FloatingChantHead({
    super.key,
    required this.app,
    this.forceShowTooltipForTest,
  });

  static const String tooltipSeenPrefKey =
      'atmadipa_chant_head_tooltip_seen_v1';

  final AppController app;

  /// Test hook to deterministically control the first-time tooltip without
  /// relying on async SharedPreferences I/O.
  final bool? forceShowTooltipForTest;

  @override
  State<FloatingChantHead> createState() => _FloatingChantHeadState();
}

class _FloatingChantHeadState extends State<FloatingChantHead>
    with TickerProviderStateMixin {
  static const double _headSize = 52.0;
  static const double _capsuleHeight = 54.0;
  static const double _edgeMargin = 10.0;
  static const double _capsuleHorizontalMargin = 12.0;
  static const double _closeTargetSize = 56.0;
  static const double _closeTargetBottomInset = 28.0;
  static const double _closeTargetHitRadius = 74.0;

  late final AnimationController _pulseController;
  late final AnimationController _visibilityController;

  bool _expanded = false;
  bool _wasExpandedBeforeDrag = false;
  bool _snappedRight = true;
  bool _isDragging = false;
  bool _overCloseTarget = false;
  bool _switchingTrack = false;
  double? _topY;
  double? _dragLeft;

  bool _tooltipChecked = false;
  bool _showTooltip = false;
  bool _wasVisible = false;
  Timer? _tooltipTimer;

  AppController get app => widget.app;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _visibilityController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 220),
    );
    app.speechService.addListener(_syncPulseAndState);
    app.granthaVaaniPlayer.addListener(_syncPulseAndState);
    app.addListener(_syncPulseAndState);
    _syncPulseAndState();
  }

  @override
  void didUpdateWidget(covariant FloatingChantHead oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.app, widget.app)) {
      oldWidget.app.speechService.removeListener(_syncPulseAndState);
      oldWidget.app.granthaVaaniPlayer.removeListener(_syncPulseAndState);
      oldWidget.app.removeListener(_syncPulseAndState);
      widget.app.speechService.addListener(_syncPulseAndState);
      widget.app.granthaVaaniPlayer.addListener(_syncPulseAndState);
      widget.app.addListener(_syncPulseAndState);
      _syncPulseAndState();
    }
  }

  @override
  void dispose() {
    _tooltipTimer?.cancel();
    app.speechService.removeListener(_syncPulseAndState);
    app.granthaVaaniPlayer.removeListener(_syncPulseAndState);
    app.removeListener(_syncPulseAndState);
    _pulseController.dispose();
    _visibilityController.dispose();
    super.dispose();
  }

  bool get _shouldShow {
    if (app.route.destination == Destination.sadhanaGuided) return false;
    return app.hasActiveChantSession;
  }

  void _syncPulseAndState() {
    if (!mounted) return;
    final visible = _shouldShow;
    final playing = app.isChanting;

    // When appearing after leaving a chanting page, always guarantee clean
    // edge-docked collapsed circular state (never mid-screen or stale drag).
    if (visible && !_wasVisible) {
      _isDragging = false;
      _overCloseTarget = false;
      _dragLeft = null;
      _wasExpandedBeforeDrag = false;
      _expanded = false;
      _visibilityController.forward();
      _maybeShowFirstTimeTooltip();
    } else if (!visible && _wasVisible) {
      if (!_switchingTrack) {
        _expanded = false;
        _isDragging = false;
        _overCloseTarget = false;
        _dragLeft = null;
        _wasExpandedBeforeDrag = false;
        _visibilityController.reverse();
      }
      if (_showTooltip) {
        _dismissTooltip(persist: false);
      }
    } else if (visible && _visibilityController.status == AnimationStatus.dismissed) {
      _visibilityController.forward();
    }
    _wasVisible = visible;

    if (visible && playing && !_expanded) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat();
      }
    } else {
      if (_pulseController.isAnimating) {
        _pulseController.stop();
      }
    }
  }

  void _maybeShowFirstTimeTooltip() {
    if (_tooltipChecked) return;
    _tooltipChecked = true;

    final override = widget.forceShowTooltipForTest;
    if (override != null) {
      if (override && mounted) {
        setState(() => _showTooltip = true);
        _scheduleTooltipAutoHide();
      }
      return;
    }

    unawaited(() async {
      try {
        final prefs = SharedPreferencesAsync();
        final seen =
            await prefs.getBool(FloatingChantHead.tooltipSeenPrefKey) ?? false;
        if (seen || !mounted || !_shouldShow || _expanded) return;
        setState(() => _showTooltip = true);
        _scheduleTooltipAutoHide();
      } catch (_) {
        // Ignore preference read issues; tooltip is optional guidance.
      }
    }());
  }

  void _scheduleTooltipAutoHide() {
    _tooltipTimer?.cancel();
    _tooltipTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _showTooltip) {
        _dismissTooltip(persist: true);
      }
    });
  }

  void _dismissTooltip({required bool persist}) {
    _tooltipTimer?.cancel();
    _tooltipTimer = null;
    if (_showTooltip && mounted) {
      setState(() => _showTooltip = false);
    } else {
      _showTooltip = false;
    }
    if (persist && widget.forceShowTooltipForTest == null) {
      unawaited(
        SharedPreferencesAsync()
            .setBool(FloatingChantHead.tooltipSeenPrefKey, true)
            .catchError((_) {}),
      );
    }
  }

  void _toggleExpanded() {
    HapticFeedback.selectionClick();
    if (_showTooltip) {
      _dismissTooltip(persist: true);
    }
    setState(() {
      _expanded = !_expanded;
    });
    _syncPulseAndState();
  }

  void _collapse() {
    if (!_expanded) return;
    setState(() => _expanded = false);
    _syncPulseAndState();
  }

  Offset _closeTargetCenter(Size screenSize, EdgeInsets padding) {
    return Offset(
      screenSize.width / 2,
      screenSize.height -
          padding.bottom -
          _closeTargetBottomInset -
          (_closeTargetSize / 2),
    );
  }

  bool _isNearCloseTarget(
    double left,
    double top,
    Size screenSize,
    EdgeInsets padding,
  ) {
    final headCenter = Offset(left + _headSize / 2, top + _headSize / 2);
    final targetCenter = _closeTargetCenter(screenSize, padding);
    return (headCenter - targetCenter).distance <= _closeTargetHitRadius;
  }

  double _clampTopForDrag(double y, Size screenSize, EdgeInsets padding) {
    final minTop = padding.top + 14.0;
    final maxTop = math.max(
      minTop,
      screenSize.height - padding.bottom - _headSize - 10.0,
    );
    return y.clamp(minTop, maxTop);
  }

  void _onDragStart(
    DragStartDetails details,
    Size screenSize,
    EdgeInsets padding,
  ) {
    if (_showTooltip) {
      _dismissTooltip(persist: true);
    }
    final wasExpanded = _expanded;
    setState(() {
      _wasExpandedBeforeDrag = wasExpanded;
      _isDragging = true;
      _overCloseTarget = false;
      _expanded = false;
      _topY ??= _defaultTop(screenSize, padding);
      if (wasExpanded) {
        _dragLeft = (details.globalPosition.dx - (_headSize / 2)).clamp(
          4.0,
          screenSize.width - _headSize - 4.0,
        );
        _topY = _clampTopForDrag(
          details.globalPosition.dy - (_headSize / 2),
          screenSize,
          padding,
        );
      } else {
        _dragLeft = _snappedRight
            ? screenSize.width - _headSize - _edgeMargin
            : _edgeMargin;
      }
    });
    _syncPulseAndState();
  }

  void _onDragUpdate(
    DragUpdateDetails details,
    Size screenSize,
    EdgeInsets padding,
  ) {
    if (!_isDragging) return;
    final nextLeft = ((_dragLeft ?? _edgeMargin) + details.delta.dx).clamp(
      4.0,
      screenSize.width - _headSize - 4.0,
    );
    final nextTop = _clampTopForDrag(
      (_topY ?? _defaultTop(screenSize, padding)) + details.delta.dy,
      screenSize,
      padding,
    );
    final nearClose = _isNearCloseTarget(nextLeft, nextTop, screenSize, padding);
    if (nearClose && !_overCloseTarget) {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _dragLeft = nextLeft;
      _topY = nextTop;
      _overCloseTarget = nearClose;
    });
  }

  void _onDragEnd(Size screenSize, EdgeInsets padding) {
    if (!_isDragging) return;
    if (_overCloseTarget) {
      HapticFeedback.heavyImpact();
      setState(() {
        _isDragging = false;
        _overCloseTarget = false;
        _dragLeft = null;
        _wasExpandedBeforeDrag = false;
        _expanded = false;
      });
      unawaited(app.stopActiveChantSession());
      _syncPulseAndState();
      return;
    }

    final centerX = (_dragLeft ?? _edgeMargin) + (_headSize / 2);
    final snapRight = centerX >= screenSize.width / 2;
    final restoreExpanded = _wasExpandedBeforeDrag;
    HapticFeedback.lightImpact();
    setState(() {
      _isDragging = false;
      _overCloseTarget = false;
      _snappedRight = snapRight;
      _dragLeft = null;
      _topY = _clampTop(
        _topY ?? _defaultTop(screenSize, padding),
        screenSize,
        padding,
      );
      _wasExpandedBeforeDrag = false;
      _expanded = restoreExpanded;
    });
    _syncPulseAndState();
  }

  void _onDragCancel() {
    if (!_isDragging) return;
    final restoreExpanded = _wasExpandedBeforeDrag;
    setState(() {
      _isDragging = false;
      _overCloseTarget = false;
      _dragLeft = null;
      _wasExpandedBeforeDrag = false;
      _expanded = restoreExpanded;
    });
    _syncPulseAndState();
  }

  double _clampTop(double y, Size screenSize, EdgeInsets padding) {
    final minTop = padding.top + 14.0;
    final maxTop = math.max(
      minTop,
      screenSize.height - padding.bottom - 108.0 - _headSize,
    );
    return y.clamp(minTop, maxTop);
  }

  double _defaultTop(Size screenSize, EdgeInsets padding) {
    return _clampTop(screenSize.height * 0.18, screenSize, padding);
  }

  Future<void> _playAdjacent(int delta) async {
    HapticFeedback.selectionClick();
    _switchingTrack = true;
    try {
      final err = await app.playAdjacentChant(delta);
      if (err != null && mounted) {
        showMessage(context, err, icon: Icons.volume_off_rounded);
      }
    } finally {
      _switchingTrack = false;
    }
  }

  void _openSourcePage() {
    HapticFeedback.selectionClick();
    _collapse();
    app.openChantOrigin();
  }

  String _resolveTitle(BuildContext context) {
    final passage = app.activeChantingPassage;
    if (passage != null) {
      Scripture? scripture;
      try {
        scripture = app.catalog.scripture(passage.scriptureId);
      } catch (_) {}
      final scTitle =
          scripture?.titleFor(app.uiLanguage) ?? passage.scriptureId;
      return '$scTitle ${passage.chapter}.${passage.number}'.trim();
    }
    final origin = app.chantOriginRoute;
    if (origin?.destination == Destination.acharya) {
      return context.tr('Atma Acharya');
    }
    return context.tr('Chanting');
  }

  String _resolveStatusSubtitle(BuildContext context) {
    if (app.isChantProcessing) return context.tr('Preparing...');
    if (app.isChanting) return context.tr('Chanting');
    return context.tr('Paused');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        app.speechService,
        app.granthaVaaniPlayer,
        app,
        _visibilityController,
      ]),
      builder: (context, _) {
        final visible = _shouldShow;
        if (!visible && _visibilityController.isDismissed) {
          return const SizedBox.shrink();
        }

        final mq = MediaQuery.of(context);
        final screenSize = mq.size;
        final padding = mq.padding;
        final disableAnimations = mq.disableAnimations;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        // Dynamic entrance/exit progress: springs smoothly out of the side edge
        // on appear and tucks smoothly back into the side edge on disappear.
        final double rawVis = disableAnimations
            ? (visible ? 1.0 : 0.0)
            : _visibilityController.value;
        final double slideCurve = _visibilityController.status ==
                AnimationStatus.reverse
            ? Curves.easeInCubic.transform(rawVis)
            : Curves.easeOutBack.transform(rawVis);
        final double fadeCurve = Curves.easeOutCubic.transform(
          rawVis.clamp(0.0, 1.0),
        );
        final double edgeSlideOffset =
            (_snappedRight ? 1.0 : -1.0) *
            (1.0 - slideCurve) *
            (_headSize + _edgeMargin + 14.0);
        final double scaleFactor = (0.76 + (0.24 * slideCurve)).clamp(0.5, 1.1);

        final top = _isDragging
            ? _clampTopForDrag(
                _topY ?? _defaultTop(screenSize, padding),
                screenSize,
                padding,
              )
            : _clampTop(
                _topY ?? _defaultTop(screenSize, padding),
                screenSize,
                padding,
              );
        final capsuleWidth = math.max(
          _headSize,
          screenSize.width - (_capsuleHorizontalMargin * 2),
        );

        final double currentLeft;
        if (_expanded && visible) {
          currentLeft = _capsuleHorizontalMargin;
        } else if (_isDragging && _dragLeft != null) {
          currentLeft = _dragLeft!.clamp(
            4.0,
            screenSize.width - _headSize - 4.0,
          );
        } else {
          // Always strictly docked to the snapped horizontal edge.
          currentLeft = _snappedRight
              ? screenSize.width - _headSize - _edgeMargin
              : _edgeMargin;
        }

        final isPlaying = app.isChanting;
        final isProcessing = app.isChantProcessing;
        final isPaused = app.isChantPaused;
        final canPrev = app.canPlayPreviousChant && !isProcessing;
        final canNext = app.canPlayNextChant && !isProcessing;

        final accent = isDark
            ? const Color(0xFFFF9A5C)
            : const Color(0xFFEA580C);
        final bgGradient = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF3A2116), Color(0xFF23130C)]
              : const [Color(0xFFFFF8F2), Color(0xFFFDE6D4)],
        );
        final borderColor = accent.withValues(alpha: isDark ? 0.48 : 0.42);
        final titleColor = isDark
            ? const Color(0xFFFFF2E8)
            : const Color(0xFF2E1508);
        final mutedColor = isDark
            ? const Color(0xFFC5A897)
            : const Color(0xFF7A5E4E);

        final animDuration = (_isDragging || disableAnimations)
            ? Duration.zero
            : const Duration(milliseconds: 320);

        return Stack(
          fit: StackFit.expand,
          children: [
            // Tap anywhere outside the expanded capsule to collapse back to head
            if (_expanded && visible)
              Positioned.fill(
                child: GestureDetector(
                  key: const ValueKey('floating_chant_backdrop'),
                  behavior: HitTestBehavior.translucent,
                  onTap: _collapse,
                ),
              ),

            // First-time tooltip beside the collapsed circular head
            if (_showTooltip && visible && !_expanded && !_isDragging)
              Positioned(
                top: top + (_headSize - 32) / 2,
                right: _snappedRight ? (_edgeMargin + _headSize + 8) : null,
                left: _snappedRight ? null : (_edgeMargin + _headSize + 8),
                child: Opacity(
                  opacity: fadeCurve,
                  child: _FirstTimeChantTooltip(
                    key: const ValueKey('floating_chant_first_time_tooltip'),
                    label: context.tr('Tap to open'),
                    snappedRight: _snappedRight,
                    isDark: isDark,
                    accent: accent,
                    onTap: _toggleExpanded,
                  ),
                ),
              ),

            // Floating Messenger-style bottom-center close target (×) while dragging
            if (_isDragging)
              Positioned(
                bottom: padding.bottom + _closeTargetBottomInset,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedScale(
                      scale: _overCloseTarget ? 1.18 : 1.0,
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        key: const ValueKey('floating_chant_close_target'),
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 150),
                        width: _closeTargetSize,
                        height: _closeTargetSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _overCloseTarget
                              ? Theme.of(context).colorScheme.error
                              : (isDark
                                    ? const Color(0xDD2B1810)
                                    : const Color(0xEEFFF6EE)),
                          border: Border.all(
                            color: _overCloseTarget
                                ? Theme.of(context).colorScheme.error
                                : borderColor,
                            width: _overCloseTarget ? 2.0 : 1.4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  (_overCloseTarget
                                          ? Theme.of(context).colorScheme.error
                                          : Colors.black)
                                      .withValues(
                                        alpha: _overCloseTarget ? 0.36 : 0.22,
                                      ),
                              blurRadius: _overCloseTarget ? 18 : 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.close_rounded,
                          size: 26,
                          color: _overCloseTarget ? Colors.white : titleColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // Floating Messenger-style circular head <-> Full-width capsule
            AnimatedPositioned(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              top: top,
              left: currentLeft,
              width: (_expanded && visible) ? capsuleWidth : _headSize,
              height: (_expanded && visible) ? _capsuleHeight : _headSize,
              child: IgnorePointer(
                ignoring: !visible,
                child: Transform.translate(
                  offset: Offset(edgeSlideOffset, 0),
                  child: Transform.scale(
                    scale: scaleFactor,
                    child: Opacity(
                      opacity: fadeCurve,
                      child: Material(
                        color: Colors.transparent,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            // Subtle pulsing breathing halo when collapsed & playing
                            if (!_expanded && isPlaying && !disableAnimations)
                              AnimatedBuilder(
                                animation: _pulseController,
                                builder: (context, _) {
                                  final v = _pulseController.value;
                                  final scale = 1.0 + (v * 0.34);
                                  final alpha =
                                      ((1.0 - v) * (isDark ? 0.36 : 0.28))
                                          .clamp(0.0, 1.0);
                                  return IgnorePointer(
                                    child: Transform.scale(
                                      scale: scale,
                                      child: Container(
                                        width: _headSize,
                                        height: _headSize,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: accent.withValues(
                                              alpha: alpha,
                                            ),
                                            width: 2.0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),

                            // Main morphing surface (single GestureDetector stays mounted across collapse/expand during drag)
                            GestureDetector(
                              key: const ValueKey('floating_chant_drag_surface'),
                              behavior: HitTestBehavior.translucent,
                              onPanStart: (details) =>
                                  _onDragStart(details, screenSize, padding),
                              onPanUpdate: (details) =>
                                  _onDragUpdate(details, screenSize, padding),
                              onPanEnd: (_) => _onDragEnd(screenSize, padding),
                              onPanCancel: _onDragCancel,
                              child: AnimatedContainer(
                                duration: animDuration,
                                curve: Curves.easeOutCubic,
                                width: double.infinity,
                                height: double.infinity,
                                decoration: BoxDecoration(
                                  gradient: bgGradient,
                                  borderRadius: BorderRadius.circular(
                                    (_expanded && visible)
                                        ? _capsuleHeight / 2
                                        : _headSize / 2,
                                  ),
                                  border: Border.all(
                                    color: borderColor,
                                    width: 1.1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? 0.44 : 0.16,
                                      ),
                                      blurRadius: _expanded ? 18 : 14,
                                      offset: const Offset(0, 5),
                                    ),
                                    if (isPlaying)
                                      BoxShadow(
                                        color: accent.withValues(
                                          alpha: isDark ? 0.22 : 0.16,
                                        ),
                                        blurRadius: 14,
                                        spreadRadius: 0.5,
                                      ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    (_expanded && visible)
                                        ? _capsuleHeight / 2
                                        : _headSize / 2,
                                  ),
                                  child: AnimatedSwitcher(
                                    duration: (_isDragging || disableAnimations)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 220),
                                    reverseDuration:
                                        (_isDragging || disableAnimations)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 160),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    child: (_expanded && visible)
                                        ? KeyedSubtree(
                                            key: const ValueKey(
                                              'chant_capsule_content',
                                            ),
                                            child: _buildExpandedCapsuleContent(
                                              context: context,
                                              capsuleWidth: capsuleWidth,
                                              accent: accent,
                                              titleColor: titleColor,
                                              mutedColor: mutedColor,
                                              isDark: isDark,
                                              isPlaying: isPlaying,
                                              isProcessing: isProcessing,
                                              isPaused: isPaused,
                                              canPrev: canPrev,
                                              canNext: canNext,
                                            ),
                                          )
                                        : KeyedSubtree(
                                            key: const ValueKey(
                                              'chant_head_content',
                                            ),
                                            child: _buildCollapsedHeadContent(
                                              context: context,
                                              accent: accent,
                                              isPlaying: isPlaying,
                                              isProcessing: isProcessing,
                                              isPaused: isPaused,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCollapsedHeadContent({
    required BuildContext context,
    required Color accent,
    required bool isPlaying,
    required bool isProcessing,
    required bool isPaused,
  }) {
    return Semantics(
      button: true,
      label: context.tr('Chanting'),
      hint: context.tr('Tap to open'),
      child: GestureDetector(
        key: const ValueKey('floating_chant_head_button'),
        behavior: HitTestBehavior.opaque,
        onTap: _toggleExpanded,
        child: Center(
          child: isProcessing
              ? SizedBox(
                  width: 19,
                  height: 19,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: accent,
                  ),
                )
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedSpeakerBars(
                      isPlaying: isPlaying,
                      color: accent,
                      size: 21,
                    ),
                    if (isPaused)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildExpandedCapsuleContent({
    required BuildContext context,
    required double capsuleWidth,
    required Color accent,
    required Color titleColor,
    required Color mutedColor,
    required bool isDark,
    required bool isPlaying,
    required bool isProcessing,
    required bool isPaused,
    required bool canPrev,
    required bool canNext,
  }) {
    // OverflowBox prevents intermediate RenderFlex overflow while the capsule
    // morphs smoothly from 52dp to full screen width.
    return OverflowBox(
      minWidth: capsuleWidth,
      maxWidth: capsuleWidth,
      alignment: _snappedRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 6, 0),
        child: Row(
          children: [
            // Leading animated speaker bars (dynamic playing indicator)
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: isDark ? 0.20 : 0.14),
              ),
              alignment: Alignment.center,
              child: isProcessing
                  ? SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    )
                  : AnimatedSpeakerBars(
                      isPlaying: isPlaying,
                      color: accent,
                      size: 16,
                    ),
            ),
            const SizedBox(width: 9),

            // Minimal title & status — tapping navigates to the chant source page
            Expanded(
              child: InkWell(
                key: const ValueKey('floating_chant_title_open_source'),
                borderRadius: BorderRadius.circular(10),
                onTap: _openSourcePage,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _resolveTitle(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _resolveStatusSubtitle(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: mutedColor,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),

            // Previous verse
            _CapsuleIconButton(
              key: const ValueKey('floating_chant_prev_button'),
              icon: Icons.skip_previous_rounded,
              tooltip: context.tr('Previous verse'),
              color: canPrev ? titleColor : mutedColor.withValues(alpha: 0.35),
              onPressed: canPrev ? () => unawaited(_playAdjacent(-1)) : null,
            ),

            // Play / Pause
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Semantics(
                button: true,
                label: isPlaying
                    ? context.tr('Pause chant')
                    : context.tr('Resume chant'),
                child: InkWell(
                  key: const ValueKey('floating_chant_play_pause_button'),
                  borderRadius: BorderRadius.circular(18),
                  onTap: isProcessing
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          unawaited(app.toggleChantPause());
                        },
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AtmaColors.actionFill(context),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 19,
                      color: AtmaColors.onAction,
                    ),
                  ),
                ),
              ),
            ),

            // Next verse
            _CapsuleIconButton(
              key: const ValueKey('floating_chant_next_button'),
              icon: Icons.skip_next_rounded,
              tooltip: context.tr('Next verse'),
              color: canNext ? titleColor : mutedColor.withValues(alpha: 0.35),
              onPressed: canNext ? () => unawaited(_playAdjacent(1)) : null,
            ),

            // Go to the corresponding source page
            _CapsuleIconButton(
              key: const ValueKey('floating_chant_open_source_button'),
              icon: Icons.open_in_new_rounded,
              iconSize: 18,
              tooltip: context.tr('Go to source'),
              color: accent,
              onPressed: _openSourcePage,
            ),

            // Collapse bar back into the edge circular head
            _CapsuleIconButton(
              key: const ValueKey('floating_chant_collapse_button'),
              icon: _snappedRight
                  ? Icons.chevron_right_rounded
                  : Icons.chevron_left_rounded,
              iconSize: 21,
              tooltip: context.tr('Collapse'),
              color: mutedColor,
              onPressed: () {
                HapticFeedback.selectionClick();
                _collapse();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CapsuleIconButton extends StatelessWidget {
  const _CapsuleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
    this.iconSize = 20,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onPressed;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: SizedBox(
          width: 32,
          height: 36,
          child: Center(
            child: Icon(icon, size: iconSize, color: color),
          ),
        ),
      ),
    );
  }
}

class _FirstTimeChantTooltip extends StatelessWidget {
  const _FirstTimeChantTooltip({
    super.key,
    required this.label,
    required this.snappedRight,
    required this.isDark,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool snappedRight;
  final bool isDark;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset((snappedRight ? 8 : -8) * (1 - value), 0),
          child: child,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2F1B12) : const Color(0xFFFFFAF5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accent.withValues(alpha: isDark ? 0.45 : 0.36),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!snappedRight) ...[
                  Icon(Icons.chevron_left_rounded, size: 15, color: accent),
                  const SizedBox(width: 2),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFFFFF0E6)
                        : const Color(0xFF2E1508),
                  ),
                ),
                if (snappedRight) ...[
                  const SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 15, color: accent),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
