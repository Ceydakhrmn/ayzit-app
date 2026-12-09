// =============================================
// widgets/unlock_sheet.dart
// Bottom sheet shown when a free user reaches content that needs a video
// (locked exercises, articles, growing the garden tree). Two choices:
//   1. Watch a short rewarded video.
//   2. Go to the Ayzit Pro paywall for unlimited access.
// While the video is not ready the button is disabled with a short note,
// so the user is never left waiting on a dead button.
// =============================================

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import '../screens/paywall_screen.dart';
import '../services/ad_service.dart';
import '../services/exercise_unlock_service.dart';
import '../services/rewarded_ad_service.dart';

/// Fires when anything that decides a video lock changes (Pro status, ad
/// availability, a new unlock).
final Listenable videoGateChanges = Listenable.merge([
  AdService.instance.changes,
  ExerciseUnlockService.instance.unlocks,
]);

/// Whether content behind [key] needs a video right now. Pass a null key
/// for actions that need a video every time (no lasting unlock).
bool needsVideo(String? key) => ExerciseUnlockService.needsVideo(
      isPremium: AdService.instance.userIsPremium.value,
      videosAvailable: RewardedAdService.instance.available,
      unlockedUntil: key == null
          ? null
          : ExerciseUnlockService.instance.unlockedUntil(key),
      now: DateTime.now(),
    );

/// Exercise lock: a video opens this one exercise for 24 hours.
/// Returns true if it was unlocked.
Future<bool> showUnlockSheet(
  BuildContext context, {
  required String exerciseKey,
  required String exerciseName,
}) async {
  final isTr = AppLocalizations.of(context)!.isTurkish;
  final earned = await showVideoGateSheet(
    context,
    title: exerciseName,
    message: isTr
        ? 'Bu egzersiz kilitli. Kısa bir video izleyerek 24 saat boyunca ücretsiz açabilirsin.'
        : 'This exercise is locked. Watch a short video to unlock it for free for 24 hours.',
    successMessage: isTr
        ? '$exerciseName 24 saat boyunca açık 🎉'
        : '$exerciseName is unlocked for 24 hours 🎉',
  );
  if (earned) {
    await ExerciseUnlockService.instance.unlockAfterVideo(exerciseKey);
  }
  return earned;
}

/// Opens an article, asking for a video first if it is locked. A video
/// keeps the article [key] open for 24 hours.
Future<void> openWithVideo(
  BuildContext context, {
  required String key,
  required String title,
  required VoidCallback open,
}) async {
  await ExerciseUnlockService.instance.load();
  if (!context.mounted) return;
  if (!needsVideo(key)) {
    open();
    return;
  }
  final isTr = AppLocalizations.of(context)!.isTurkish;
  final earned = await showVideoGateSheet(
    context,
    title: title,
    message: isTr
        ? 'Bu yazıyı okumak için kısa bir video izle. Sonra 24 saat boyunca istediğin kadar okuyabilirsin.'
        : 'Watch a short video to read this article. It then stays open for 24 hours.',
  );
  if (!earned) return;
  await ExerciseUnlockService.instance.unlockAfterVideo(key);
  if (context.mounted) open();
}

/// Bottom sheet offering a rewarded video or Ayzit Pro. Returns true only
/// if the user watched the video to the end.
Future<bool> showVideoGateSheet(
  BuildContext context, {
  required String title,
  required String message,
  String? watchLabel,
  String? successMessage,
}) async {
  RewardedAdService.instance.load();
  final earned = await showModalBottomSheet<bool>(
    context: context,
    useSafeArea: true,
    useRootNavigator: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _UnlockSheet(
      title: title,
      message: message,
      watchLabel: watchLabel,
      successMessage: successMessage,
    ),
  );
  return earned == true;
}

class _UnlockSheet extends StatefulWidget {
  const _UnlockSheet({
    required this.title,
    required this.message,
    this.watchLabel,
    this.successMessage,
  });

  final String title;
  final String message;
  final String? watchLabel;
  final String? successMessage;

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
    if (!mounted) return;
    setState(() => _watching = false);
    if (earned) {
      Navigator.of(context).pop(true);
      final success = widget.successMessage;
      if (success != null) {
        messenger.showSnackBar(SnackBar(content: Text(success)));
      }
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(isTr
            ? 'Devam etmek için videoyu sonuna kadar izlemelisin.'
            : 'Watch the video to the end to continue.'),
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
            widget.title,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            widget.message,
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
                            ? (widget.watchLabel ??
                                (isTr
                                    ? 'Kısa Video İzle ve Aç'
                                    : 'Watch a Short Video to Unlock'))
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
