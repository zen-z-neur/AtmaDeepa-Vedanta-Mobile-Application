import 'dart:async';

import 'package:atmadeepa/services/rewarded_ad_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// Use the SDK codecs to exercise the actual native callback contract.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final ads = instanceManager.channel;
  final ump = MethodChannel(
    'plugins.flutter.io/google_mobile_ads/ump',
    StandardMethodCodec(UserMessagingCodec()),
  );
  var consent = true;
  var earn = true;
  var failLoad = false;
  var loads = 0;
  var disposals = 0;
  String? verifiedUser;

  Future<void> event(
    int id,
    String name, [
    Map<String, dynamic> extra = const {},
  ]) async {
    final done = Completer<void>();
    binding.defaultBinaryMessenger.handlePlatformMessage(
      ads.name,
      ads.codec.encodeMethodCall(
        MethodCall('onAdEvent', {'adId': id, 'eventName': name, ...extra}),
      ),
      (_) => done.complete(),
    );
    await done.future;
  }

  setUp(() {
    consent = true;
    earn = true;
    failLoad = false;
    loads = 0;
    disposals = 0;
    verifiedUser = null;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(ump, (call) async {
      if (call.method == 'ConsentInformation#canRequestAds') return consent;
      return null;
    });
    binding.defaultBinaryMessenger.setMockMethodCallHandler(ads, (call) async {
      if (call.method == 'MobileAds#initialize') {
        return InitializationStatus({});
      }
      if (call.method == 'loadRewardedAd') {
        loads++;
        final id = call.arguments['adId'] as int;
        scheduleMicrotask(
          () => event(
            id,
            failLoad ? 'onAdFailedToLoad' : 'onAdLoaded',
            failLoad
                ? {'loadAdError': LoadAdError(3, 'test', 'No fill', null)}
                : {},
          ),
        );
      }
      if (call.method == 'setServerSideVerificationOptions') {
        verifiedUser =
            (call.arguments['serverSideVerificationOptions']
                    as ServerSideVerificationOptions)
                .userId;
      }
      if (call.method == 'showAdWithoutView') {
        final id = call.arguments['adId'] as int;
        scheduleMicrotask(() async {
          if (earn) {
            await event(id, 'onRewardedAdUserEarnedReward', {
              'rewardItem': RewardItem(20, 'Dipa'),
            });
            await event(id, 'onRewardedAdUserEarnedReward', {
              'rewardItem': RewardItem(20, 'Dipa'),
            });
          }
          await event(id, 'onAdDismissedFullScreenContent');
        });
      }
      if (call.method == 'disposeAd') disposals++;
      return null;
    });
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(ads, null);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(ump, null);
  });

  test(
    'SDK completion pays once despite duplicate callbacks and disposes ad',
    () async {
      var rewards = 0;
      final result = await RewardedAdService().show(
        userId: 'seeker',
        onEarned: () => rewards++,
      );
      expect(result, RewardedAdResult.earned);
      expect(rewards, 1);
      expect(loads, 1);
      expect(disposals, 1);
      expect(verifiedUser, 'seeker');
    },
  );
  test('early dismissal pays nothing', () async {
    earn = false;
    var rewards = 0;
    expect(
      await RewardedAdService().show(
        userId: 'seeker',
        onEarned: () => rewards++,
      ),
      RewardedAdResult.dismissed,
    );
    expect(rewards, 0);
    expect(disposals, 1);
  });
  test('consent denial never requests an ad or pays a reward', () async {
    consent = false;
    var rewards = 0;
    expect(
      await RewardedAdService().show(
        userId: 'seeker',
        onEarned: () => rewards++,
      ),
      RewardedAdResult.unavailable,
    );
    expect(rewards, 0);
    expect(loads, 0);
  });
  test('no-fill fails cleanly without paying', () async {
    failLoad = true;
    var rewards = 0;
    expect(
      await RewardedAdService().show(
        userId: 'seeker',
        onEarned: () => rewards++,
      ),
      RewardedAdResult.unavailable,
    );
    expect(rewards, 0);
  });
}
