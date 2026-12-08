import 'package:flutter_test/flutter_test.dart';
import 'package:ayzit_app/core/ads/ad_ids.dart';

void main() {
  test('real ads stay off until the tax and payment setup is done', () {
    expect(AdIds.realAdsEnabled, isFalse);
  });

  test('every unit uses a Google test ID in debug builds', () {
    for (final isAndroid in [true, false]) {
      for (final id in [
        AdIds.banner(isAndroid: isAndroid, isRelease: false),
        AdIds.interstitial(isAndroid: isAndroid, isRelease: false),
        AdIds.rewarded(isAndroid: isAndroid, isRelease: false),
      ]) {
        expect(id, startsWith('ca-app-pub-3940256099942544/'));
      }
    }
  });

  test('debug builds ignore real IDs', () {
    expect(
      AdIds.banner(
          isAndroid: true,
          isRelease: false,
          realEnabled: true,
          androidReal: 'real'),
      AdIds.androidBannerTest,
    );
  });

  test('release builds show nothing while real ads are switched off', () {
    for (final isAndroid in [true, false]) {
      expect(AdIds.banner(isAndroid: isAndroid, isRelease: true), isNull);
      expect(AdIds.interstitial(isAndroid: isAndroid, isRelease: true), isNull);
      expect(AdIds.rewarded(isAndroid: isAndroid, isRelease: true), isNull);
    }
  });

  test('release builds use the real ID once enabled and set', () {
    expect(
      AdIds.banner(
          isAndroid: true,
          isRelease: true,
          realEnabled: true,
          androidReal: 'ca-real'),
      'ca-real',
    );
    expect(
      AdIds.rewarded(
          isAndroid: false,
          isRelease: true,
          realEnabled: true,
          iosReal: 'ca-ios'),
      'ca-ios',
    );
    expect(
      AdIds.interstitial(
          isAndroid: true,
          isRelease: true,
          realEnabled: true,
          androidReal: null),
      isNull,
    );
  });
}
