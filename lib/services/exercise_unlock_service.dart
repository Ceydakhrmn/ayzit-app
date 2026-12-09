// =============================================
// services/exercise_unlock_service.dart
// Which exercises and articles are free and which need a rewarded video
// or Ayzit Pro.
//
// The first [freeCount] exercises of every list are always free. Each of
// the others is locked for free users until they watch a rewarded video
// for that exercise, which opens just that one for [unlockDuration].
// Nothing is locked when videos cannot be offered (e.g. ads are off in
// this build or the user declined ad consent), so content is never locked
// without a free way to open it.
// =============================================

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExerciseUnlockService {
  ExerciseUnlockService._();
  static final ExerciseUnlockService instance = ExerciseUnlockService._();

  static const int freeCount = 2;
  static const Duration unlockDuration = Duration(hours: 24);
  static const String _prefsKey = 'exercise_unlocks';
  // Earlier builds unlocked every exercise with one video.
  static const String _legacyPrefsKey = 'exercises_unlocked_until';

  /// End of the video unlock for each exercise key.
  final ValueNotifier<Map<String, DateTime>> unlocks =
      ValueNotifier<Map<String, DateTime>>(const {});

  bool _loaded = false;

  /// Reads saved unlocks. Safe to call many times.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyPrefsKey);
      unlocks.value = decode(
        prefs.getStringList(_prefsKey) ?? const [],
        now: DateTime.now(),
      );
    } catch (e) {
      debugPrint('ExerciseUnlockService.load failed: $e');
    }
  }

  /// End of the unlock for [key], or null if it was never unlocked.
  DateTime? unlockedUntil(String key) => unlocks.value[key];

  /// Unlocks the exercise [key] for [unlockDuration] from now.
  Future<void> unlockAfterVideo(String key) async {
    final now = DateTime.now();
    final next = {
      ...prune(unlocks.value, now: now),
      key: now.add(unlockDuration),
    };
    unlocks.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, encode(next));
    } catch (e) {
      debugPrint('ExerciseUnlockService.save failed: $e');
    }
  }

  /// Whether the exercise at [index] in its list is locked right now.
  /// [unlockedUntil] is that exercise's own video unlock.
  static bool isLocked({
    required int index,
    required bool? isPremium,
    required bool videosAvailable,
    required DateTime? unlockedUntil,
    required DateTime now,
  }) {
    if (index < freeCount) return false;
    return needsVideo(
      isPremium: isPremium,
      videosAvailable: videosAvailable,
      unlockedUntil: unlockedUntil,
      now: now,
    );
  }

  /// Whether gated content (any exercise past the free ones, an article,
  /// growing the garden) needs a video right now.
  static bool needsVideo({
    required bool? isPremium,
    required bool videosAvailable,
    required DateTime? unlockedUntil,
    required DateTime now,
  }) {
    if (isPremium != false) return false; // Pro, or not known yet
    if (!videosAvailable) return false;
    if (unlockedUntil != null && now.isBefore(unlockedUntil)) return false;
    return true;
  }

  /// Drops unlocks that have already ended.
  @visibleForTesting
  static Map<String, DateTime> prune(
    Map<String, DateTime> unlocks, {
    required DateTime now,
  }) => {
    for (final e in unlocks.entries)
      if (now.isBefore(e.value)) e.key: e.value,
  };

  /// Stored as `key|millisecondsSinceEpoch` strings.
  @visibleForTesting
  static List<String> encode(Map<String, DateTime> unlocks) => [
    for (final e in unlocks.entries)
      '${e.key}|${e.value.millisecondsSinceEpoch}',
  ];

  @visibleForTesting
  static Map<String, DateTime> decode(
    List<String> raw, {
    required DateTime now,
  }) {
    final out = <String, DateTime>{};
    for (final item in raw) {
      final i = item.lastIndexOf('|');
      if (i <= 0) continue;
      final ms = int.tryParse(item.substring(i + 1));
      if (ms == null) continue;
      out[item.substring(0, i)] = DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return prune(out, now: now);
  }
}
