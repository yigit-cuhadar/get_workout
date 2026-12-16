import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:get_workout/features/analytics/presentation/analytics_session.dart';
import 'package:get_workout/features/exercises/domain/vocabulary.dart';
import 'package:get_workout/features/profile/domain/user_profile.dart';
import 'package:get_workout/features/profile/presentation/profile_cubit.dart';
import 'package:get_workout/features/programs/domain/active_program.dart';
import 'package:get_workout/features/programs/domain/calendar_date.dart';
import 'package:get_workout/features/programs/domain/program.dart';
import 'package:get_workout/features/programs/presentation/program_list_cubit.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../fake_analytics.dart';

class MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

class MockEntitlementCubit extends MockCubit<EntitlementState>
    implements EntitlementCubit {}

class MockProgramListCubit extends MockCubit<ProgramListState>
    implements ProgramListCubit {}

class MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

void main() {
  late StreamController<ProfileState> profiles;
  late StreamController<EntitlementState> entitlements;
  late StreamController<ProgramListState> programLists;
  late StreamController<SettingsState> settingsStates;
  late RecordingTelemetry telemetry;
  late AnalyticsSession session;

  /// The properties set as the session started, then cleared.
  late Map<String, String?> atStart;

  const settings = UserSettings(
    weightUnit: WeightUnit.kg,
    lengthUnit: LengthUnit.cm,
    language: AppLanguage.german,
  );

  setUp(() {
    profiles = StreamController();
    entitlements = StreamController();
    programLists = StreamController();
    settingsStates = StreamController();
    telemetry = RecordingTelemetry();
    final profile = MockProfileCubit();
    when(() => profile.state).thenReturn(const ProfileState());
    when(() => profile.stream).thenAnswer((_) => profiles.stream);
    final entitlement = MockEntitlementCubit();
    when(() => entitlement.state).thenReturn(const EntitlementUnknown());
    when(() => entitlement.stream).thenAnswer((_) => entitlements.stream);
    final programs = MockProgramListCubit();
    when(() => programs.state).thenReturn(const ProgramListState());
    when(() => programs.stream).thenAnswer((_) => programLists.stream);
    final settingsCubit = MockSettingsCubit();
    when(() => settingsCubit.state)
        .thenReturn(const SettingsState(settings, loaded: true));
    when(() => settingsCubit.stream).thenAnswer((_) => settingsStates.stream);
    session = AnalyticsSession(
      profile: profile,
      entitlement: entitlement,
      programs: programs,
      settings: settingsCubit,
      analytics: fakeAnalytics(telemetry),
    );
    atStart = {...telemetry.properties};
    telemetry.properties.clear();
  });

  tearDown(() => session.cancel());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('app_language is the code of the language the settings show, set '
      'when it changes, never from the defaults shown while they '
      'load', () async {
    expect(atStart, {'app_language': 'de'});
    settingsStates
      ..add(const SettingsState(settings, loaded: true))
      ..add(SettingsState(settings.copyWith(language: AppLanguage.french)))
      ..add(
        SettingsState(
          settings.copyWith(language: AppLanguage.chineseTraditional),
          loaded: true,
        ),
      );
    await settle();
    expect(telemetry.properties, {'app_language': 'zh-Hant'});
  });

  test('the profile sets level, goal and days when they change', () async {
    profiles.add(
      const ProfileState(
        uid: 'u1',
        status: ProfileStatus.loaded,
        profile: UserProfile(
          goal: Goal.buildMuscle,
          level: Level.beginner,
          daysPerWeek: 3,
        ),
      ),
    );
    await settle();
    expect(telemetry.properties, {
      'level': 'beginner',
      'goal': 'build_muscle',
      'days_per_week': '3',
    });
    telemetry.properties.clear();
    profiles.add(
      const ProfileState(
        uid: 'u1',
        status: ProfileStatus.loaded,
        profile: UserProfile(
          goal: Goal.buildMuscle,
          level: Level.beginner,
          daysPerWeek: 4,
        ),
      ),
    );
    await settle();
    expect(telemetry.properties, {'days_per_week': '4'});
  });

  test('premium follows the entitlement, a trial told apart', () async {
    Future<String?> after(EntitlementState state) async {
      entitlements.add(state);
      await settle();
      return telemetry.properties['premium'];
    }

    expect(await after(const EntitlementInactive()), 'free');
    expect(
      await after(
        const EntitlementActive(Entitlement(isActive: true, isInTrial: true)),
      ),
      'trial',
    );
    // Unknown while switching users leaves it.
    expect(await after(const EntitlementUnknown()), 'trial');
    expect(
      await after(const EntitlementActive(Entitlement(isActive: true))),
      'premium',
    );
  });

  test('has_program follows the active program once the list is '
      'ready', () async {
    final active = ActiveProgram(
      programId: 'p1',
      schedule: const {1: 0},
      nextDayIndex: 0,
      nextDate: CalendarDate(2026, 11, 23),
      startedAt: DateTime(2026, 11, 20),
    );
    programLists.add(ProgramListState(active: active));
    await settle();
    expect(telemetry.properties, isEmpty);
    programLists.add(
      ProgramListState(
        status: ProgramListStatus.ready,
        programs: const [Program(id: 'p1', name: 'Push', days: [])],
        active: active,
      ),
    );
    await settle();
    expect(telemetry.properties['has_program'], 'true');
  });
}
