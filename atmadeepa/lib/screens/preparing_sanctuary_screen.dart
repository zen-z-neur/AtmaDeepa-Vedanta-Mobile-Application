import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../app_localizations.dart';
import '../app_theme.dart';
import '../services/cloud_asset_manager.dart';
import '../ui_components.dart';

/// Screen displayed before opening the home sanctuary for the first time,
/// streaming and caching compressed scriptures, cover art, illustrations, and
/// core audio into App Data with live MB progress.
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
  int _downloadedBytes = 0;
  int _totalBytes = CloudAssetManager.instance.totalRequiredBytes;
  int _completed = 0;
  int _total = CloudAssetManager.allAssets.length;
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

    _total = CloudAssetManager.allAssets.length;
    _totalBytes = CloudAssetManager.instance.totalRequiredBytes;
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

    if (CloudAssetManager.instance.isAssetsCached) {
      setState(() {
        _downloadedBytes = _totalBytes;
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
            onByteProgress: (progress) {
              if (!mounted) return;
              setState(() {
                _downloadedBytes = progress.downloadedBytes;
                _totalBytes = progress.totalBytes;
                _completed = progress.completedFiles;
                _total = progress.totalFiles;
                _progress = progress.fraction;
              });
            },
          )
          .then((success) async {
            if (!mounted) return;
            if (success ||
                _completed >= _total ||
                CloudAssetManager.instance.isAssetsCached) {
              setState(() {
                _downloadedBytes = _totalBytes;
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
      _downloadedBytes = _totalBytes;
      _completed = _total;
      _isHydrating = false;
      _isDone = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.app.completeSanctuaryPreparation();
    });
  }

  String _formatMbProgress() {
    final total = _totalBytes > 0 ? _totalBytes : 1;
    final downloaded = (_isDone || _isHydrating)
        ? total
        : _downloadedBytes.clamp(0, total);
    final downloadedMb = (downloaded / (1024 * 1024)).toStringAsFixed(2);
    final totalMb = (total / (1024 * 1024)).toStringAsFixed(2);
    return '$downloadedMb MB / $totalMb MB';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? AtmaColors.canvasDark : AtmaColors.canvasLight;
    final primaryInk = isDark
        ? AtmaColors.textPrimaryDark
        : AtmaColors.textPrimaryLight;
    final secondaryText = isDark
        ? AtmaColors.textSecondaryDark
        : AtmaColors.textSecondaryLight;
    final accent = AtmaColors.accent(context);
    final canContinueOffline =
        widget.app.catalog.passages.isNotEmpty ||
        CloudAssetManager.instance.hasScriptureCorpusCached;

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
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Sacred Breathing Lamp Artwork
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        final pulseVal = _pulseAnimation.value;
                        return Container(
                          width: 120,
                          height: 120,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(
                                  alpha: 0.18 + (0.22 * pulseVal),
                                ),
                                blurRadius: 28 + (16 * pulseVal),
                                spreadRadius: 4 + (6 * pulseVal),
                              ),
                            ],
                          ),
                          child: Transform.scale(
                            scale: 0.96 + (0.08 * pulseVal),
                            child: const BrandLogoArtwork(size: 88),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 36),

                    // Sanskrit Invocation
                    Text(
                      'तपोवनं सज्जीक्रियते',
                      style: TextStyle(
                        fontSize: 16,
                        letterSpacing: 1.8,
                        fontWeight: FontWeight.w600,
                        color: accent.withValues(alpha: 0.9),
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 10),

                    // Main Title
                    Text(
                      _isDone
                          ? context.tr('Your sanctuary is ready')
                          : context.tr('Preparing your sanctuary...'),
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.4,
                            color: primaryInk,
                          ) ??
                          TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: primaryInk,
                          ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 12),

                    // Contemplative Subtitle
                    Text(
                      _isHydrating
                          ? context.tr('Opening the sacred library...')
                          : context.tr(
                              'Storing scriptures and art for offline contemplation...',
                            ),
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: secondaryText,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 36),

                    // Progress Bar Container + Live MB Readout
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: SizedBox(
                              height: 8,
                              child: Stack(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF281C16)
                                          : const Color(0xFFE9DFD6),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: _isDone
                                        ? 1.0
                                        : _progress.clamp(0.0, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AtmaColors.primaryCta,
                                            accent,
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _formatMbProgress(),
                            key: const ValueKey('sanctuary-mb-progress'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.2,
                              color: secondaryText,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),

                    // Offline Fallback / Error Controls
                    if (_hasError && !_isDone) ...[
                      const SizedBox(height: 18),
                      Text(
                        canContinueOffline
                            ? context.tr(
                                'Offline mode detected. Cached scriptures are ready to read without internet.',
                              )
                            : context.tr(
                                'Internet connection is required on first launch to download the sacred scripture library to your device.',
                              ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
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
                                side: BorderSide(
                                  color: accent.withValues(alpha: 0.5),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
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
                            const SizedBox(width: 14),
                          ],
                          ElevatedButton(
                            onPressed: _retryPrefetch,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AtmaColors.primaryCta,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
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
