// =============================================
// services/exercise_unlock_service.dart
// Which exercises are free and which need a rewarded video or Ayzit Pro.
//
// The first [freeCount] exercises of every list are always free. The rest
// are locked for free users, unless they watched a rewarded video in the
// last 24 hours. Nothing is locked when videos cannot be offered (e.g. ads
// are off in this build or the user declined ad consent), so content is
// never locked without a free way to open it.
// =============================================

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExerciseUnlockService {
  ExerciseUnlockService._();
  static final ExerciseUnlockService instance = ExerciseUnlockService._();

  static const int freeCount = 3;
  static const Duration unlockDuration = Duration(hours: 24);
  static const String _prefsKey = 'exercises_unlocked_until';

  /// End of the current video unlock, or null if none.
  final ValueNotifier<DateTime?> unlockedUntil = ValueNotifier<DateTime?>(null);

  bool _loaded = false;

  /// Reads a saved unlock. Safe to call many times.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_prefsKey);
      if (ms != null) {
        unlockedUntil.value = DateTime.fromMillisecondsSinceEpoch(ms);
      }
    } catch (e) {
      debugPrint('ExerciseUnlockService.load failed: $e');
    }
  }

  /// Unlocks every exercise for [unlockDuration] from now.
  Future<void> unlockAfterVideo() async {
    final until = DateTime.now().add(unlockDuration);
    unlockedUntil.value = until;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefsKey, until.millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('ExerciseUnlockService.save failed: $e');
    }
  }

  /// Whether the exercise at [index] in its list is locked right now.
  static bool isLocked({
    required int index,
    required bool? isPremium,
    required bool videosAvailable,
    required DateTime? unlockedUntil,
    required DateTime now,
  }) {
    if (index < freeCount) return false;
    if (isPremium != false) return false; // Pro, or not known yet
    if (!videosAvailable) return false;
    if (unlockedUntil != null && now.isBefore(unlockedUntil)) return false;
    return true;
  }
}
