import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../ui_components.dart';

/// Optional bottom clearance hint for [AtmaToastController] so minimal overlay
/// notifications float cleanly above bottom docks, verse navigation bars, or
/// chat composers without colliding with them.
class AtmaToastInset extends InheritedWidget {
  const AtmaToastInset({
    super.key,
    required this.extraBottom,
    required super.child,
  });

  final double extraBottom;

  /// Reads the nearest [AtmaToastInset.extraBottom] without registering a
  /// rebuild dependency, making it safe to call inside tap/action handlers.
  static double maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AtmaToastInset>()?.extraBottom ??
      0.0;

  @override
  bool updateShouldNotify(AtmaToastInset oldWidget) =>
      extraBottom != oldWidget.extraBottom;
}

class AtmaToastData {
  const AtmaToastData({
    required this.id,
    required this.message,
    this.translate = true,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.duration = const Duration(milliseconds: 2100),
    this.extraBottom = 0.0,
  });

  final int id;
  final String message;
  final bool translate;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
  final double extraBottom;
}

/// Manages a single live bottom overlay notification that never queues.
///
/// Triggering a new notification while one is already displayed steers and
/// replaces the visible notification immediately.
class AtmaToastController {
  AtmaToastController._();

  static final AtmaToastController instance = AtmaToastController._();

  final ValueNotifier<AtmaToastData?> current = ValueNotifier<AtmaToastData?>(
    null,
  );

  OverlayState? _overlay;
  OverlayEntry? _entry;
  _AtmaToastOverlayState? _activeState;
  int _nextId = 0;

  void show(
    BuildContext context,
    String message, {
    bool translate = true,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null || !overlay.mounted) return;

    final effectiveDuration =
        duration ??
        (actionLabel != null
            ? const Duration(milliseconds: 3200)
            : const Duration(milliseconds: 2100));
    final extraBottom = AtmaToastInset.maybeOf(context);

    final data = AtmaToastData(
      id: ++_nextId,
      message: message,
      translate: translate,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: effectiveDuration,
      extraBottom: extraBottom,
    );

    if (_entry != null && _overlay == overlay && overlay.mounted) {
      current.value = data;
      return;
    }

    _removeCurrentEntryImmediately();
    _overlay = overlay;
    current.value = data;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AtmaToastOverlay(controller: this, entry: entry),
    );
    _entry = entry;
    overlay.insert(entry);
  }

  void dismiss() {
    if (_activeState != null && _activeState!.mounted) {
      _activeState!._startDismiss();
      return;
    }
    _removeCurrentEntryImmediately();
  }

  void _removeCurrentEntryImmediately() {
    final entry = _entry;
    _entry = null;
    _overlay = null;
    _activeState = null;
    current.value = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }

  void _removeEntryIfCurrent(OverlayEntry entry) {
    if (_entry != entry) return;
    _removeCurrentEntryImmediately();
  }

  void _clearIfState(_AtmaToastOverlayState state, OverlayEntry entry) {
    if (_activeState == state) {
      _activeState = null;
    }
    if (_entry == entry) {
      _entry = null;
      _overlay = null;
      current.value = null;
    }
  }
}

class _AtmaToastOverlay extends StatefulWidget {
  const _AtmaToastOverlay({required this.controller, required this.entry});

  final AtmaToastController controller;
  final OverlayEntry entry;

  @override
  State<_AtmaToastOverlay> createState() => _AtmaToastOverlayState();
}

