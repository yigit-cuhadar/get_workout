import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/exercises/domain/exercise_usecases.dart';
import 'package:get_workout/features/exercises/domain/user_library_repository.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/obstacle.dart';
import 'package:get_workout/features/profile/domain/profile_repository.dart';
import 'package:get_workout/features/profile/domain/profile_usecases.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/profile/presentation/profile_form_cubit.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:mocktail/mocktail.dart';

import '../../fake_analytics.dart';
import '../body/body_fakes.dart';

class MockProfileRepository extends Mock implements ProfileRepository {}

class MockUserLibraryRepository extends Mock implements UserLibraryRepository {}

void main() {
  late MockProfileRepository profiles;
  late MockUserLibraryRepository library;
  late FakeLogWeighIn logWeighIn;

  setUpAll(() {
    registerFallbackValue(const UserProfile());
    registerFallbackValue(<ProfileField>{});
    registerFallbackValue(<Equipment>{});
  });

  late RecordingTelemetry telemetry;
  late OnboardingObstacle obstacle;

  setUp(() {
    telemetry = RecordingTelemetry();
    obstacle = OnboardingObstacle();
    profiles = MockProfileRepository();
    library = MockUserLibraryRepository();
    logWeighIn = FakeLogWeighIn();
    when(() => library.saveEquipment(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => profiles.completeOnboarding(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    when(() => profiles.saveFields(any(), any(), any()))
        .thenAnswer((_) async => const Ok(null));
  });

  ProfileFormCubit onboarding([UserProfile initial = const UserProfile()]) =>
      ProfileFormCubit.onboarding(
        analytics: fakeAnalytics(telemetry),
        uid: 'u1',
        initial: initial,
        completeOnboarding: CompleteOnboarding(
          profiles,
          SaveOwnedEquipment(library),
          logWeighIn,
        ),
        obstacle: obstacle,
        now: () => DateTime(2026, 11, 11),
      );

  ProfileFormCubit edit(ProfileField field, UserProfile initial) =>
      ProfileFormCubit.edit(
        field: field,
        initial: initial,
        now: () => DateTime(2026, 11, 11),
      );

  test('onboarding logs its start, then each step as it shows', () async {
    final cubit = onboarding()
      ..start()
      ..setGoal(Goal.buildMuscle);
    await cubit.next();
    cubit
      ..back()
      ..back();
    expect(telemetry.logged, [
      ['onboarding_start', <String, Object>{}],
      for (final (step, index) in [
        ('welcome', 0),
        ('goal', 1),
        ('obstacle', 2),
        ('goal', 1),
        ('welcome', 0),
      ])
        [
          'onboarding_step',
          {'step': step, 'index': index},
        ],
    ]);
    await cubit.close();
  });

  test('editing one answer logs nothing', () async {
    final cubit = edit(ProfileField.level, const UserProfile())
      ..setLevel(Level.advanced);
    await cubit.next();
    expect(telemetry.events, isEmpty);
    await cubit.close();
  });

  const complete = UserProfile(
    goal: Goal.buildMuscle,
    level: Level.beginner,
    daysPerWeek: 3,
    equipment: {Equipment.dumbbell},
    sex: Sex.male,
    birthYear: 1990,
    heightCm: 180,
    weightKg: 80,
    targetWeightKg: 75,
  );

  /// Starts [cubit] and moves it forward to [field], answering the
  /// obstacle on the way.
  Future<void> goTo(ProfileFormCubit cubit, ProfileField field) async {
    cubit.start();
    while (cubit.state.info || cubit.state.field != field) {
      if (cubit.state.question is ObstacleQuestion) {
        cubit.setObstacle(Obstacle.form);
      }
      await cubit.next();
    }
  }

  group('onboarding', () {
    test('opens with the welcome, which only moves on', () async {
      final cubit = onboarding(complete);
      expect(cubit.state.welcome, isTrue);
      expect(cubit.state.canContinue, isTrue);

      await cubit.next();
      cubit.back();
      expect(cubit.state.welcome, isTrue);

      cubit.start();
      expect(cubit.state.welcome, isFalse);
      expect(cubit.state.field, ProfileField.goal);
    });

    test('asks the obstacle after the goal and the rest in order, '
        'with an info page after the obstacle, level, days and equipment, '
        'then saves', () async {
      final cubit = onboarding(complete)..start();
      final shown = <Object>[];
      while (cubit.state.status == ProfileFormStatus.editing) {
        final state = cubit.state;
        shown.add(
          state.info
              ? ('info', state.field ?? 'obstacle')
              : state.field ?? 'obstacle',
        );
        if (state.question is ObstacleQuestion) {
          cubit.setObstacle(Obstacle.time);
        }
        await cubit.next();
      }
      expect(shown, [
        ProfileField.goal,
        'obstacle',
        ('info', 'obstacle'),
        ProfileField.level,
        ('info', ProfileField.level),
        ProfileField.daysPerWeek,
        ('info', ProfileField.daysPerWeek),
        ProfileField.equipment,
        ('info', ProfileField.equipment),
        ProfileField.sex,
        ProfileField.birthYear,
        ProfileField.height,
        ProfileField.weight,
        ProfileField.targetWeight,
      ]);
      verify(() => profiles.completeOnboarding('u1', complete)).called(1);
    });

    test('the obstacle needs an answer, which is kept apart from the '
        'profile and logged once its info page shows', () async {
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.goal);
      await cubit.next();
      expect(cubit.state.question, const ObstacleQuestion());
      expect(cubit.state.canContinue, isFalse);
      await cubit.next();
      expect(cubit.state.info, isFalse);

      cubit.setObstacle(Obstacle.motivation);
      expect(obstacle.value, isNull);
      await cubit.next();
      expect(cubit.state.info, isTrue);
      expect(obstacle.value, Obstacle.motivation);
      expect(
        telemetry.logged,
        contains(
          equals([
            'onboarding_obstacle',
            {'obstacle': 'motivation'},
          ]),
        ),
      );
      expect(cubit.state.answers, complete);
      await cubit.close();
    });

    test('back from an info page returns to its question, answered', () async {
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.level);
      await cubit.next();
      expect(cubit.state.info, isTrue);
      expect(cubit.state.field, ProfileField.level);

      cubit.back();
      expect(cubit.state.info, isFalse);
      expect(cubit.state.field, ProfileField.level);
      expect(cubit.state.answers.level, Level.beginner);

      await cubit.next();
      await cubit.next();
      expect(cubit.state.info, isFalse);
      expect(cubit.state.field, ProfileField.daysPerWeek);
      await cubit.close();
    });

    test('starts from the answers already stored', () {
      const stored = UserProfile(equipment: {Equipment.kettlebell});
      expect(onboarding(stored).state.answers, stored);
    });

    test('every choice question needs an answer to continue', () async {
      final cubit = onboarding()..start();
      for (final field in [
        ProfileField.goal,
        ProfileField.level,
        ProfileField.daysPerWeek,
        ProfileField.equipment,
        ProfileField.sex,
      ]) {
        expect(cubit.state.field, field);
        expect(cubit.state.canContinue, isFalse);
        await cubit.next();
        expect(cubit.state.field, field);
        switch (field) {
          case ProfileField.goal:
            cubit.setGoal(Goal.loseFat);
          case ProfileField.level:
            cubit.setLevel(Level.beginner);
          case ProfileField.daysPerWeek:
            cubit.setDaysPerWeek(3);
          case ProfileField.equipment:
            cubit.applyPreset(EquipmentProfile.homeGym);
          default:
            cubit.setSex(Sex.female);
        }
        expect(cubit.state.canContinue, isTrue);
        await cubit.next();
        while (cubit.state.info || cubit.state.field == null) {
          cubit.setObstacle(Obstacle.progress);
          await cubit.next();
        }
      }
      expect(cubit.state.field, ProfileField.birthYear);
    });

    test('a number question shows answered with where its input starts, '
        'the target at the body weight', () async {
      final cubit = onboarding(
        const UserProfile(
          goal: Goal.loseFat,
          level: Level.beginner,
          daysPerWeek: 3,
          equipment: {},
          sex: Sex.female,
        ),
      );

      await goTo(cubit, ProfileField.birthYear);
      expect(cubit.state.answers.birthYear, 1996);
      expect(cubit.state.canContinue, isTrue);

      await cubit.next();
      expect(cubit.state.answers.heightCm, 170);
      await cubit.next();
      expect(cubit.state.answers.weightKg, 70);
      cubit.setWeight(82.5, WeightUnit.kg);
      await cubit.next();
      expect(cubit.state.answers.targetWeightKg, 82.5);
    });

    test(
      'a target weight follows the body weight until the user sets it',
      () async {
        final cubit = onboarding(
          complete
              .without(ProfileField.weight)
              .without(ProfileField.targetWeight),
        );
        await goTo(cubit, ProfileField.targetWeight);
        expect(cubit.state.answers.targetWeightKg, 70);

        cubit.back();
        cubit.setWeight(90, WeightUnit.kg);
        await cubit.next();
        expect(cubit.state.answers.targetWeightKg, 90);

        cubit.setTargetWeight(85, WeightUnit.kg);
        cubit.back();
        cubit.setWeight(95, WeightUnit.kg);
        await cubit.next();
        expect(cubit.state.answers.targetWeightKg, 85);
      },
    );

    test('a stored target weight is the user\'s own', () async {
      final cubit = onboarding(complete.without(ProfileField.weight));
      await goTo(cubit, ProfileField.targetWeight);
      expect(cubit.state.answers.targetWeightKg, 75);
    });

    test('a stored number answer is kept', () async {
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.targetWeight);
      expect(cubit.state.answers, complete);
    });

    test('back returns to the previous question and keeps answers', () async {
      final cubit = onboarding()
        ..start()
        ..setGoal(Goal.loseFat);
      await cubit.next();
      cubit.setLevel(Level.beginner);

      cubit.back();
      expect(cubit.state.step, 0);
      expect(cubit.state.welcome, isFalse);
      expect(
        cubit.state.answers,
        const UserProfile(goal: Goal.loseFat, level: Level.beginner),
      );
    });

    blocTest<ProfileFormCubit, ProfileFormState>(
      'next on the last question completes onboarding with the answers',
      build: () => onboarding(complete),
      act: (cubit) async {
        await goTo(cubit, ProfileField.targetWeight);
        await cubit.next();
      },
      verify: (cubit) {
        expect(cubit.state.status, ProfileFormStatus.submitted);
        verify(() => profiles.completeOnboarding('u1', complete)).called(1);
      },
    );

    test('nothing is stored before the last question', () async {
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.targetWeight);
      verifyNever(() => profiles.completeOnboarding(any(), any()));
      verifyNever(() => library.saveEquipment(any(), any()));
    });

    test('the equipment is saved through the library', () async {
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.targetWeight);
      await cubit.next();

      verify(() => library.saveEquipment('u1', {Equipment.dumbbell})).called(1);
    });

    test('the weight given is logged as the first weigh-in', () async {
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.targetWeight);
      expect(logWeighIn.logged, isEmpty);

      await cubit.next();

      expect(logWeighIn.logged, [(uid: 'u1', kg: 80.0)]);
    });

    test('a failed equipment save fails the completion', () async {
      when(() => library.saveEquipment(any(), any()))
          .thenAnswer((_) async => const Err(NetworkFailure()));
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.targetWeight);

      await cubit.next();

      expect(cubit.state.status, ProfileFormStatus.editing);
      expect(cubit.state.failure, isA<NetworkFailure>());
    });

    test('a failed completion reports it and allows another try', () async {
      when(() => profiles.completeOnboarding(any(), any()))
          .thenAnswer((_) async => const Err(PermissionFailure()));
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.targetWeight);

      await cubit.next();

      expect(cubit.state.status, ProfileFormStatus.editing);
      expect(cubit.state.failure, isA<PermissionFailure>());
      await cubit.next();
      verify(() => profiles.completeOnboarding(any(), any())).called(2);
    });

    test('nothing moves while saving', () async {
      final saving = Completer<Result<void>>();
      when(() => profiles.completeOnboarding(any(), any()))
          .thenAnswer((_) => saving.future);
      final cubit = onboarding(complete);
      await goTo(cubit, ProfileField.targetWeight);

      final finishing = cubit.next();
      cubit.back();
      await cubit.next();

      expect(cubit.state.field, ProfileField.targetWeight);
      saving.complete(const Ok(null));
      await finishing;
      verify(() => profiles.completeOnboarding(any(), any())).called(1);
    });
  });

  group('answers', () {
    test('days per week outside 2 to 6 are ignored', () {
      final cubit = onboarding()
        ..setDaysPerWeek(7)
        ..setDaysPerWeek(1);
      expect(cubit.state.answers.daysPerWeek, isNull);
      cubit.setDaysPerWeek(3);
      expect(cubit.state.answers.daysPerWeek, 3);
    });

    test('a preset fills the equipment, which its sheet then tunes', () {
      final cubit = onboarding()..applyPreset(EquipmentProfile.dumbbells);
      expect(cubit.state.answers.equipment, {
        Equipment.dumbbell,
        Equipment.bench,
      });

      cubit.setEquipment(const {Equipment.bench, Equipment.box});
      expect(cubit.state.answers.equipment, {Equipment.bench, Equipment.box});
    });

    test('bodyweight is an answer: no equipment at all', () {
      final cubit = edit(ProfileField.equipment, const UserProfile());
      expect(cubit.state.canContinue, isFalse);
      cubit
        ..applyPreset(EquipmentProfile.bodyweight)
        ..setEquipment(const {});
      expect(cubit.state.answers.equipment, isEmpty);
      expect(cubit.state.canContinue, isTrue);
    });

    test('a birth year gives an age of 13 to 100', () {
      final cubit = onboarding()..setBirthYear(2014);
      expect(cubit.state.answers.birthYear, isNull);
      cubit.setBirthYear(1925);
      expect(cubit.state.answers.birthYear, isNull);

      cubit.setBirthYear(2013);
      expect(cubit.state.answers.birthYear, 2013);
      expect(cubit.birthYearRange, (min: 1926, max: 2013));
    });

    test('a stored birth year outside the range stays selectable', () async {
      // Plausible when given, too young by this year's range.
      final cubit = edit(
        ProfileField.birthYear,
        const UserProfile(birthYear: 2015),
      );
      expect(cubit.birthYearRange, (min: 1926, max: 2015));
      expect(cubit.state.answers.birthYear, 2015);

      cubit
        ..setBirthYear(2013)
        ..setBirthYear(2015);
      expect(cubit.state.answers.birthYear, 2015);
      cubit.setBirthYear(2014);
      expect(cubit.state.answers.birthYear, 2015);
    });

    test('heights and weights are converted to metric', () {
      final cubit = onboarding()
        ..setHeight(70, LengthUnit.inch)
        ..setWeight(176.5, WeightUnit.lb)
        ..setTargetWeight(165, WeightUnit.lb);

      expect(cubit.state.answers.heightCm, closeTo(177.8, 1e-9));
      expect(cubit.state.answers.weightKg, closeTo(80.059, 1e-3));
      expect(cubit.state.answers.targetWeightKg, closeTo(74.843, 1e-3));
    });

    test('the limits apply to the metric value; a value outside them is '
        'refused and changes nothing', () {
      // 39 in is 99.06 cm, 40 in is 101.6 cm.
      final cubit = onboarding();
      expect(cubit.setHeight(39, LengthUnit.inch), isFalse);
      expect(cubit.state.answers.heightCm, isNull);
      expect(cubit.setHeight(40, LengthUnit.inch), isTrue);

      // 66 lb is 29.9 kg, 67 lb is 30.4 kg.
      expect(cubit.setWeight(66, WeightUnit.lb), isFalse);
      expect(cubit.setWeight(67, WeightUnit.lb), isTrue);
      expect(cubit.setTargetWeight(301, WeightUnit.kg), isFalse);
      expect(cubit.state.answers.targetWeightKg, isNull);

      cubit.setHeight(300, LengthUnit.cm);
      expect(cubit.state.answers.heightCm, closeTo(101.6, 1e-9));
    });

    test('a typed entry is accepted only as a plain number in range', () {
      final cubit = onboarding();
      expect(cubit.enterWeight('176,5', WeightUnit.lb), isTrue);
      expect(cubit.state.answers.weightKg, closeTo(80.059, 1e-3));
      expect(cubit.enterHeight(' 180 ', LengthUnit.cm), isTrue);
      expect(cubit.state.answers.heightCm, 180);
      expect(cubit.enterTargetWeight('75', WeightUnit.kg), isTrue);

      expect(cubit.enterTargetWeight('500', WeightUnit.kg), isFalse);
      expect(cubit.enterTargetWeight('', WeightUnit.kg), isFalse);
      expect(cubit.state.answers.targetWeightKg, 75);
    });

    test('a height typed in feet and inches', () {
      final cubit = onboarding();
      expect(cubit.enterFeetAndInches('5', '11'), isTrue);
      expect(cubit.state.answers.heightCm, closeTo(180.34, 1e-9));
      expect(cubit.enterFeetAndInches('6', ''), isTrue);
      expect(cubit.state.answers.heightCm, closeTo(182.88, 1e-9));
      expect(cubit.enterFeetAndInches('5', '11,5'), isTrue);
      expect(cubit.state.answers.heightCm, closeTo(181.61, 1e-9));

      for (final (feet, inches) in [
        ('5', '12'),
        ('5', '-1'),
        ('5.5', '0'),
        ('', '70'),
        ('9', '0'),
        ('2', '0'),
        ('NaN', '0'),
      ]) {
        expect(
          cubit.enterFeetAndInches(feet, inches),
          isFalse,
          reason: '$feet ft $inches in',
        );
      }
      expect(cubit.state.answers.heightCm, closeTo(181.61, 1e-9));
    });

    test('non-finite and absurd entries are refused, never exceptions', () {
      const entries = [
        'Infinity',
        '-Infinity',
        'NaN',
        '1e400',
        '-1e400',
        '1e7',
        '99999999999999999999999999',
        '12abc',
        '..',
      ];
      final cubit = onboarding();
      for (final text in entries) {
        expect(cubit.enterHeight(text, LengthUnit.inch), isFalse, reason: text);
        expect(cubit.enterWeight(text, WeightUnit.lb), isFalse, reason: text);
        expect(
          cubit.enterTargetWeight(text, WeightUnit.kg),
          isFalse,
          reason: text,
        );
        expect(cubit.state.answers, const UserProfile(), reason: text);
      }
    });
  });

  group('editing', () {
    const stored = UserProfile(goal: Goal.loseFat, targetWeightKg: 70);

    test('asks only its question and submits without writing', () async {
      final cubit = edit(ProfileField.goal, stored)..setGoal(Goal.buildMuscle);
      expect(cubit.state.questions, [const FieldQuestion(ProfileField.goal)]);
      expect(cubit.state.welcome, isFalse);

      await cubit.next();

      expect(cubit.state.status, ProfileFormStatus.submitted);
      expect(
        cubit.state.answers,
        const UserProfile(goal: Goal.buildMuscle, targetWeightKg: 70),
      );
      verifyZeroInteractions(profiles);
      verifyZeroInteractions(library);
    });

    test('an unanswered number question starts where its input does', () {
      expect(edit(ProfileField.height, stored).state.answers.heightCm, 170);
      expect(
        edit(ProfileField.targetWeight, stored).state.answers.targetWeightKg,
        70,
      );
    });

    test('an unanswered personal question needs an answer to save', () async {
      final cubit = edit(ProfileField.sex, const UserProfile());
      expect(cubit.state.canContinue, isFalse);
      await cubit.next();
      expect(cubit.state.status, ProfileFormStatus.editing);
    });
  });
}
