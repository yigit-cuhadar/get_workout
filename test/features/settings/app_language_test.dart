import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/app_language.dart';
import 'package:get_workout/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
  tearDown(dispatcher.clearLocalesTestValue);

  test('automatic leaves the choice to the phone; a chosen one is set', () {
    expect(appLocale(AppLanguage.automatic), isNull);
    expect(appLocale(AppLanguage.english), const Locale('en'));
    expect(appLocale(AppLanguage.turkish), const Locale('tr'));
    expect(appLocale(AppLanguage.korean), const Locale('ko'));
  });

  test('every language has its strings', () {
    expect(
      {for (final language in AppLanguage.values) ?language.code},
      {
        for (final locale in AppLocalizations.supportedLocales)
          locale.languageCode,
      },
    );
  });

  test('automatic is the phone\'s first language the app has', () {
    dispatcher.localesTestValue = const [
      Locale('ru', 'RU'),
      Locale('tr', 'TR'),
      Locale('en', 'US'),
    ];
    expect(devicePickedLocale(), const Locale('tr'));
    expect(localizationsIn(AppLanguage.automatic).localeName, 'tr');
    expect(localizationsIn(AppLanguage.english).localeName, 'en');
  });

  test('a regional phone language gets the app\'s language', () {
    dispatcher.localesTestValue = const [Locale('pt', 'PT')];
    expect(localizationsIn(AppLanguage.automatic).localeName, 'pt');
  });

  test('a phone in none of the app\'s languages gets English', () {
    dispatcher.localesTestValue = const [Locale('ru', 'RU')];
    expect(devicePickedLocale(), const Locale('en'));
    expect(localizationsIn(AppLanguage.automatic).localeName, 'en');
    expect(localizationsIn(AppLanguage.turkish).localeName, 'tr');
  });

  test('each language is named in itself; automatic as the one it gives', () {
    for (final picked in [const Locale('en'), const Locale('tr')]) {
      expect(languageOwnName(AppLanguage.english, picked), 'English');
      expect(languageOwnName(AppLanguage.turkish, picked), 'Türkçe');
      expect(languageOwnName(AppLanguage.german, picked), 'Deutsch');
      expect(languageOwnName(AppLanguage.japanese, picked), '日本語');
    }
    expect(
      languageOwnName(AppLanguage.automatic, const Locale('tr')),
      'Türkçe',
    );
    expect(
      languageOwnName(AppLanguage.automatic, const Locale('es')),
      'Español',
    );
    expect(
      languageOwnName(AppLanguage.automatic, const Locale('en')),
      'English',
    );
  });
}
