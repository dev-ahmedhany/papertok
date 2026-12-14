import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_localizations.dart';
import 'app_localizations_en.dart';

export 'app_localizations.dart';

/// The ten UI languages (owner decision), each with its name in its own script. The same list as
/// `backend/i18n.py`; the names are never translated.
const Map<String, String> appLanguages = {
  'en': 'English',
  'es': 'Español',
  'fr': 'Français',
  'pt': 'Português',
  'it': 'Italiano',
  'de': 'Deutsch',
  'hi': 'हिन्दी',
  'ja': '日本語',
  'zh': '中文',
  'ar': 'العربية',
};

/// The device's preferred locales -> the UI locale: the first one whose language we have wins
/// (pt-PT and pt-BR -> pt; zh-Hant -> zh, Simplified, for now); none of ours -> English.
Locale resolveAppLocale(Iterable<Locale>? preferred) {
  for (final l in preferred ?? const <Locale>[]) {
    if (appLanguages.containsKey(l.languageCode)) return Locale(l.languageCode);
  }
  return const Locale('en');
}

/// The language picked in the You sheet; null = follow the device. Stored on this device only.
class LanguageController extends ValueNotifier<String?> {
  LanguageController() : super(null);

  static const prefsKey = 'ui_language';

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final code = p.getString(prefsKey);
      value = appLanguages.containsKey(code) ? code : null;
    } catch (_) {
      value = null; // no storage: follow the device
    }
  }

  Future<void> select(String code) async {
    if (!appLanguages.containsKey(code)) return;
    value = code; // applied at once
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(prefsKey, code);
    } catch (_) {}
  }
}

/// The app's one language setting (read by MaterialApp, changed by the You sheet).
final LanguageController appLanguage = LanguageController();

final AppLocalizations _english = AppLocalizationsEn();

extension L10nContext on BuildContext {
  /// The UI strings. English when no localizations are installed (a widget pumped on its own).
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _english;

  /// The UI language code ('en', 'ar', ...): what the API gets as `lang=`.
  String get langCode {
    final code = Localizations.maybeLocaleOf(this)?.languageCode;
    return appLanguages.containsKey(code) ? code! : 'en';
  }
}

/// A topic chip's name: ours for the known tracks, else what the server called it.
String trackTitle(AppLocalizations l, String id, [String? fallback]) =>
    switch (id) {
      'ai' => l.trackAi,
      'security' => l.trackSecurity,
      'cloud' => l.trackCloud,
      'apps' => l.trackApps,
      'robotics' => l.trackRobotics,
      'science' => l.trackScience,
      _ => fallback ?? id,
    };

/// An arXiv archive's name: ours for the known archives, else what the server called it.
String archiveTitle(AppLocalizations l, String id, [String? fallback]) =>
    switch (id) {
      'cs' => l.archiveCs,
      'math' => l.archiveMath,
      'physics' => l.archivePhysics,
      'q-bio' => l.archiveQBio,
      'q-fin' => l.archiveQFin,
      'stat' => l.archiveStat,
      'eess' => l.archiveEess,
      'econ' => l.archiveEcon,
      _ => fallback ?? id,
    };

/// The tap and arrow-key direction of the reel: in a right-to-left language "next" is on the left,
/// like the progress bars (which fill from the right).
bool isRtl(BuildContext context) =>
    Directionality.maybeOf(context) == TextDirection.rtl;

/// The writing direction of text in [lang] (a reel's title is in the reel's language).
TextDirection directionOfLanguage(String lang) =>
    lang == 'ar' ? TextDirection.rtl : TextDirection.ltr;

/// Text in another language than the UI (an English title in the Arabic UI): laid out in its own
/// direction (its punctuation stays at its end) but aligned to the UI's start side.
TextAlign uiStartAlign(BuildContext context) =>
    isRtl(context) ? TextAlign.right : TextAlign.left;
