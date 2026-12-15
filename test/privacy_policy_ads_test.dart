import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:ayzit_app/l10n/app_localizations.dart';
import 'package:ayzit_app/screens/privacy_policy_screen.dart';
import 'package:ayzit_app/services/ad_service.dart';

Future<void> _pumpPolicy(WidgetTester tester, Locale locale) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const PrivacyPolicyScreen(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Privacy policy advertising section', () {
    testWidgets('English text explains ads and points to the Settings row', (
      tester,
    ) async {
      await _pumpPolicy(tester, const Locale('en'));
      expect(find.text('3. Advertising'), findsOneWidget);
      expect(find.textContaining('Google AdMob'), findsWidgets);
      expect(find.textContaining('never share your health'), findsOneWidget);
      final path =
          'Settings → Legal → ${AdService.privacyChoicesLabel(isEn: true)}';
      expect(find.textContaining(path), findsNWidgets(2));
      expect(
        find.textContaining('Last updated: December 2026'),
        findsOneWidget,
      );
      expect(find.textContaining('do NOT sell'), findsNothing);
    });

    testWidgets('Turkish text explains ads and points to the Settings row', (
      tester,
    ) async {
      await _pumpPolicy(tester, const Locale('tr'));
      expect(find.text('3. Reklamlar'), findsOneWidget);
      final path =
          'Ayarlar → Yasal → ${AdService.privacyChoicesLabel(isEn: false)}';
      expect(find.textContaining(path), findsNWidgets(2));
      expect(
        find.textContaining('asla reklamverenlerle paylaşılmaz'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Son güncelleme: Aralık 2026'),
        findsOneWidget,
      );
    });
  });

  group('AdService.privacyChoicesLabel', () {
    test('matches the Settings row text in both languages', () {
      expect(AdService.privacyChoicesLabel(isEn: true), 'Ad Privacy Choices');
      expect(
        AdService.privacyChoicesLabel(isEn: false),
        'Reklam Gizlilik Tercihleri',
      );
    });
  });

  group('AdService.debugSettingsFor', () {
    test('is always null in release builds', () {
      expect(
        AdService.debugSettingsFor(
          isRelease: true,
          geography: 'eea',
          deviceIds: 'abc',
        ),
        isNull,
      );
    });

    test('is null when no or an unknown geography is set', () {
      expect(
        AdService.debugSettingsFor(
          isRelease: false,
          geography: '',
          deviceIds: 'abc',
        ),
        isNull,
      );
      expect(
        AdService.debugSettingsFor(
          isRelease: false,
          geography: 'mars',
          deviceIds: 'abc',
        ),
        isNull,
      );
    });

    test('maps EEA and US and parses device ids', () {
      final eea = AdService.debugSettingsFor(
        isRelease: false,
        geography: ' EEA ',
        deviceIds: ' a1 , ,b2 ',
      );
      expect(eea?.debugGeography, DebugGeography.debugGeographyEea);
      expect(eea?.testIdentifiers, ['a1', 'b2']);

      final us = AdService.debugSettingsFor(
        isRelease: false,
        geography: 'us',
        deviceIds: '',
      );
      expect(us?.debugGeography, DebugGeography.debugGeographyRegulatedUsState);
      expect(us?.testIdentifiers, isEmpty);
    });
  });
}
