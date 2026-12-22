import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_account/forge_account.dart';
import 'package:get_workout/features/account/account_module.dart';
import 'package:get_workout/features/settings/data/firestore_settings_repository.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';

void main() {
  group('consent', () {
    const defaults = UserSettings(
      weightUnit: WeightUnit.kg,
      lengthUnit: LengthUnit.cm,
    );
    late FakeFirebaseFirestore firestore;
    late FirestoreConsentRepository consent;
    late FirestoreSettingsRepository settings;

    setUp(() {
      firestore = FakeFirebaseFirestore();
      consent = FirestoreConsentRepository(
        firestore,
        collection: AppAccountModule.consentCollection,
        field: AppAccountModule.consentField,
      );
      settings = FirestoreSettingsRepository(
        firestore,
        defaults: defaults,
        isGuest: (_) => false,
        deletionUnderway: DeletionUnderway(),
      );
    });

    test(
      'is read and written in the settings map of the user document',
      () async {
        await firestore.collection('users').doc('u1').set({
          'settings': {'analyticsConsent': false, 'weightUnit': 'lb'},
        });
        expect((await consent.watchConsent('u1').first).consent, isFalse);

        await consent.saveConsent('u1', true);
        final doc = await firestore.collection('users').doc('u1').get();
        expect(doc.data(), {
          'settings': {'analyticsConsent': true, 'weightUnit': 'lb'},
        });
      },
    );

    test('and the settings feature leave each other alone', () async {
      await consent.saveConsent('u1', false);
      await settings.saveSettings(
        'u1',
        defaults.copyWith(weightUnit: WeightUnit.lb),
        from: defaults,
      );
      expect((await consent.watchConsent('u1').first).consent, isFalse);
      expect(
        (await settings.watchSettings('u1').first).weightUnit,
        WeightUnit.lb,
      );
    });
  });

  test('the delete function is the one the functions export', () {
    final index = File('functions/src/index.ts').readAsStringSync();
    expect(
      index.contains('export const ${AppAccountModule.deleteFunction} ='),
      isTrue,
    );
  });
}
