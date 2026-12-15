// =============================================
// screens/settings_screen.dart
// Sections:
//   • Genel Ayarlar — app mode (regl / hamile / hamile kalma)
//   • Bildirimler — FCM push toggles (stored on user doc)
//   • Tema — light / dark / system
//   • Döngü — average cycle & period length
//
// All sections are theme-aware (work in light + dark).
// =============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_background.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/theme_provider.dart';
import '../l10n/app_localizations.dart';
import '../models/app_user.dart';
import '../models/notification_prefs.dart';
import '../providers/auth_provider.dart';
import '../providers/cycle_provider.dart';
import '../providers/language_provider.dart';
import '../services/ad_service.dart';
import 'privacy_policy_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l10n.settingsTitle),
        ),
      body: ListView(
        children: const [
          _LanguageSection(),
          _GeneralSettingsSection(),
          _NotificationsSection(),
          _ThemeSection(),
          _CycleSettingsSection(),
          _LegalSection(),
          SizedBox(height: 32),
        ],
      ),
      ),
    );
  }
}

// ────────────────────────────────────────────
// Dil Seçimi
// ────────────────────────────────────────────
class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final langProvider = context.watch<LanguageProvider>();

    return _Section(
      title: l10n.languageSection,
      icon: Icons.language,
      children: [
        RadioGroup<String>(
          groupValue: langProvider.locale.languageCode,
          onChanged: (v) {
            if (v != null) langProvider.setLocale(v);
          },
          child: Column(
            children: [
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: 'tr',
                title: Text(l10n.languageTurkish),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: 'en',
                title: Text(l10n.languageEnglish),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────
// Genel Ayarlar
// ────────────────────────────────────────────
class _GeneralSettingsSection extends StatelessWidget {
  const _GeneralSettingsSection();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CycleProvider>();
    final l10n = AppLocalizations.of(context)!;
    final isEn = !l10n.isTurkish;

    return _Section(
      title: isEn ? 'General Settings' : 'Genel Ayarlar',
      icon: Icons.tune,
      children: [
        _subLabel(context, isEn ? 'App purpose' : 'Uygulama amacı'),
        _ModeCard(
          title: isEn ? 'Period Tracking' : 'Regl Takip',
          subtitle: isEn ? 'Track your menstrual cycle' : 'Adet döngünüzü takip edin',
          icon: Icons.water_drop_outlined,
          selected: provider.appMode == AppMode.reglTakip,
          onTap: () => provider.updateAppMode(AppMode.reglTakip),
        ),
        const SizedBox(height: 8),
        _ModeCard(
          title: isEn ? 'Pregnancy Tracking' : 'Hamile Takip',
          subtitle: isEn ? 'Track your pregnancy journey' : 'Hamilelik sürecinizi takip edin',
          icon: Icons.pregnant_woman_outlined,
          selected: provider.appMode == AppMode.hamileTakip,
          onTap: () async {
            provider.updateAppMode(AppMode.hamileTakip);
            final picked = await showDatePicker(
              context: context,
              initialDate: provider.pregnancyStartDate ??
                  DateTime.now().subtract(const Duration(days: 70)),
              firstDate: DateTime.now().subtract(const Duration(days: 280)),
              lastDate: DateTime.now(),
              helpText: isEn ? 'Select Last Menstrual Period (LMP)' : 'Son Adet Tarihinizi Seçin (LMP)',
              cancelText: isEn ? 'CANCEL' : 'İPTAL',
              confirmText: isEn ? 'OK' : 'TAMAM',
            );
            if (picked != null) {
              provider.updatePregnancyStartDate(picked);
            }
          },
        ),
        if (provider.appMode == AppMode.hamileTakip) ...[
          const SizedBox(height: 8),
          _LmpRow(),
        ],
        const SizedBox(height: 8),
        _ModeCard(
          title: isEn ? 'Trying to Conceive' : 'Hamile Kalma',
          subtitle: isEn ? 'Track your fertility windows' : 'Doğurganlık pencerelerinizi takip edin',
          icon: Icons.favorite_outline,
          selected: provider.appMode == AppMode.hamilleKalma,
          onTap: () => provider.updateAppMode(AppMode.hamilleKalma),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────
// Bildirimler (FCM)
// ────────────────────────────────────────────
class _NotificationsSection extends StatelessWidget {
  const _NotificationsSection();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.appUser;
    final prefs = user?.preferences.notifications ?? const NotificationPrefs();
    final l10n = AppLocalizations.of(context)!;
    final isEn = !l10n.isTurkish;

    Future<void> update(NotificationPrefs newPrefs) async {
      if (user == null) return;
      try {
        await auth.userService.updateNotificationPrefs(user.uid, newPrefs);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(isEn ? 'Could not save: $e' : 'Kaydedilemedi: $e')));
        }
      }
    }

    String intervalLabel(int minutes) {
      if (minutes < 60) return isEn ? '$minutes min' : '$minutes dakika';
      if (minutes == 60) return isEn ? '1 hr' : '1 saat';
      if (minutes % 60 == 0) return isEn ? '${minutes ~/ 60} hr' : '${minutes ~/ 60} saat';
      return isEn ? '${minutes ~/ 60}h ${minutes % 60}m' : '${minutes ~/ 60} sa ${minutes % 60} dk';
    }

    return _Section(
      title: isEn ? 'Notifications' : 'Bildirimler',
      icon: Icons.notifications_outlined,
      children: [
        // Yorum / beğeni bildirimleri: uygulama içindeki uyarı + Google Apps
        // Script'in gönderdiği telefon bildirimi (scripts/apps_script/).
        // Zil listesi bu ayardan bağımsız olarak her zaman tutulur.
        _SwitchRow(
          title: isEn ? 'Comments and likes on my posts' : 'Paylaşımıma yorum ya da beğeni gelince',
          subtitle: isEn ? 'Get notified when someone comments on or likes your post' : 'Paylaşımlarına yorum ya da beğeni geldiğinde bildirim al',
          value: prefs.commentOnPost,
          onChanged: (v) => update(prefs.copyWith(commentOnPost: v)),
        ),
        _SwitchRow(
          title: isEn ? 'Period started' : 'Regl başladı',
          subtitle: isEn ? 'Remind me when my period is due' : 'Regl günün geldiğinde hatırlat',
          value: prefs.periodStart,
          onChanged: (v) => update(prefs.copyWith(periodStart: v)),
        ),
        _SwitchRow(
          title: isEn ? 'Period ended' : 'Regl bitti',
          subtitle: isEn ? 'Remind me on the last day of my period' : 'Regl bitiş günü hatırlat',
          value: prefs.periodEnd,
          onChanged: (v) => update(prefs.copyWith(periodEnd: v)),
        ),
        _SwitchRow(
          title: isEn ? 'Exercise reminder' : 'Egzersiz hatırlatıcısı',
          subtitle: isEn ? 'Regular exercise time reminder' : 'Düzenli egzersiz zamanı hatırlatıcısı',
          value: prefs.exerciseReminder,
          onChanged: (v) => update(prefs.copyWith(exerciseReminder: v)),
        ),
        if (prefs.exerciseReminder) ...[
          const SizedBox(height: 8),
          _subLabel(context, isEn ? 'Remind every ${prefs.exerciseReminderIntervalDays} day(s)' : 'Her ${prefs.exerciseReminderIntervalDays} günde bir hatırlat'),
          _SliderTile(
            value: prefs.exerciseReminderIntervalDays.toDouble(),
            min: 1,
            max: 7,
            divisions: 6,
            label: isEn ? '${prefs.exerciseReminderIntervalDays}d' : '${prefs.exerciseReminderIntervalDays} gün',
            onChanged: (v) => update(prefs.copyWith(exerciseReminderIntervalDays: v.round())),
          ),
        ],
        const Divider(height: 24),
        _SwitchRow(
          title: isEn ? 'Water reminder' : 'Su içme hatırlatıcısı',
          subtitle: isEn ? 'Drink water regularly' : 'Düzenli aralıklarla su iç',
          value: prefs.waterReminder,
          onChanged: (v) => update(prefs.copyWith(waterReminder: v)),
        ),
        if (prefs.waterReminder) ...[
          const SizedBox(height: 8),
          _subLabel(context, isEn ? 'Reminder frequency: ${intervalLabel(prefs.waterReminderIntervalMinutes)}' : 'Hatırlatma sıklığı: ${intervalLabel(prefs.waterReminderIntervalMinutes)}'),
          _SliderTile(
            value: prefs.waterReminderIntervalMinutes.toDouble(),
            min: 15,
            max: 240,
            divisions: 15,
            label: intervalLabel(prefs.waterReminderIntervalMinutes),
            onChanged: (v) => update(prefs.copyWith(waterReminderIntervalMinutes: v.round())),
          ),
        ],
      ],
    );
  }
}

// ────────────────────────────────────────────
// Tema
// ────────────────────────────────────────────
class _ThemeSection extends StatelessWidget {
  const _ThemeSection();

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final auth = context.watch<AuthProvider>();
    final user = auth.appUser;
    final current =
        user?.preferences.themeMode ?? themeProvider.mode;

    Future<void> setMode(AppThemeMode mode) async {
      themeProvider.setMode(mode);
      if (user != null) {
        try {
          await auth.userService.updateThemeMode(user.uid, mode);
        } catch (_) {}
      }
    }

    final isEn = !AppLocalizations.of(context)!.isTurkish;
    return _Section(
      title: isEn ? 'Theme' : 'Tema',
      icon: Icons.palette_outlined,
      children: [
        RadioGroup<AppThemeMode>(
          groupValue: current,
          onChanged: (v) {
            if (v != null) setMode(v);
          },
          child: Column(
            children: [
              RadioListTile<AppThemeMode>(
                contentPadding: EdgeInsets.zero,
                value: AppThemeMode.system,
                title: Text(isEn ? 'Follow system' : 'Sistemi takip et'),
              ),
              RadioListTile<AppThemeMode>(
                contentPadding: EdgeInsets.zero,
                value: AppThemeMode.light,
                title: Text(isEn ? 'Light' : 'Açık'),
              ),
              RadioListTile<AppThemeMode>(
                contentPadding: EdgeInsets.zero,
                value: AppThemeMode.dark,
                title: Text(isEn ? 'Dark' : 'Koyu'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────
// Döngü Ayarları
// ────────────────────────────────────────────
class _CycleSettingsSection extends StatelessWidget {
  const _CycleSettingsSection();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CycleProvider>();
    final isEn = !AppLocalizations.of(context)!.isTurkish;

    return _Section(
      title: isEn ? 'Cycle' : 'Döngü',
      icon: Icons.loop,
      children: [
        _subLabel(context, isEn ? 'Average cycle length' : 'Ortalama döngü uzunluğu'),
        _SliderTile(
          value: provider.cycleLength.toDouble(),
          min: 21,
          max: 40,
          divisions: 19,
          label: isEn ? '${provider.cycleLength}d' : '${provider.cycleLength} gün',
          onChanged: (v) => provider.updateCycleLength(v.round()),
        ),
        const SizedBox(height: 16),
        _subLabel(context, isEn ? 'Period duration' : 'Regl süresi'),
        _SliderTile(
          value: provider.periodLength.toDouble(),
          min: 2,
          max: 10,
          divisions: 8,
          label: isEn ? '${provider.periodLength}d' : '${provider.periodLength} gün',
          onChanged: (v) => provider.updatePeriodLength(v.round()),
        ),
        const SizedBox(height: 8),
        Text(
          isEn
              ? 'Upcoming periods and fertile days are predicted with these values. The period days you mark are shown on the calendar exactly as you entered them.'
              : 'Sonraki regl ve doğurganlık günleri bu değerlere göre tahmin edilir. İşaretlediğin regl günleri takvimde girdiğin gibi gösterilir.',
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────
// Shared widgets
// ────────────────────────────────────────────
Widget _subLabel(BuildContext context, String text) {
  return Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        color: Theme.of(context)
            .colorScheme
            .onSurface
            .withValues(alpha: 0.6),
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _Section({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.08),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

class _LmpRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CycleProvider>();
    final lmp = provider.pregnancyStartDate;
    final isEn = !AppLocalizations.of(context)!.isTurkish;
    final label = lmp != null
        ? (isEn
            ? 'Last period: ${lmp.day}/${lmp.month}/${lmp.year}  •  Week ${provider.pregnancyWeek}'
            : 'Son adet tarihi: ${lmp.day}/${lmp.month}/${lmp.year}  •  ${provider.pregnancyWeek}. hafta')
        : (isEn ? 'Last period date not entered' : 'Son adet tarihi girilmedi');

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: lmp ?? DateTime.now().subtract(const Duration(days: 70)),
          firstDate: DateTime.now().subtract(const Duration(days: 280)),
          lastDate: DateTime.now(),
          helpText: isEn ? 'Select Last Menstrual Period (LMP)' : 'Son Adet Tarihinizi Seçin (LMP)',
          cancelText: isEn ? 'CANCEL' : 'İPTAL',
          confirmText: isEn ? 'OK' : 'TAMAM',
        );
        if (picked != null) provider.updatePregnancyStartDate(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3EFFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 18, color: Color(0xFF7C3AED)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF7C3AED),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF7C3AED)),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? primary.withValues(alpha: isDark ? 0.15 : 0.08)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? primary
                : Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.15),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 22,
                color: selected
                    ? primary
                    : Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? primary
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, color: primary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}


class _SliderTile extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String label;
  final ValueChanged<double> onChanged;

  const _SliderTile({
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 56,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────
// Yasal / Legal
// ────────────────────────────────────────────

class _LegalSection extends StatelessWidget {
  const _LegalSection();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isEn = !l10n.isTurkish;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text(
            isEn ? 'Legal' : 'Yasal',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: cs.onSurface.withValues(alpha: 0.45),
              letterSpacing: 0.6,
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.shield_outlined, size: 22),
          title: Text(
            isEn ? 'Privacy Policy' : 'Gizlilik Politikası',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
          ),
        ),
        const Divider(indent: 16, endIndent: 16, height: 1),
        ListTile(
          leading: const Icon(Icons.description_outlined, size: 22),
          title: Text(
            isEn ? 'Terms of Use' : 'Kullanım Koşulları',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) => const PrivacyPolicyScreen(showTerms: true)),
          ),
        ),
        // Shown only where the law requires a way to change ad consent.
        // Re-checked once consent setup finishes, so the row also appears
        // when Settings was opened before the consent status was known.
        ValueListenableBuilder<bool>(
          valueListenable: AdService.instance.finished,
          builder: (context, _, _) => FutureBuilder<bool>(
            future: AdService.instance.privacyOptionsRequired(),
            builder: (context, snapshot) {
              if (snapshot.data != true) return const SizedBox.shrink();
              return Column(
                children: [
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    leading: const Icon(Icons.ads_click_outlined, size: 22),
                    title: Text(
                      AdService.privacyChoicesLabel(isEn: isEn),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: AdService.instance.showPrivacyOptions,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
