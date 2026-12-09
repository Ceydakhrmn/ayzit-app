// =============================================
// core/ads/ad_ids.dart
// AdMob ad unit IDs.
//
// Debug builds always use Google's official test ads, so the developer
// never clicks real ads. Release builds show real ads only when
// [realAdsEnabled] is true and that unit's real ID is set; otherwise that
// ad is simply not shown (test ads are never shipped to users).
//
// The AdMob *app* ID lives in AndroidManifest.xml / Info.plist.
// =============================================

class AdIds {
  AdIds._();

  /// Master switch for real (paid) ads. Stays false until the 20/B tax
  /// exemption, bank account and AdMob payment profile are in place.
  static const bool realAdsEnabled = false;

  // ── Real IDs (AdMob console → Apps → Ayzit → Ad units) ──
  // iOS stays null until an iOS app is added in AdMob.
  static const String _androidBannerReal =
      'ca-app-pub-5596389131369145/3826421014';
  static const String? _iosBannerReal = null;
  static const String _androidInterstitialReal =
      'ca-app-pub-5596389131369145/1449940620';
  static const String? _iosInterstitialReal = null;
  // Rewarded interstitial format (AdMob: "Ödüllü geçiş reklamı").
  static const String _androidRewardedReal =
      'ca-app-pub-5596389131369145/8375275779';
  static const String? _iosRewardedReal = null;

  // ── Google's official test IDs ──
  static const androidBannerTest = 'ca-app-pub-3940256099942544/9214589741';
  static const iosBannerTest = 'ca-app-pub-3940256099942544/2435281174';
  static const androidInterstitialTest =
      'ca-app-pub-3940256099942544/1033173712';
  static const iosInterstitialTest = 'ca-app-pub-3940256099942544/4411468910';
  static const androidRewardedTest = 'ca-app-pub-3940256099942544/5354046379';
  static const iosRewardedTest = 'ca-app-pub-3940256099942544/6978759866';

  /// Banner unit to request, or null when no ad should be shown.
  static String? banner({
    required bool isAndroid,
    required bool isRelease,
    bool realEnabled = realAdsEnabled,
    String? androidReal = _androidBannerReal,
    String? iosReal = _iosBannerReal,
  }) => _pick(
    isRelease: isRelease,
    realEnabled: realEnabled,
    real: isAndroid ? androidReal : iosReal,
    test: isAndroid ? androidBannerTest : iosBannerTest,
  );

  /// Full-screen (interstitial) unit to request, or null when none.
  static String? interstitial({
    required bool isAndroid,
    required bool isRelease,
    bool realEnabled = realAdsEnabled,
    String? androidReal = _androidInterstitialReal,
    String? iosReal = _iosInterstitialReal,
  }) => _pick(
    isRelease: isRelease,
    realEnabled: realEnabled,
    real: isAndroid ? androidReal : iosReal,
    test: isAndroid ? androidInterstitialTest : iosInterstitialTest,
  );

  /// Rewarded interstitial (video) unit to request, or null when none.
  static String? rewarded({
    required bool isAndroid,
    required bool isRelease,
    bool realEnabled = realAdsEnabled,
    String? androidReal = _androidRewardedReal,
    String? iosReal = _iosRewardedReal,
  }) => _pick(
    isRelease: isRelease,
    realEnabled: realEnabled,
    real: isAndroid ? androidReal : iosReal,
    test: isAndroid ? androidRewardedTest : iosRewardedTest,
  );

  static String? _pick({
    required bool isRelease,
    required bool realEnabled,
    required String? real,
    required String test,
  }) {
    if (!isRelease) return test;
    if (!realEnabled) return null;
    return (real != null && real.isNotEmpty) ? real : null;
  }
}
