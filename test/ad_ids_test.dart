import 'package:flutter_test/flutter_test.dart';
import 'package:ayzit_app/core/ads/ad_ids.dart';

void main() {
  group('AdIds.banner', () {
    test('debug builds always use test ads', () {
      expect(
        AdIds.banner(isAndroid: true, isRelease: false, androidReal: 'real'),
        AdIds.androidBannerTest,
      );
      expect(
        AdIds.banner(isAndroid: false, isRelease: false, iosReal: 'real'),
        AdIds.iosBannerTest,
      );
    });

    test('release builds show no ad until the real ID is set', () {
      expect(
        AdIds.banner(isAndroid: true, isRelease: true, androidReal: null),
        isNull,
      );
      expect(
        AdIds.banner(isAndroid: true, isRelease: true, androidReal: ''),
        isNull,
      );
    });

    test('release builds use the real ID once it is set', () {
      expect(
        AdIds.banner(isAndroid: true, isRelease: true, androidReal: 'ca-real'),
        'ca-real',
      );
      expect(
        AdIds.banner(isAndroid: false, isRelease: true, iosReal: 'ca-ios'),
        'ca-ios',
      );
    });
  });

  group('AdIds.interstitial', () {
    test('debug builds always use test ads', () {
      expect(
        AdIds.interstitial(
            isAndroid: true, isRelease: false, androidReal: 'real'),
        AdIds.androidInterstitialTest,
      );
      expect(
        AdIds.interstitial(isAndroid: false, isRelease: false),
        AdIds.iosInterstitialTest,
      );
    });

    test('release builds use the real ID or nothing', () {
      expect(
        AdIds.interstitial(isAndroid: true, isRelease: true, androidReal: null),
        isNull,
      );
      expect(
        AdIds.interstitial(
            isAndroid: true, isRelease: true, androidReal: 'ca-int'),
        'ca-int',
      );
    });
  });

  test('test IDs are Google sample IDs', () {
    for (final id in [
      AdIds.androidBannerTest,
      AdIds.iosBannerTest,
      AdIds.androidInterstitialTest,
      AdIds.iosInterstitialTest,
    ]) {
      expect(id, startsWith('ca-app-pub-3940256099942544/'));
    }
  });
}
