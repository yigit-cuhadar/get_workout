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
    expect(
      appLocale(AppLanguage.chineseSimplified),
      const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    );
    expect(appLocale(AppLanguage.russian), const Locale('ru'));
  });

  test('every language has its strings', () {
    expect(
      {for (final language in AppLanguage.values) ?language.code},
      {for (final locale in appLocales) languageCodeOf(locale)},
    );
  });

  test('automatic is the phone\'s first language the app has', () {
    dispatcher.localesTestValue = const [
      Locale('sw', 'KE'),
      Locale('tr', 'TR'),
      Locale('en', 'US'),
    ];
    expect(devicePickedLocale(), const Locale('tr'));
    expect(localizationsIn(AppLanguage.automatic).localeName, 'tr');
    expect(localizationsIn(AppLanguage.english).localeName, 'en');
  });

  test('a Chinese phone gets its script, else its region\'s', () {
    const simplified = Locale.fromSubtags(
      languageCode: 'zh',
      scriptCode: 'Hans',
    );
    const traditional = Locale('zh', 'TW');
    for (final (phone, locale, code) in const [
      (
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
        traditional,
        'zh-Hant',
      ),
      (
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'HK',
        ),
        traditional,
        'zh-Hant',
      ),
      (
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hans',
          countryCode: 'CN',
        ),
        simplified,
        'zh-Hans',
      ),
      // The script wins over the region.
      (
        Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hans',
          countryCode: 'HK',
        ),
        simplified,
        'zh-Hans',
      ),
      (Locale('zh', 'TW'), traditional, 'zh-Hant'),
      (Locale('zh', 'HK'), traditional, 'zh-Hant'),
      (Locale('zh', 'MO'), traditional, 'zh-Hant'),
      (Locale('zh', 'CN'), simplified, 'zh-Hans'),
      (Locale('zh', 'SG'), simplified, 'zh-Hans'),
      (Locale('zh'), simplified, 'zh-Hans'),
    ]) {
      dispatcher.localesTestValue = [phone, const Locale('en', 'US')];
      expect(devicePickedLocale(), locale, reason: '$phone');
      expect(resolvePhoneLocale([phone]), locale, reason: '$phone');
      expect(languageCodeIn(AppLanguage.automatic), code, reason: '$phone');
    }
    dispatcher.localesTestValue = const [Locale('zh', 'CN')];
    expect(localizationsIn(AppLanguage.automatic).localeName, 'zh_Hans');
    dispatcher.localesTestValue = const [Locale('zh', 'TW')];
    expect(localizationsIn(AppLanguage.automatic).localeName, 'zh_TW');
    expect(languageOwnName(AppLanguage.automatic, traditional), '繁體中文');
    expect(languageOwnName(AppLanguage.automatic, simplified), '简体中文');
  });

  test('the phone\'s languages resolve in order, else to English', () {
    expect(resolvePhoneLocale(null), const Locale('en'));
    expect(
      resolvePhoneLocale(const [Locale('sw'), Locale('ru', 'RU')]),
      const Locale('ru'),
    );
    expect(
      resolvePhoneLocale(const [Locale('hi', 'IN'), Locale('en')]),
      const Locale('hi'),
    );
  });

  test('a phone in none of the app\'s languages gets English', () {
    dispatcher.localesTestValue = const [Locale('sw', 'KE')];
    expect(devicePickedLocale(), const Locale('en'));
    expect(localizationsIn(AppLanguage.turkish).localeName, 'tr');
  });

  test('each language is named in itself; automatic as the one it gives', () {
    for (final picked in [const Locale('en'), const Locale('tr')]) {
      expect(languageOwnName(AppLanguage.english, picked), 'English');
      expect(languageOwnName(AppLanguage.turkish, picked), 'Türkçe');
      expect(languageOwnName(AppLanguage.german, picked), 'Deutsch');
      expect(languageOwnName(AppLanguage.japanese, picked), '日本語');
      expect(languageOwnName(AppLanguage.greek, picked), 'Ελληνικά');
      expect(languageOwnName(AppLanguage.hindi, picked), 'हिन्दी');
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
    expect(
      languageOwnName(AppLanguage.automatic, const Locale('ru')),
      'Русский',
    );
  });
}