class _AtmaToastOverlayState extends State<_AtmaToastOverlay>
    with TickerProviderStateMixin {
  static const Curve _fastOutCurve = Cubic(0.16, 1.0, 0.3, 1.0);

  late final AnimationController _enterController;
  late final AnimationController _steerController;
  Timer? _dismissTimer;
  AtmaToastData? _displayed;
  bool _started = false;
  bool _isDismissing = false;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _displayed = widget.controller.current.value;
    widget.controller._activeState = this;
    widget.controller.current.addListener(_onDataChanged);

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 150),
    );
    _enterController.addStatusListener(_onEnterStatusChanged);

    _steerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    _enterController.duration = _reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);
    _enterController.reverseDuration = _reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 150);
    _steerController.duration = _reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 170);

    if (!_started) {
      _started = true;
      _enterController.forward(from: 0.0);
      final initial = _displayed;
      if (initial != null) {
        _scheduleDismiss(initial.duration);
      }
    }
  }

  void _onDataChanged() {
    final next = widget.controller.current.value;
    if (next == null || !mounted) return;

    final wasSameOrReplaced = _displayed != null && _displayed!.id != next.id;
    _isDismissing = false;
    _dismissTimer?.cancel();
    setState(() {
      _displayed = next;
    });

    if (_enterController.status == AnimationStatus.reverse ||
        _enterController.status == AnimationStatus.dismissed ||
        _enterController.value < 1.0) {
      _enterController.forward();
    }
    if (wasSameOrReplaced && _enterController.value > 0.15) {
      _steerController.forward(from: 0.0);
    }
    _scheduleDismiss(next.duration);
  }

  void _scheduleDismiss(Duration duration) {
    _dismissTimer?.cancel();
    _dismissTimer = Timer(duration, _startDismiss);
  }

  void _startDismiss() {
    if (!mounted || _isDismissing) return;
    _dismissTimer?.cancel();
    _isDismissing = true;
    if (_reducedMotion) {
      widget.controller._removeEntryIfCurrent(widget.entry);
      return;
    }
    _enterController.reverse();
  }

  void _onEnterStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && _isDismissing) {
      widget.controller._removeEntryIfCurrent(widget.entry);
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    widget.controller.current.removeListener(_onDataChanged);
    _enterController.removeStatusListener(_onEnterStatusChanged);
    widget.controller._clearIfState(this, widget.entry);
    _enterController.dispose();
    _steerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = _displayed;
    if (data == null) return const SizedBox.shrink();

    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final paddingBottom = MediaQuery.paddingOf(context).bottom;
    final bottomBase = math.max(
      viewInsetsBottom + 14.0,
      paddingBottom + data.extraBottom + 16.0,
    );
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid =
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final accent = AtmaColors.accent(context);

    final bgColor = dark
        ? Color.alphaBlend(
            accent.withValues(alpha: 0.07),
            AtmaColors.elevatedDark,
          ).withValues(alpha: solid ? 1.0 : 0.92)
        : AtmaColors.elevatedLight.withValues(alpha: solid ? 1.0 : 0.96);

    final borderColor = solid
        ? Theme.of(context).colorScheme.outline
        : (dark
              ? AtmaColors.outlineDark.withValues(alpha: 0.85)
              : AtmaColors.outlineLight.withValues(alpha: 0.90));

    final textColor = dark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;

    final enterSlide = CurvedAnimation(
      parent: _enterController,
      curve: _fastOutCurve,
      reverseCurve: Curves.easeInCubic,
    );
    final enterOpacity = CurvedAnimation(
      parent: _enterController,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOut),
      reverseCurve: Curves.easeIn,
    );
    final steerCurve = CurvedAnimation(
      parent: _steerController,
      curve: _fastOutCurve,
    );

    final pillContent = DecoratedBox(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AnimatedSize(
          duration: _reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              15,
              9.5,
              data.actionLabel != null ? 8 : 16,
              9.5,
            ),
            child: AnimatedSwitcher(
              duration: _reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              reverseDuration: Duration.zero,
              switchInCurve: _fastOutCurve,
              layoutBuilder: (currentChild, _) =>
                  currentChild ?? const SizedBox.shrink(),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.35),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Row(
                key: ValueKey(data.id),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (data.icon != null) ...[
                    Icon(data.icon, size: 17, color: accent),
                    const SizedBox(width: 9),
                  ] else ...[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent,
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.45),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: AtmaText(
                      data.message,
                      translate: data.translate,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                        color: textColor,
                      ),
                    ),
                  ),
                  if (data.actionLabel != null) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () {
                        final action = data.onAction;
                        _startDismiss();
                        action?.call();
                      },
                      child: AtmaText(
                        data.actionLabel!,
                        style: TextStyle(
                          color: accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final pill = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.36 : 0.11),
            blurRadius: 20,
            spreadRadius: -2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: solid
            ? pillContent
            : BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: pillContent,
              ),
      ),
    );

    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomBase,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1.0,
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Material(
              type: MaterialType.transparency,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: data.onAction == null ? _startDismiss : null,
                onVerticalDragEnd: (details) {
                  if ((details.primaryVelocity ?? 0) > 150) {
                    _startDismiss();
                  }
                },
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _enterController,
                    _steerController,
                  ]),
                  builder: (context, child) {
                    final enterValue = _reducedMotion ? 1.0 : enterSlide.value;
                    final opacityValue = _reducedMotion
                        ? 1.0
                        : enterOpacity.value.clamp(0.0, 1.0);
                    final steerValue = _reducedMotion ? 1.0 : steerCurve.value;

                    final enterDy = _isDismissing
                        ? (1.0 - enterValue) * 14.0
                        : (1.0 - enterValue) * 30.0;
                    final steerDy = (1.0 - steerValue) * 10.0;
                    final scale =
                        (0.94 + 0.06 * enterValue) * (0.96 + 0.04 * steerValue);

                    return Opacity(
                      opacity: opacityValue,
                      child: Transform.translate(
                        offset: Offset(0, enterDy + steerDy),
                        child: Transform.scale(
                          scale: scale,
                          alignment: Alignment.bottomCenter,
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: pill,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
