// =============================================
// services/ad_service.dart
// AdMob setup: consent (UMP) first, then the Mobile Ads SDK.
//
// Runs after the main screen is visible, never before runApp: a slow
// consent request must not keep users on a blank screen. Every step is
// best-effort; if anything fails the app simply shows no ads.
//
// Health data is never passed to the ad SDK (no keywords, no content URLs).
// =============================================

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  AdService._();
  static final AdService instance = AdService._();

  /// Becomes true once ads may be requested (consent gathered + SDK ready).
  final ValueNotifier<bool> ready = ValueNotifier<bool>(false);

  /// True once setup has finished, whether or not ads became available.
  final ValueNotifier<bool> finished = ValueNotifier<bool>(false);

  /// Whether the signed-in user has Ayzit Pro. Null until known; ads are
  /// neither loaded nor shown unless this is false.
  final ValueNotifier<bool?> userIsPremium = ValueNotifier<bool?>(null);

  /// Fires whenever anything that decides ad eligibility changes.
  late final Listenable changes =
      Listenable.merge([ready, finished, userIsPremium]);

  /// Ads may be loaded and shown for the current user right now.
  bool get canShowAds => ready.value && userIsPremium.value == false;

  /// Setup is done but this device/user cannot get ads (no consent, SDK
  /// failure, unsupported platform). Features that depend on an ad, such
  /// as unlocking content with a video, should then not be locked.
  bool get adsUnavailable => finished.value && !ready.value;

  Future<void>? _initFuture;

  static bool get _supported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Name of the Settings row that reopens the consent form. The privacy
  /// policy points users to this exact label, so both read it from here.
  static String privacyChoicesLabel({required bool isEn}) =>
      isEn ? 'Ad Privacy Choices' : 'Reklam Gizlilik Tercihleri';

  // Debug-only way to see the consent forms of another region, e.g.
  // flutter run --dart-define=UMP_DEBUG_GEOGRAPHY=eea \
  //   --dart-define=UMP_TEST_DEVICE_IDS=<hashed id from logcat>
  static const _debugGeography = String.fromEnvironment('UMP_DEBUG_GEOGRAPHY');
  static const _debugDeviceIds = String.fromEnvironment('UMP_TEST_DEVICE_IDS');

  /// Consent debug settings for the given build flags; always null in
  /// release builds or when no known geography is set.
  @visibleForTesting
  static ConsentDebugSettings? debugSettingsFor({
    required bool isRelease,
    required String geography,
    required String deviceIds,
  }) {
    if (isRelease) return null;
    final geo = switch (geography.trim().toLowerCase()) {
      'eea' => DebugGeography.debugGeographyEea,
      'us' => DebugGeography.debugGeographyRegulatedUsState,
      'other' => DebugGeography.debugGeographyOther,
      _ => null,
    };
    if (geo == null) return null;
    final ids = deviceIds
        .split(',')
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList();
    return ConsentDebugSettings(debugGeography: geo, testIdentifiers: ids);
  }

  /// Safe to call many times; the work runs once.
  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    try {
      if (!_supported) return;
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      ready.value = true;
    } catch (e) {
      debugPrint('AdService.init failed: $e');
    } finally {
      finished.value = true;
    }
  }

  /// Asks for consent where the law requires it (e.g. EEA/UK). Completes
  /// even on errors or if the form never answers.
  Future<void> _gatherConsent() async {
    final done = Completer<void>();
    void finish([Object? error]) {
      if (error != null) debugPrint('AdService consent: $error');
      if (!done.isCompleted) done.complete();
    }

    final debugSettings = debugSettingsFor(
      isRelease: kReleaseMode,
      geography: _debugGeography,
      deviceIds: _debugDeviceIds,
    );
    // A debug region only takes effect on a fresh consent state, so test
    // builds that set one start from scratch on every launch.
    if (debugSettings != null) await ConsentInformation.instance.reset();

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(consentDebugSettings: debugSettings),
      () async {
        if (debugSettings != null) {
          final info = ConsentInformation.instance;
          debugPrint('AdService debug: status=${await info.getConsentStatus()} '
              'formAvailable=${await info.isConsentFormAvailable()} '
              'privacyOptions=${await info.getPrivacyOptionsRequirementStatus()}');
        }
        ConsentForm.loadAndShowConsentFormIfRequired(
          (formError) => finish(formError?.message),
        );
      },
      (error) => finish(error.message),
    );
    return done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  /// Whether Settings must offer a way to change the ad consent choice.
  Future<bool> privacyOptionsRequired() async {
    if (!_supported) return false;
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  /// Opens the consent form again so the user can change their choice.
  Future<void> showPrivacyOptions() async {
    if (!_supported) return;
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) {
          debugPrint('AdService privacy form: ${error.message}');
        }
      });
    } catch (e) {
      debugPrint('AdService.showPrivacyOptions failed: $e');
    }
  }
}
