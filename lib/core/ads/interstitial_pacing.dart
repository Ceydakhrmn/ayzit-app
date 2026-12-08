// =============================================
// core/ads/interstitial_pacing.dart
// Decides when a full-screen ad may appear.
//
// AdMob policy forbids full-screen ads that interrupt the user or pop up on
// every tap, so ads are only offered at natural breaks (switching tabs,
// closing a post) and are capped:
//   * never in the first 2 minutes after the app opens,
//   * at least 3 minutes between two ads,
//   * only on every 4th break.
// =============================================

class InterstitialPacing {
  InterstitialPacing({
    required this.startedAt,
    this.firstDelay = const Duration(minutes: 2),
    this.minGap = const Duration(minutes: 3),
    this.breaksPerAd = 4,
  });

  /// Faster pacing for debug builds, so the ad can be tried out quickly.
  InterstitialPacing.debug({required this.startedAt})
      : firstDelay = const Duration(seconds: 10),
        minGap = const Duration(seconds: 30),
        breaksPerAd = 2;

  final DateTime startedAt;
  final Duration firstDelay;
  final Duration minGap;
  final int breaksPerAd;

  DateTime? _lastShown;
  int _breaks = 0;

  /// Records a natural break and returns whether an ad may be shown now.
  bool onBreak(DateTime now) {
    _breaks++;
    if (now.difference(startedAt) < firstDelay) return false;
    final last = _lastShown;
    if (last != null && now.difference(last) < minGap) return false;
    return _breaks >= breaksPerAd;
  }

  /// Call when an ad was actually shown.
  void markShown(DateTime now) {
    _lastShown = now;
    _breaks = 0;
  }
}
