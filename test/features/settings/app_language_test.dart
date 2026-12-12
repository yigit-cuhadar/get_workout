import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/app_language.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dispatcher = TestWidgetsFlutterBinding.instance.platformDispatcher;
  tearDown(dispatcher.clearLocalesTestValue);

  test('automatic leaves the choice to the phone; a chosen one is set', () {
    expect(appLocale(AppLanguage.automatic), isNull);
    expect(appLocale(AppLanguage.english), const Locale('en'));
    expect(appLocale(AppLanguage.turkish), const Locale('tr'));
    expect(appLocale(AppLanguage.korean), const Locale('ko'));
    expect(appLocale(AppLanguage.hebrew), const Locale('he'));
    expect(appLocale(AppLanguage.chineseTraditional), const Locale('zh', 'TW'));
  });

  test('every language has its strings', () {
    expect(
      {for (final language in AppLanguage.values) ?language.code},
      {for (final locale in appLocales) languageCodeOf(locale)},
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

  test('every Chinese phone gets Traditional Chinese', () {
    for (final phone in const [
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'TW',
      ),
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'HK',
      ),
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hans',
        countryCode: 'CN',
      ),
    ]) {
      dispatcher.localesTestValue = [phone, const Locale('en', 'US')];
      expect(devicePickedLocale(), const Locale('zh', 'TW'));
      expect(languageCodeIn(AppLanguage.automatic), 'zh-Hant');
      expect(localizationsIn(AppLanguage.automatic).localeName, 'zh_TW');
    }
    expect(
      languageOwnName(AppLanguage.automatic, const Locale('zh', 'TW')),
      '繁體中文',
    );
  });

  test('a phone in none of the app\'s languages gets English', () {
    dispatcher.localesTestValue = const [Locale('ru', 'RU')];
    expect(devicePickedLocale(), const Locale('en'));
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
