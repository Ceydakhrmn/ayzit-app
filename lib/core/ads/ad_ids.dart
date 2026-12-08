// =============================================
// core/ads/ad_ids.dart
// AdMob ad unit IDs.
//
// Debug builds always use Google's official test ads, so the developer
// never clicks real ads. Release builds use the real IDs below; where a
// real ID is not set yet, that ad is simply not shown in release.
//
// The AdMob *app* ID lives in AndroidManifest.xml / Info.plist.
// =============================================

class AdIds {
  AdIds._();

  // ── Real IDs (AdMob console → Apps → Ayzit → Ad units) ──
  // iOS stays null until an iOS app is added in AdMob.
  static const String _androidBannerReal =
      'ca-app-pub-5596389131369145/3826421014';
  static const String? _iosBannerReal = null;
  static const String? _androidInterstitialReal = null;
  static const String? _iosInterstitialReal = null;

  // ── Google's official test IDs ──
  static const androidBannerTest = 'ca-app-pub-3940256099942544/9214589741';
  static const iosBannerTest = 'ca-app-pub-3940256099942544/2435281174';
  static const androidInterstitialTest =
      'ca-app-pub-3940256099942544/1033173712';
  static const iosInterstitialTest = 'ca-app-pub-3940256099942544/4411468910';

  /// Banner unit to request, or null when no ad should be shown.
  static String? banner({
    required bool isAndroid,
    required bool isRelease,
    String? androidReal = _androidBannerReal,
    String? iosReal = _iosBannerReal,
  }) =>
      _pick(
        isAndroid: isAndroid,
        isRelease: isRelease,
        real: isAndroid ? androidReal : iosReal,
        test: isAndroid ? androidBannerTest : iosBannerTest,
      );

  /// Full-screen (interstitial) unit to request, or null when none.
  static String? interstitial({
    required bool isAndroid,
    required bool isRelease,
    String? androidReal = _androidInterstitialReal,
    String? iosReal = _iosInterstitialReal,
  }) =>
      _pick(
        isAndroid: isAndroid,
        isRelease: isRelease,
        real: isAndroid ? androidReal : iosReal,
        test: isAndroid ? androidInterstitialTest : iosInterstitialTest,
      );

  static String? _pick({
    required bool isAndroid,
    required bool isRelease,
    required String? real,
    required String test,
  }) {
    if (!isRelease) return test;
    return (real != null && real.isNotEmpty) ? real : null;
  }
}
