// =============================================
// services/rewarded_ad_service.dart
// Rewarded video ads (AdMob rewarded interstitial format): the user
// chooses to watch a short video from the unlock sheet and gets
// something in return (e.g. all exercises unlocked for 2 hours).
//
// Loading starts only once a screen that offers a video asks for it (see
// [load]), not at app start, so startup stays smooth. After that one ad is
// kept ready. Failed loads (no internet, no fill) are retried with a
// growing delay. Ayzit Pro
// users never get one loaded.
// =============================================

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/ads/ad_ids.dart';
import 'ad_service.dart';

class RewardedAdService {
  RewardedAdService._();
  static final RewardedAdService instance = RewardedAdService._();

  /// True while a video is loaded and ready to show.
  final ValueNotifier<bool> loaded = ValueNotifier<bool>(false);

  RewardedInterstitialAd? _ad;
  bool _loading = false;
  bool _showing = false;
  bool _listening = false;
  bool _wanted = false;
  int _failures = 0;
  Timer? _retry;

  AdService get _ads => AdService.instance;

  String? get _unitId => AdIds.rewarded(
    isAndroid: !kIsWeb && Platform.isAndroid,
    isRelease: kReleaseMode,
  );

  /// Whether this build and device can offer rewarded videos at all. When
  /// false, content that would be unlocked by a video must not be locked.
  bool get available =>
      !kIsWeb &&
      (Platform.isAndroid || Platform.isIOS) &&
      _unitId != null &&
      !_ads.adsUnavailable;

  /// Safe to call many times. Starts preloading once ads are allowed.
  void init() {
    if (_listening) return;
    _listening = true;
    _ads.changes.addListener(_sync);
    _sync();
  }

  void _sync() {
    if (_ads.userIsPremium.value == true) {
      _drop();
      return;
    }
    if (_wanted && _ads.canShowAds) load();
  }

  /// Starts loading a video if none is ready (or as soon as ads are
  /// allowed). Safe to call any time.
  void load() {
    _wanted = true;
    if (_ad != null || _loading || _showing || !_ads.canShowAds) return;
    final unitId = _unitId;
    if (unitId == null) return;
    _retry?.cancel();
    _loading = true;
    try {
      RewardedInterstitialAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loading = false;
            _failures = 0;
            if (!_ads.canShowAds) {
              ad.dispose();
              return;
            }
            _ad = ad;
            loaded.value = true;
          },
          onAdFailedToLoad: (error) {
            _loading = false;
            debugPrint('Rewarded failed to load: ${error.message}');
            _scheduleRetry();
          },
        ),
      );
    } catch (e) {
      _loading = false;
      debugPrint('Rewarded load error: $e');
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    _failures++;
    final seconds = (10 * _failures).clamp(10, 60);
    _retry?.cancel();
    _retry = Timer(Duration(seconds: seconds), load);
  }

  /// Shows the video. Completes with true only if the user watched it to
  /// the end and earned the reward.
  Future<bool> show() async {
    final ad = _ad;
    if (ad == null || _showing || !_ads.canShowAds) return false;
    _ad = null;
    loaded.value = false;
    _showing = true;

    var earned = false;
    final done = Completer<bool>();
    void finish(Ad ad) {
      ad.dispose();
      _showing = false;
      if (!done.isCompleted) done.complete(earned);
      load();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: finish,
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded failed to show: ${error.message}');
        finish(ad);
      },
    );
    try {
      await ad.show(onUserEarnedReward: (_, _) => earned = true);
    } catch (e) {
      debugPrint('Rewarded show error: $e');
      finish(ad);
    }
    return done.future;
  }

  void _drop() {
    _retry?.cancel();
    _ad?.dispose();
    _ad = null;
    loaded.value = false;
  }
}
