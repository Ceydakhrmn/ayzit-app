// =============================================
// core/ads/ad_ids.dart
// AdMob ad unit IDs.
//
// Until the real IDs from the AdMob console are filled in below, every
// build shows Google's official test ads (they earn nothing). Debug builds
// always use test ads, so the developer never clicks real ads.
//
// The AdMob *app* ID lives in AndroidManifest.xml / Info.plist and must be
// switched to the real one at the same time.
// =============================================

class AdIds {
  AdIds._();

  // ── Real IDs (AdMob console → Apps → Ayzit → Ad units) ──
  // iOS stays null until an iOS app is added in AdMob.
  static const String _androidBannerReal =
      'ca-app-pub-5596389131369145/3826421014';
  static const String? _iosBannerReal = null;

  // ── Google's official test IDs (adaptive banner) ──
  static const androidBannerTest = 'ca-app-pub-3940256099942544/9214589741';
  static const iosBannerTest = 'ca-app-pub-3940256099942544/2435281174';

  /// Banner unit to request. Real IDs are used only in release builds and
  /// only once they are set.
  static String banner({
    required bool isAndroid,
    required bool isRelease,
    String? androidReal = _androidBannerReal,
    String? iosReal = _iosBannerReal,
  }) {
    final real = isAndroid ? androidReal : iosReal;
    if (isRelease && real != null && real.isNotEmpty) return real;
    return isAndroid ? androidBannerTest : iosBannerTest;
  }
}
