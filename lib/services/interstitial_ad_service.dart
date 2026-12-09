// =============================================
// services/interstitial_ad_service.dart
// Full-screen ads (image or video) shown at natural breaks.
//
// Screens call [onBreak] when the user finishes something (switches tab,
// closes a post). [InterstitialPacing] decides whether an ad may appear;
// the ad is loaded from the first break on, so it opens instantly when
// its turn comes. Ayzit Pro users never get one
// loaded or shown.
// =============================================

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/ads/ad_ids.dart';
import '../core/ads/interstitial_pacing.dart';
import 'ad_service.dart';

class InterstitialAdService {
  InterstitialAdService._();
  static final InterstitialAdService instance = InterstitialAdService._();

  InterstitialPacing? _pacing;
  InterstitialAd? _ad;
  bool _loading = false;
  bool _showing = false;
  bool _listening = false;

  AdService get _ads => AdService.instance;

  /// Safe to call many times. Starts preloading once ads are allowed.
  void init() {
    if (_listening) return;
    _listening = true;
    _ads.changes.addListener(_sync);
    _sync();
  }

  void _sync() {
    if (_ads.userIsPremium.value == true) {
      _ad?.dispose();
      _ad = null;
      return;
    }
    if (!_ads.canShowAds) return;
    final now = DateTime.now();
    _pacing ??= kReleaseMode
        ? InterstitialPacing(startedAt: now)
        : InterstitialPacing.debug(startedAt: now);
    // No preload here: loading every ad format at once at startup makes
    // the app stutter. The first break starts the load, so the ad is ready
    // well before pacing allows one.
  }

  void _load() {
    if (_ad != null || _loading || !_ads.canShowAds) return;
    final unitId = AdIds.interstitial(
      isAndroid: Platform.isAndroid,
      isRelease: kReleaseMode,
    );
    if (unitId == null) return;
    _loading = true;
    try {
      InterstitialAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loading = false;
            if (!_ads.canShowAds) {
              ad.dispose();
              return;
            }
            _ad = ad;
          },
          onAdFailedToLoad: (error) {
            _loading = false;
            debugPrint('Interstitial failed to load: ${error.message}');
          },
        ),
      );
    } catch (e) {
      _loading = false;
      debugPrint('Interstitial load error: $e');
    }
  }

  /// Call at a natural break. Shows an ad only if pacing allows it.
  void onBreak() {
    final pacing = _pacing;
    if (!_ads.canShowAds || pacing == null || _showing) return;
    // A failed load (e.g. no fill) is retried at the next break. Start it
    // after the page transition so it does not make the animation stutter.
    if (_ad == null) {
      Future.delayed(const Duration(seconds: 1), _load);
    }
    if (!pacing.onBreak(DateTime.now())) return;

    final ad = _ad;
    if (ad == null) return;
    _ad = null;
    _showing = true;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => _finish(ad),
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial failed to show: ${error.message}');
        _finish(ad);
      },
    );
    pacing.markShown(DateTime.now());
    try {
      ad.show();
    } catch (e) {
      debugPrint('Interstitial show error: $e');
      _finish(ad);
    }
  }

  void _finish(InterstitialAd ad) {
    ad.dispose();
    _showing = false;
    _load();
  }
}
