import 'package:flutter/widgets.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/user_settings.dart';
import 'settings_cubit.dart';

/// The locales the app runs in: gen_l10n's without bare `zh`, which exists
/// only because gen_l10n requires it beside `zh_TW`. So every Chinese phone,
/// Hong Kong's and mainland's too, gets Traditional Chinese.
final List<Locale> appLocales = [
  for (final locale in AppLocalizations.supportedLocales)
    if (locale != const Locale('zh')) locale,
];

/// The locale of the app language [code]: Traditional Chinese runs as
/// `zh_TW`, so intl's dates and Material's own texts are Traditional too.
Locale _localeOf(String code) =>
    code == 'zh-Hant' ? const Locale('zh', 'TW') : Locale(code);

/// The app's code ([AppLanguage.code]) of [locale]'s language, as content
/// texts, the generator and the announcement topics know it.
String languageCodeOf(Locale locale) =>
    locale.languageCode == 'zh' ? 'zh-Hant' : locale.languageCode;

extension AppLanguageCode on BuildContext {
  /// The app's code ([AppLanguage.code]) of the language on screen.
  String get appLanguageCode => languageCodeOf(Localizations.localeOf(this));
}

/// The locale `MaterialApp` is given for [language], resolved among
/// [appLocales] as `MaterialApp` resolves it; null when automatic, so it
/// picks from the phone's languages itself.
Locale? appLocale(AppLanguage language) => switch (language.code) {
  final code? => basicLocaleListResolution([_localeOf(code)], appLocales),
  null => null,
};

/// The app's language when automatic: the phone's first language the app
/// has, else English (the first supported), the way `MaterialApp` picks it.
Locale devicePickedLocale() => phoneLocale(appLocales);

/// The app's strings in [language], for text made outside any widget
/// (notifications); widgets use `AppLocalizations.of`.
AppLocalizations localizationsIn(AppLanguage language) =>
    lookupAppLocalizations(appLocale(language) ?? devicePickedLocale());

/// The app's strings in its language as [settings] stand now.
AppLocalizations currentLocalizations(SettingsCubit settings) =>
    localizationsIn(settings.state.settings.language);

/// The app's code ([AppLanguage.code]) of [language], automatic resolved to
/// the language it gives now.
String languageCodeIn(AppLanguage language) =>
    language.code ?? languageCodeOf(devicePickedLocale());

/// [language]'s name in itself, never translated; for automatic, the
/// language it gives on a phone whose languages give [devicePicked].
String languageOwnName(AppLanguage language, Locale devicePicked) =>
    switch (language) {
      AppLanguage.automatic => languageOwnName(
        AppLanguage.values.firstWhere(
          (other) => other.code == languageCodeOf(devicePicked),
          orElse: () => AppLanguage.english,
        ),
        devicePicked,
      ),
      AppLanguage.english => 'English',
      AppLanguage.turkish => 'Türkçe',
      AppLanguage.spanish => 'Español',
      AppLanguage.german => 'Deutsch',
      AppLanguage.french => 'Français',
      AppLanguage.portuguese => 'Português',
      AppLanguage.italian => 'Italiano',
      AppLanguage.japanese => '日本語',
      AppLanguage.korean => '한국어',
      AppLanguage.chineseTraditional => '繁體中文',
      AppLanguage.polish => 'Polski',
      AppLanguage.dutch => 'Nederlands',
      AppLanguage.arabic => 'العربية',
      AppLanguage.hebrew => 'עברית',
      AppLanguage.indonesian => 'Bahasa Indonesia',
      AppLanguage.vietnamese => 'Tiếng Việt',
      AppLanguage.thai => 'ไทย',
      AppLanguage.swedish => 'Svenska',
      AppLanguage.danish => 'Dansk',
      AppLanguage.norwegian => 'Norsk bokmål',
      AppLanguage.czech => 'Čeština',
      AppLanguage.romanian => 'Română',
      AppLanguage.ukrainian => 'Українська',
      AppLanguage.hungarian => 'Magyar',
    };
