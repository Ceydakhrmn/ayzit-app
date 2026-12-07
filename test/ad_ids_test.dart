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

    test('release builds fall back to test ads until real IDs are set', () {
      expect(
        AdIds.banner(isAndroid: true, isRelease: true, androidReal: null),
        AdIds.androidBannerTest,
      );
      expect(
        AdIds.banner(isAndroid: true, isRelease: true, androidReal: ''),
        AdIds.androidBannerTest,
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

    test('test IDs are Google sample IDs', () {
      expect(
        AdIds.androidBannerTest,
        startsWith('ca-app-pub-3940256099942544/'),
      );
      expect(AdIds.iosBannerTest, startsWith('ca-app-pub-3940256099942544/'));
    });
  });
}
