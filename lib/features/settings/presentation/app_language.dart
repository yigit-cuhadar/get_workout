import 'package:flutter/widgets.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/user_settings.dart';
import 'settings_cubit.dart';

/// The locales the app runs in: gen_l10n's without bare `zh`, which exists
/// only because gen_l10n requires it beside `zh_Hans` and `zh_TW`.
final List<Locale> appLocales = [
  for (final locale in AppLocalizations.supportedLocales)
    if (locale != const Locale('zh')) locale,
];

/// Simplified Chinese, code `zh-Hans`.
const _simplifiedChinese = Locale.fromSubtags(
  languageCode: 'zh',
  scriptCode: 'Hans',
);

/// Traditional Chinese, code `zh-Hant`, runs as `zh_TW`, so intl's dates and
/// Material's own texts are Traditional too.
const _traditionalChinese = Locale('zh', 'TW');

/// The locale of the app language [code].
Locale _localeOf(String code) => switch (code) {
  'zh-Hans' => _simplifiedChinese,
  'zh-Hant' => _traditionalChinese,
  _ => Locale(code),
};

/// The app's code ([AppLanguage.code]) of [locale]'s language, as content
/// texts, the generator and the announcement topics know it.
String languageCodeOf(Locale locale) => locale.languageCode != 'zh'
    ? locale.languageCode
    : locale.scriptCode == 'Hans'
    ? 'zh-Hans'
    : 'zh-Hant';

extension AppLanguageCode on BuildContext {
  /// The app's code ([AppLanguage.code]) of the language on screen.
  String get appLanguageCode => languageCodeOf(Localizations.localeOf(this));
}

/// The locale `MaterialApp` is given for [language], resolved among
/// [appLocales] as `MaterialApp` resolves it; null when automatic, so it
/// picks from the phone's languages itself ([resolvePhoneLocale]).
Locale? appLocale(AppLanguage language) => switch (language.code) {
  final code? => basicLocaleListResolution([_localeOf(code)], appLocales),
  null => null,
};

/// The app's locale for the phone's [languages], in its order: the first
/// the app has, else English. A Chinese one is Simplified or Traditional by
/// its script, or by its region when it names none (Taiwan, Hong Kong and
/// Macau write Traditional). `MaterialApp` resolves with it too.
Locale resolvePhoneLocale(List<Locale>? languages) =>
    basicLocaleListResolution([
      for (final locale in languages ?? const <Locale>[])
        if (locale.languageCode != 'zh')
          locale
        else if (locale.scriptCode == 'Hant' ||
            (locale.scriptCode == null &&
                const {'TW', 'HK', 'MO'}.contains(locale.countryCode)))
          _traditionalChinese
        else
          _simplifiedChinese,
    ], appLocales);

/// The app's language when automatic: the phone's first language the app
/// has, else English, the way `MaterialApp` picks it.
Locale devicePickedLocale() =>
    resolvePhoneLocale(WidgetsBinding.instance.platformDispatcher.locales);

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
      AppLanguage.chineseSimplified => '简体中文',
      AppLanguage.russian => 'Русский',
      AppLanguage.catalan => 'Català',
      AppLanguage.croatian => 'Hrvatski',
      AppLanguage.slovak => 'Slovenčina',
      AppLanguage.greek => 'Ελληνικά',
      AppLanguage.finnish => 'Suomi',
      AppLanguage.hindi => 'हिन्दी',
      AppLanguage.malay => 'Bahasa Melayu',
    };
