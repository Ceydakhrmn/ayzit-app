import 'package:flutter_test/flutter_test.dart';
import 'package:ayzit_app/core/ads/interstitial_pacing.dart';

void main() {
  final start = DateTime(2026, 12, 8, 12);
  DateTime at(Duration d) => start.add(d);

  InterstitialPacing pacing() => InterstitialPacing(startedAt: start);

  test('no ad right after the app opens', () {
    final p = pacing();
    for (var i = 0; i < 5; i++) {
      expect(p.onBreak(at(const Duration(seconds: 30))), isFalse);
    }
  });

  test('an ad needs 4 breaks', () {
    final p = pacing();
    final t = at(const Duration(minutes: 5));
    expect(p.onBreak(t), isFalse);
    expect(p.onBreak(t), isFalse);
    expect(p.onBreak(t), isFalse);
    expect(p.onBreak(t), isTrue);
  });

  test('keeps a minimum gap between two ads', () {
    final p = pacing();
    final t = at(const Duration(minutes: 5));
    p
      ..onBreak(t)
      ..onBreak(t)
      ..onBreak(t);
    expect(p.onBreak(t), isTrue);
    p.markShown(t);

    final soon = t.add(const Duration(minutes: 1));
    for (var i = 0; i < 5; i++) {
      expect(p.onBreak(soon), isFalse);
    }
    // Breaks during the gap still count, so the first break after 3 minutes
    // shows; 2 min 59 s is still too early.
    expect(p.onBreak(t.add(const Duration(minutes: 2, seconds: 59))), isFalse);
    expect(p.onBreak(t.add(const Duration(minutes: 3))), isTrue);
  });

  test('breaks reset after an ad is shown', () {
    final p = pacing();
    final t = at(const Duration(minutes: 5));
    p
      ..onBreak(t)
      ..onBreak(t)
      ..onBreak(t)
      ..onBreak(t)
      ..markShown(t);
    final later = t.add(const Duration(minutes: 10));
    expect(p.onBreak(later), isFalse);
    expect(p.onBreak(later), isFalse);
    expect(p.onBreak(later), isFalse);
    expect(p.onBreak(later), isTrue);
  });

  test('debug pacing is quicker', () {
    final p = InterstitialPacing.debug(startedAt: start);
    final t = at(const Duration(seconds: 15));
    expect(p.onBreak(t), isFalse);
    expect(p.onBreak(t), isTrue);
  });
}
