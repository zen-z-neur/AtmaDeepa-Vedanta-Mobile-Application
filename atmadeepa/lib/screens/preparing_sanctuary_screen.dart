import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/cloud_asset_manager.dart';
import '../ui_components.dart';

/// Screen displayed before opening the home sanctuary for the first time,
/// caching the initial scripture content into App Data with live progress.
class PreparingSanctuaryScreen extends StatefulWidget {
  const PreparingSanctuaryScreen({super.key, required this.app});

  final AppController app;

  @override
  State<PreparingSanctuaryScreen> createState() =>
      _PreparingSanctuaryScreenState();
}

class _PreparingSanctuaryScreenState extends State<PreparingSanctuaryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  double _progress = 0.0;
  String _progressMb = '0.00 MB / 0.00 MB';
  int _completed = 0;
  int _total = CloudAssetManager.startupAssets.length;
  bool _isHydrating = false;
  bool _isDone = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _pulseAnimation = CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOutSine,
    );

    _total = CloudAssetManager.startupAssets.length;
    widget.app.connectivity.addListener(_onConnectivityChanged);
    _startPrefetch();
  }

  void _onConnectivityChanged() {
    if (!mounted || _isDone || _isHydrating) return;
    if (widget.app.connectivity.isOffline) {
      if (!_hasError) {
        setState(() {
          _hasError = true;
        });
      }
    } else if (_hasError) {
      unawaited(_startPrefetch());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulseController.stop();
      _pulseController.value = 1.0;
    } else if (!_pulseController.isAnimating && !_isDone) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    widget.app.connectivity.removeListener(_onConnectivityChanged);
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _retryPrefetch() async {
    await widget.app.connectivity.checkConnection();
    if (!mounted) return;
    await _startPrefetch();
  }

  Future<void> _startPrefetch() async {
    setState(() {
      _hasError = false;
      _isDone = false;
      _isHydrating = false;
    });

    if (CloudAssetManager.instance.isStartupContentCached) {
      setState(() {
        _progress = 1.0;
        _isHydrating = true;
      });
      await widget.app.reloadCatalogFromAppData();
      if (!mounted) return;
      _finishPreparation();
      return;
    }

    if (widget.app.connectivity.isOffline) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
      return;
    }

    unawaited(
      CloudAssetManager.instance
          .prefetchAllAssets(
            assets: CloudAssetManager.startupAssets,
            onByteProgress: (progress) {
              if (!mounted) return;
              setState(() {
                _completed = progress.completedFiles;
                _total = progress.totalFiles;
                _progress = progress.fraction;
                _progressMb = progress.formattedMbProgress;
              });
            },
          )
          .then((success) async {
            if (!mounted) return;
            if (success ||
                _completed >= _total ||
                CloudAssetManager.instance.isStartupContentCached) {
              setState(() {
                _progress = 1.0;
                _isHydrating = true;
              });
              await widget.app.reloadCatalogFromAppData();
              if (!mounted) return;
              _finishPreparation();
            } else {
              setState(() {
                _hasError = true;
              });
            }
          })
          .catchError((_) {
            if (!mounted) return;
            setState(() {
              _hasError = true;
            });
          }),
    );
  }

  void _finishPreparation() {
    _pulseController.stop();
    _pulseController.value = 1.0;
    setState(() {
      _progress = 1.0;
      _completed = _total;
      _isHydrating = false;
      _isDone = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.app.completeSanctuaryPreparation();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = isDark
        ? const Color(0xFFF4EDE6)
        : const Color(0xFF1C1613);
    final secondaryText = isDark
        ? const Color(0xFFA89C93)
        : const Color(0xFF6B5E56);
    final accent = AtmaColors.accent(context);
    final hairline = isDark
        ? AtmaColors.outlineDark.withValues(alpha: 0.45)
        : AtmaColors.outlineLight.withValues(alpha: 0.85);
    final canContinueOffline =
        widget.app.catalog.passages.isNotEmpty ||
        CloudAssetManager.instance.isStartupContentCached;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: canvasBg,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: Scaffold(
        backgroundColor: canvasBg,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Calm grounded mark with whisper-quiet opacity breath
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        final opacity = 0.88 + (0.12 * _pulseAnimation.value);
                        return Opacity(opacity: opacity, child: child);
                      },
                      child: const ClipOval(child: BrandLogoArtwork(size: 80)),
                    ),

                    const SizedBox(height: 32),

                    // Quiet Sanskrit invocation
                    Text(
                      'तपोवनं सज्जीक्रियते',
                      style: AtmaType.scripture(
                        size: 15,
                        height: 1.5,
                        color: accent.withValues(alpha: 0.9),
                        weight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 10),

                    // Main Title
                    Text(
                      _isDone
                          ? context.tr('Your sanctuary is ready')
                          : context.tr('Preparing your sanctuary...'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.3,
                        height: 1.25,
                        color: primaryInk,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 10),

                    // Contemplative Subtitle
                    Text(
                      _isHydrating
                          ? context.tr('Opening the sacred library...')
                          : context.tr(
                              'Preparing essential scriptures for your first reading...',
                            ),
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: secondaryText,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 36),

                    // Refined hairline progress bar + tabular MB readout
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: SizedBox(
                              height: 2.5,
                              child: Stack(
                                children: [
                                  Container(color: hairline),
                                  FractionallySizedBox(
                                    widthFactor: _isDone
                                        ? 1.0
                                        : _progress.clamp(0.0, 1.0),
                                    child: Container(color: accent),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _progressMb,
                            key: const ValueKey('sanctuary-mb-progress'),
                            style: TextStyle(
                              fontSize: 11,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Offline Fallback / Error Controls
                    if (_hasError && !_isDone) ...[
                      const SizedBox(height: 24),
                      Text(
                        canContinueOffline
                            ? context.tr(
                                'Offline mode detected. Cached scriptures are ready to read without internet.',
                              )
                            : context.tr(
                                'Internet connection is required on first launch to download essential scripture content.',
                              ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: secondaryText,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (canContinueOffline) ...[
                            OutlinedButton(
                              onPressed: () async {
                                await widget.app.reloadCatalogFromAppData();
                                if (!mounted) return;
                                widget.app.completeSanctuaryPreparation();
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: isDark
                                    ? AtmaColors.surfaceDark
                                    : AtmaColors.surfaceLight,
                                side: BorderSide.none,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                context.tr('Continue Offline'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: primaryInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          AtmaFilledButton(
                            onPressed: _retryPrefetch,
                            child: Text(
                              context.tr('Retry'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
