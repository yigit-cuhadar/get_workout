import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_account/forge_account.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:get_workout/features/settings/data/firestore_settings_repository.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_section.dart';
import 'package:mocktail/mocktail.dart';

import '../../component_harness.dart';
import '../../loaded_settings.dart';

class _MockAuth extends Mock implements AuthRepository {}

/// The stored settings, arriving only once [_arrive] completes.
class _LateSettings extends FirestoreSettingsRepository {
  _LateSettings(super.firestore, this._arrive)
    : super(
        defaults: UserSettings.defaultsFor(null),
        isGuest: (_) => false,
        deletionUnderway: DeletionUnderway(),
      );

  final Future<void> _arrive;

  @override
  Stream<UserSettings> watchSettings(String uid) async* {
    await _arrive;
    yield* super.watchSettings(uid);
  }
}

void main() {
  testWidgets('a choice made in a sheet opened before the settings arrived '
      'changes nothing else', (tester) async {
    final own = {
      'weightUnit': 'lb',
      'stepGoal': 7000,
      'plates': [
        {'weightKg': 20.0, 'pairs': 2},
      ],
      'restTimer': {'enabled': false, 'defaultS': 60, 'alert': 'off'},
    };
    final firestore = FakeFirebaseFirestore();
    await firestore.doc('users/u1').set({'settings': own});
    final arrives = Completer<void>();
    final auth = _MockAuth();
    when(auth.watchUser)
        .thenAnswer((_) => Stream.value(const AuthUser(id: 'u1')));
    final cubit = settingsOver(_LateSettings(firestore, arrives.future), auth);
    addTearDown(cubit.close);
    await pumpComponent(
      tester,
      BlocProvider.value(value: cubit, child: const AppearanceGroup()),
    );
    await tester.tap(find.text('Week starts on'));
    await tester.pumpAndSettle();
    expect(cubit.state.loaded, isFalse);

    arrives.complete();
    await tester.pumpAndSettle();
    expect(cubit.state.loaded, isTrue);
    await tester.tap(find.text('Saturday'));
    await tester.pumpAndSettle();

    expect((await firestore.doc('users/u1').get()).data(), {
      'settings': {...own, 'weekStart': 'saturday'},
    });
  });
}
