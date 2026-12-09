import 'package:flutter_test/flutter_test.dart';
import 'package:ayzit_app/services/exercise_unlock_service.dart';

void main() {
  final now = DateTime(2026, 12, 8, 12);

  bool locked({
    int index = 5,
    bool? isPremium = false,
    bool videosAvailable = true,
    DateTime? unlockedUntil,
  }) => ExerciseUnlockService.isLocked(
    index: index,
    isPremium: isPremium,
    videosAvailable: videosAvailable,
    unlockedUntil: unlockedUntil,
    now: now,
  );

  test('the first 2 exercises are always free', () {
    for (var i = 0; i < ExerciseUnlockService.freeCount; i++) {
      expect(locked(index: i), isFalse);
    }
    expect(locked(index: ExerciseUnlockService.freeCount), isTrue);
  });

  test('Ayzit Pro users see everything', () {
    expect(locked(isPremium: true), isFalse);
  });

  test('nothing is locked before the premium status is known', () {
    expect(locked(isPremium: null), isFalse);
  });

  test('nothing is locked when videos cannot be offered', () {
    expect(locked(videosAvailable: false), isFalse);
  });

  test('a video unlocks everything until it expires', () {
    expect(locked(unlockedUntil: now.add(const Duration(hours: 1))), isFalse);
    expect(locked(unlockedUntil: now), isTrue);
    expect(
      locked(unlockedUntil: now.subtract(const Duration(minutes: 1))),
      isTrue,
    );
  });

  test('a video unlocks one exercise for 24 hours', () {
    expect(ExerciseUnlockService.unlockDuration, const Duration(hours: 24));
  });

  test('unlocks are saved per exercise and survive a restart', () {
    final unlocks = {
      'butterfly': now.add(const Duration(hours: 5)),
      'camel': now.add(const Duration(hours: 20)),
    };
    final restored = ExerciseUnlockService.decode(
      ExerciseUnlockService.encode(unlocks),
      now: now,
    );
    expect(restored, unlocks);
    expect(restored.containsKey('child'), isFalse);
  });

  test('ended unlocks and broken entries are dropped', () {
    final restored = ExerciseUnlockService.decode([
      'butterfly|${now.subtract(const Duration(minutes: 1)).millisecondsSinceEpoch}',
      'camel|${now.add(const Duration(hours: 1)).millisecondsSinceEpoch}',
      'broken',
      'bad|notanumber',
    ], now: now);
    expect(restored.keys, ['camel']);
  });

  test('articles and the garden need a video only for free users', () {
    bool needs({bool? isPremium = false, bool videos = true, DateTime? until}) =>
        ExerciseUnlockService.needsVideo(
          isPremium: isPremium,
          videosAvailable: videos,
          unlockedUntil: until,
          now: now,
        );
    expect(needs(), isTrue);
    expect(needs(isPremium: true), isFalse);
    expect(needs(isPremium: null), isFalse);
    expect(needs(videos: false), isFalse);
    expect(needs(until: now.add(const Duration(hours: 3))), isFalse);
  });
}
