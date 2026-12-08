import 'package:flutter_test/flutter_test.dart';
import 'package:ayzit_app/services/exercise_unlock_service.dart';

void main() {
  final now = DateTime(2026, 12, 8, 12);

  bool locked({
    int index = 5,
    bool? isPremium = false,
    bool videosAvailable = true,
    DateTime? unlockedUntil,
  }) =>
      ExerciseUnlockService.isLocked(
        index: index,
        isPremium: isPremium,
        videosAvailable: videosAvailable,
        unlockedUntil: unlockedUntil,
        now: now,
      );

  test('the first 3 exercises are always free', () {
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
}
