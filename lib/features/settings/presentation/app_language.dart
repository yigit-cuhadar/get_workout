import 'package:flutter/widgets.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../domain/user_settings.dart';
import 'settings_cubit.dart';

/// The locale `MaterialApp` is given for [language]; null when automatic,
/// so it picks from the phone's languages itself.
Locale? appLocale(AppLanguage language) =>
    chosenLocale(language.code, AppLocalizations.supportedLocales);

/// The app's language when automatic: the phone's first language the app
/// has, else English (the first supported), the way `MaterialApp` picks it.
Locale devicePickedLocale() => phoneLocale(AppLocalizations.supportedLocales);

/// The app's strings in [language], for text made outside any widget
/// (notifications); widgets use `AppLocalizations.of`.
AppLocalizations localizationsIn(AppLanguage language) =>
    lookupAppLocalizations(
      resolvedLocale(language.code, AppLocalizations.supportedLocales),
    );

/// The app's strings in its language as [settings] stand now.
AppLocalizations currentLocalizations(SettingsCubit settings) =>
    localizationsIn(settings.state.settings.language);

/// [language]'s name in itself, never translated; for automatic, the
/// language it gives on a phone whose languages give [devicePicked].
String languageOwnName(AppLanguage language, Locale devicePicked) =>
    switch (language) {
      AppLanguage.automatic => languageOwnName(
        AppLanguage.values.firstWhere(
          (other) => other.code == devicePicked.languageCode,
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
    };
