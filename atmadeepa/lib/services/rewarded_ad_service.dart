import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

enum RewardedAdResult { earned, dismissed, unavailable }

/// Rewards only come from the SDK earned-reward callback, never a timer.
/// Release builds require the publisher's own ad unit; debug uses Google's test.
class RewardedAdService {
  bool _busy = false;
  Future<bool>? _consent;
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  static String get _unit => defaultTargetPlatform == TargetPlatform.android
      ? const String.fromEnvironment(
          'ADMOB_ANDROID_REWARDED_UNIT',
          defaultValue: kReleaseMode
              ? ''
              : 'ca-app-pub-3940256099942544/5224354917',
        )
      : const String.fromEnvironment(
          'ADMOB_IOS_REWARDED_UNIT',
          defaultValue: kReleaseMode
              ? ''
              : 'ca-app-pub-3940256099942544/1712485313',
        );

  Future<bool> _gatherConsent() async {
    final result = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        ConsentForm.loadAndShowConsentFormIfRequired((error) async {
          result.complete(await ConsentInformation.instance.canRequestAds());
        });
      },
      (_) => result.complete(false),
    );
    final allowed = await result.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () => false,
    );
    if (allowed) await MobileAds.instance.initialize();
    return allowed;
  }

  Future<bool> privacyOptionsRequired() async {
    if (!supported) return false;
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  void showPrivacyOptions() {
    if (!supported) return;
    ConsentForm.showPrivacyOptionsForm((_) {
      _consent = null;
    });
  }

  Future<RewardedAdResult> show({
    required String userId,
    required VoidCallback onEarned,
  }) async {
    if (_busy || !supported || _unit.isEmpty) {
      return RewardedAdResult.unavailable;
    }
    _busy = true;
    RewardedAd? activeAd;
    try {
      _consent ??= _gatherConsent();
      if (!await _consent!) {
        _consent = null;
        return RewardedAdResult.unavailable;
      }
      final loaded = Completer<RewardedAd?>();
      await RewardedAd.load(
        adUnitId: _unit,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (loaded.isCompleted) {
              ad.dispose();
            } else {
              loaded.complete(ad);
            }
          },
          onAdFailedToLoad: (_) {
            if (!loaded.isCompleted) loaded.complete(null);
          },
        ),
      );
      final ad = await loaded.future.timeout(
        const Duration(seconds: 40),
        onTimeout: () {
          loaded.complete(null);
          return null;
        },
      );
      if (ad == null) return RewardedAdResult.unavailable;
      activeAd = ad;
      await ad.setServerSideOptions(
        ServerSideVerificationOptions(userId: userId),
      );
      final closed = Completer<RewardedAdResult>();
      var earned = false;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          activeAd = null;
          if (!closed.isCompleted) {
            closed.complete(
              earned ? RewardedAdResult.earned : RewardedAdResult.dismissed,
            );
          }
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          activeAd = null;
          if (!closed.isCompleted) {
            closed.complete(RewardedAdResult.unavailable);
          }
        },
      );
      await ad.show(
        onUserEarnedReward: (_, _) {
          if (earned) return;
          earned = true;
          onEarned();
        },
      );
      return await closed.future;
    } catch (_) {
      activeAd?.dispose();
      _consent = null;
      return RewardedAdResult.unavailable;
    } finally {
      _busy = false;
    }
  }
}
