// =============================================
// widgets/unlock_sheet.dart
// Bottom sheet shown when a free user taps locked content. Two choices:
//   1. Watch a short rewarded video → this exercise unlocked for 24 hours.
//   2. Go to the Ayzit Pro paywall for unlimited access.
// While the video is not ready the button is disabled with a short note,
// so the user is never left waiting on a dead button.
// =============================================

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import '../screens/paywall_screen.dart';
import '../services/exercise_unlock_service.dart';
import '../services/rewarded_ad_service.dart';

/// Returns true if the exercise was unlocked by a video.
Future<bool> showUnlockSheet(
  BuildContext context, {
  required String exerciseKey,
  required String exerciseName,
}) async {
  RewardedAdService.instance.load();
  final unlocked = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) =>
        _UnlockSheet(exerciseKey: exerciseKey, exerciseName: exerciseName),
  );
  return unlocked == true;
}

class _UnlockSheet extends StatefulWidget {
  const _UnlockSheet({required this.exerciseKey, required this.exerciseName});

  final String exerciseKey;
  final String exerciseName;

  @override
  State<_UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends State<_UnlockSheet> {
  bool _slow = false;
  bool _watching = false;
  Timer? _slowTimer;

  @override
  void initState() {
    super.initState();
    // If the video is still not ready after a few seconds, say why.
    _slowTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  Future<void> _watch() async {
    final isTr = AppLocalizations.of(context)!.isTurkish;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _watching = true);
    final earned = await RewardedAdService.instance.show();
    if (earned) {
      await ExerciseUnlockService.instance
          .unlockAfterVideo(widget.exerciseKey);
    }
    if (!mounted) return;
    setState(() => _watching = false);
    if (earned) {
      Navigator.of(context).pop(true);
      messenger.showSnackBar(SnackBar(
        content: Text(isTr
            ? '${widget.exerciseName} 24 saat boyunca açık 🎉'
            : '${widget.exerciseName} is unlocked for 24 hours 🎉'),
      ));
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(isTr
            ? 'Egzersizin açılması için videoyu sonuna kadar izlemelisin.'
            : 'Watch the video to the end to unlock the exercise.'),
      ));
    }
  }

  void _openPro() {
    final nav = Navigator.of(context);
    nav.pop(false);
    nav.push(MaterialPageRoute(builder: (_) => const PaywallScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final isTr = AppLocalizations.of(context)!.isTurkish;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.65);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: muted.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.lock_open_rounded,
                color: AppColors.primary, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            widget.exerciseName,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isTr
                ? 'Bu egzersiz kilitli. Kısa bir video izleyerek 24 saat boyunca ücretsiz açabilirsin.'
                : 'This exercise is locked. Watch a short video to unlock it for free for 24 hours.',
            style: TextStyle(color: muted, height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ValueListenableBuilder<bool>(
            valueListenable: RewardedAdService.instance.loaded,
            builder: (context, ready, _) {
              final enabled = ready && !_watching;
              return Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: enabled ? _watch : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      icon: enabled
                          ? const Icon(Icons.play_circle_fill_rounded)
                          : const SizedBox(
                              width: 18,
                              height: 18,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            ),
                      label: Text(
                        enabled
                            ? (isTr
                                ? 'Kısa Video İzle ve Aç'
                                : 'Watch a Short Video to Unlock')
                            : (isTr
                                ? 'Video hazırlanıyor…'
                                : 'Preparing video…'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (!ready && _slow) ...[
                    const SizedBox(height: 8),
                    Text(
                      isTr
                          ? 'Video şu an yüklenemedi. İnternet bağlantını kontrol edip biraz sonra tekrar dene.'
                          : 'The video could not be loaded right now. Check your internet connection and try again shortly.',
                      style: TextStyle(color: muted, fontSize: 12.5),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _watching ? null : _openPro,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              icon: const Icon(Icons.workspace_premium_rounded),
              label: Text(
                isTr
                    ? 'Ayzit Pro ile Sınırsız Eriş'
                    : 'Unlimited Access with Ayzit Pro',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
