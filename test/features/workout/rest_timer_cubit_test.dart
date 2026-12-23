import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge_core/forge_core.dart';
import 'package:get_workout/features/settings/domain/user_settings.dart';
import 'package:get_workout/features/settings/presentation/settings_cubit.dart';
import 'package:get_workout/features/workout/domain/rest.dart';
import 'package:get_workout/features/workout/domain/rest_notifications.dart';
import 'package:get_workout/features/workout/domain/rest_usecases.dart';
import 'package:get_workout/features/workout/domain/set_stopwatch.dart';
import 'package:get_workout/features/workout/domain/workout.dart';
import 'package:get_workout/features/workout/domain/workout_lock_screen.dart';
import 'package:get_workout/features/workout/domain/workout_usecases.dart';
import 'package:get_workout/features/workout/presentation/active_workout_cubit.dart';
import 'package:get_workout/features/workout/presentation/rest_timer_cubit.dart';
import 'package:mocktail/mocktail.dart';

import 'fixtures.dart';
import '../../settings_updates.dart';

class MockWorkoutCubit extends MockCubit<ActiveWorkoutState>
    implements ActiveWorkoutCubit {}

class MockSettingsCubit extends MockCubit<SettingsState>
    implements SettingsCubit {}

class MockRestNotifications extends Mock implements RestNotifications {}

class MockWorkoutLockScreen extends Mock implements WorkoutLockScreen {}

void main() {
  final start = DateTime(2026, 11, 11, 18);
  final squats = workout('w1', [
    exercise('squat', [lift(100, 5), const WorkoutSet()]),
  ]);
  const first = (exercise: 0, set: 0);
  const base = UserSettings(
    weightUnit: WeightUnit.kg,
    lengthUnit: LengthUnit.cm,
  );

  late MockWorkoutCubit workoutCubit;
  late StreamController<ActiveWorkoutState> workoutStates;
  late ActiveWorkoutState workoutState;
  late MockSettingsCubit settings;
  late SettingsState settingsState;
  late StreamController<SettingsState> settingsStates;
  late MockRestNotifications notifications;
  late MockWorkoutLockScreen lockScreen;
  late StreamController<LockScreenRestPress> restActions;

  /// The set to do now in parts, when a test wants it.
  LockScreenSet Function(ActiveWorkoutState, SetRef, WeightUnit)? setText;

  /// What this device says: whether it lets the app notify, what a request
  /// answers, and whether the user was asked here.
  late bool allowed;
  late bool requestGrants;
  late bool askedHere;

  setUpAll(() {
    registerFallbackValue(unchangedSettings);
    registerFallbackValue(DateTime(2000));
    registerFallbackValue(RestAlert.off);
    registerFallbackValue(
      LockScreenWorkout(name: '', startedAt: DateTime(2000)),
    );
  });

  setUp(() {
    workoutCubit = MockWorkoutCubit();
    workoutStates = StreamController.broadcast(sync: true);
    workoutState = ActiveWorkoutState(
      status: WorkoutStatus.active,
      workout: squats,
    );
    when(() => workoutCubit.state).thenAnswer((_) => workoutState);
    when(() => workoutCubit.stream).thenAnswer((_) => workoutStates.stream);

    settings = MockSettingsCubit();
    settingsState = SettingsState(
      base.copyWith(restTimer: const RestTimerSettings(notify: true)),
    );
    when(() => settings.state).thenAnswer((_) => settingsState);
    settingsStates = StreamController.broadcast(sync: true);
    when(() => settings.stream).thenAnswer((_) => settingsStates.stream);
    when(() => settings.update(any())).thenAnswer((call) async {
      settingsState = SettingsState(
        (call.positionalArguments.single
            as UserSettings Function(UserSettings))(settingsState.settings),
      );
    });

    lockScreen = MockWorkoutLockScreen();
    when(() => lockScreen.show(any())).thenAnswer((_) async => const Ok(null));
    when(lockScreen.clear).thenAnswer((_) async => const Ok(null));
    restActions = StreamController.broadcast(sync: true);
    setText = null;
    when(lockScreen.restActions).thenAnswer((_) => restActions.stream);

    notifications = MockRestNotifications();
    allowed = true;
    requestGrants = true;
    askedHere = true;
    when(notifications.cancel).thenAnswer((_) async => const Ok(null));
    when(
      () => notifications.schedule(
        any(),
        title: any(named: 'title'),
        body: any(named: 'body'),
        alert: any(named: 'alert'),
      ),
    ).thenAnswer((_) async => const Ok(null));
    when(notifications.allowed).thenAnswer((_) async => Ok(allowed));
    when(notifications.request).thenAnswer((_) async {
      allowed = requestGrants;
      return Ok(requestGrants);
    });
    when(notifications.askedHere).thenAnswer((_) async => Ok(askedHere));
    when(notifications.markAskedHere).thenAnswer((_) async {
      askedHere = true;
      return const Ok(null);
    });
  });

  tearDown(() async {
    await workoutStates.close();
    await settingsStates.close();
    await restActions.close();
  });

  bool? wish() => settingsState.settings.restTimer.notify;

  void setWish(bool? notify) => settingsState = SettingsState(
    base.copyWith(restTimer: RestTimerSettings(notify: notify)),
  );

  void emitWorkout(ActiveWorkoutState state) {
    workoutState = state;
    workoutStates.add(state);
  }

  void emitRest(Rest? rest) => emitWorkout(
    ActiveWorkoutState(
      status: WorkoutStatus.active,
      workout: squats,
      rest: rest,
    ),
  );

  /// Runs [body] with a cubit on a fake clock starting at [start].
  void run(
    void Function(FakeAsync async, RestTimerCubit cubit) body, {
    bool scheduleInFront = false,
  }) => fakeAsync((async) {
    final cubit = RestTimerCubit(
      scheduleInFront: scheduleInFront,
      workout: workoutCubit,
      settings: settings,
      shouldAsk: ShouldAskRestNotifications(notifications),
      allow: AllowRestNotifications(notifications),
      decline: DeclineRestNotifications(notifications),
      schedule: ScheduleRestNotification(notifications),
      cancel: CancelRestNotification(notifications),
      text: (workout, next) => (
        title: 'Rest over',
        body: next == null
            ? 'Done'
            : '${workout.exercises[next.exercise].name} ${next.set + 1}',
      ),
      showOnLockScreen: ShowWorkoutOnLockScreen(lockScreen),
      clearLockScreen: ClearWorkoutFromLockScreen(lockScreen),
      lockScreenText: (active, next, unit) => (
        current: next == null
            ? null
            : '${active.workout!.exercises[next.exercise].name} now '
                  '${next.set + 1}',
        set: next == null ? null : setText?.call(active, next, unit),
        rest: 'Rest',
        afterRest: next == null
            ? null
            : '${active.workout!.exercises[next.exercise].name} '
                  '${next.set + 1}',
      ),
      stopwatchText: (workout, stopwatch) => (
        exercise: workout.exercises[stopwatch.set.exercise].name,
        line: 'Set ${stopwatch.set.set + 1}',
        goalTitle: 'Goal reached',
        goalBody: 'Plank',
      ),
      watchRestActions: WatchLockScreenRestActions(lockScreen),
      clock: async.getClock(start).now,
    );
    async.flushMicrotasks();
    body(async, cubit);
    unawaited(cubit.close());
    async.flushMicrotasks();
  });

  RestTimerState running(int seconds, {int? of}) => RestTimerState(
    phase: RestPhase.running,
    remainingS: seconds,
    totalS: of ?? seconds,
  );

  void verifyScheduled(DateTime at, {String body = 'squat 2'}) => verify(
    () => notifications.schedule(
      at,
      title: 'Rest over',
      body: body,
      alert: RestAlert.chimeVibrate,
    ),
  ).called(1);

  void verifyNothingScheduled() => verifyNever(
    () => notifications.schedule(
      any(),
      title: any(named: 'title'),
      body: any(named: 'body'),
      alert: any(named: 'alert'),
    ),
  );

  /// Makes the next schedule wait for the returned completer.
  Completer<Result<void>> delaySchedule() {
    final done = Completer<Result<void>>();
    when(
      () => notifications.schedule(
        any(),
        title: any(named: 'title'),
        body: any(named: 'body'),
        alert: any(named: 'alert'),
      ),
    ).thenAnswer((_) => done.future);
    return done;
  }

  group('the workout panel', () {
    WorkoutPanel panel({
      bool asking = false,
      bool waits = false,
      bool allDone = false,
      bool picked = false,
      RestPhase phase = RestPhase.none,
    }) => workoutPanel(
      asking: asking,
      entryWaitsForRest: waits,
      allDone: allDone,
      doneSetPicked: picked,
      phase: phase,
    );

    test('asks the effort first', () {
      expect(
        panel(asking: true, waits: true, phase: RestPhase.running),
        WorkoutPanel.question,
      );
    });

    test('counts the rest a tick started down, then says it is over', () {
      expect(panel(waits: true, phase: RestPhase.running), WorkoutPanel.rest);
      expect(panel(waits: true, phase: RestPhase.over), WorkoutPanel.restOver);
      expect(panel(waits: true), WorkoutPanel.entry);
    });

    test('shows a set picked during the rest with the rest above it', () {
      // A relaunch leaves nothing waiting either.
      expect(panel(phase: RestPhase.running), WorkoutPanel.entry);
    });

    test('offers to finish once every set is done, after the rest', () {
      expect(panel(allDone: true, phase: RestPhase.running), WorkoutPanel.rest);
      expect(
        panel(allDone: true, phase: RestPhase.over),
        WorkoutPanel.restOver,
      );
      expect(panel(allDone: true), WorkoutPanel.finish);
    });

    test('shows a done set picked once every set is done', () {
      expect(panel(allDone: true, picked: true), WorkoutPanel.entry);
    });
  });

  group('countdown', () {
    test('counts down to the end, says it is over, then hides', () {
      run((async, cubit) {
        emitRest(
          Rest(endsAt: start.add(const Duration(seconds: 90)), after: first),
        );
        expect(cubit.state, running(90));
        async.elapse(const Duration(milliseconds: 1));
        expect(cubit.state, running(90));
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state, running(89, of: 90));
        async.elapse(const Duration(seconds: 89));
        expect(cubit.state.phase, RestPhase.over);
        async.elapse(RestTimerCubit.overFor);
        expect(cubit.state, const RestTimerState());
      });
    });

    test('+15 s moves the end', () {
      run((async, cubit) {
        final end = start.add(const Duration(seconds: 60));
        emitRest(Rest(endsAt: end, after: first));
        async.elapse(const Duration(seconds: 10));
        emitRest(Rest(endsAt: end.add(restExtension), after: first));
        expect(cubit.state, running(65, of: 75));
      });
    });

    test('skip ends it at once, without "over"', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: start.add(const Duration(seconds: 60))));
        emitRest(null);
        expect(cubit.state, const RestTimerState());
      });
    });

    test('a new rest after "over" counts again', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: start.add(const Duration(seconds: 5))));
        async.elapse(const Duration(seconds: 5));
        expect(cubit.state.phase, RestPhase.over);
        emitRest(Rest(endsAt: start.add(const Duration(seconds: 65))));
        expect(cubit.state, running(60));
        async.elapse(RestTimerCubit.overFor);
        expect(cubit.state, running(57, of: 60));
      });
    });

    test('a rest kept from before a restart runs on from its end time', () {
      workoutState = ActiveWorkoutState(
        status: WorkoutStatus.active,
        workout: squats,
        rest: Rest(endsAt: start.add(const Duration(seconds: 40))),
      );
      run((async, cubit) {
        expect(cubit.state, running(40));
      });
    });

    test('one that ended before the restart shows nothing', () {
      workoutState = ActiveWorkoutState(
        status: WorkoutStatus.active,
        workout: squats,
        rest: Rest(endsAt: start.subtract(const Duration(seconds: 1))),
      );
      run((async, cubit) {
        expect(cubit.state, const RestTimerState());
        async.elapse(RestTimerCubit.overFor);
        expect(cubit.state, const RestTimerState());
      });
    });

    test('one ending beyond the cap (clock set back) shows nothing', () {
      workoutState = ActiveWorkoutState(
        status: WorkoutStatus.active,
        workout: squats,
        rest: Rest(
          endsAt: start.add(maxRestAhead).add(const Duration(seconds: 1)),
        ),
      );
      run((async, cubit) {
        expect(cubit.state, const RestTimerState());
        cubit.hidden();
        async.flushMicrotasks();
        verifyNothingScheduled();
      });
    });

    test('one that ended in the background ends without "over"', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: start.add(const Duration(seconds: 30))));
        cubit.hidden();
        // A suspended app's timers do not run; the clock does.
        async.elapse(const Duration(minutes: 2));
        cubit.shown();
        expect(cubit.state, const RestTimerState());
      });
    });

    test('another user\'s rest is dropped with their workout', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: start.add(const Duration(seconds: 60))));
        cubit.hidden();
        async.flushMicrotasks();
        clearInteractions(notifications);
        emitWorkout(const ActiveWorkoutState());
        async.flushMicrotasks();
        expect(cubit.state, const RestTimerState());
        verify(notifications.cancel).called(1);
        verifyNothingScheduled();
      });
    });
  });

  group('notification', () {
    final end = start.add(const Duration(seconds: 90));

    test('any one left from before is cancelled at start', () {
      run((async, cubit) {
        verify(notifications.cancel).called(1);
      });
    });

    test('is scheduled for the end only while the app is hidden', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyNothingScheduled();
        cubit.hidden();
        async.flushMicrotasks();
        verifyScheduled(end);
        clearInteractions(notifications);
        cubit.shown();
        async.flushMicrotasks();
        verify(notifications.cancel).called(1);
      });
    });

    test('names the next set, or none left', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        cubit.hidden();
        async.flushMicrotasks();
        verifyScheduled(end);
        cubit.shown();
        emitWorkout(
          ActiveWorkoutState(
            status: WorkoutStatus.active,
            workout: workout('w1', [
              exercise('squat', [lift(100, 5)]),
            ]),
            rest: Rest(endsAt: end, after: first),
          ),
        );
        cubit.hidden();
        async.flushMicrotasks();
        verifyScheduled(end, body: 'Done');
      });
    });

    test('a change while hidden moves it, never cancelling it first', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        cubit.hidden();
        async.flushMicrotasks();
        clearInteractions(notifications);
        final later = end.add(restExtension);
        emitRest(Rest(endsAt: later, after: first));
        async.flushMicrotasks();
        verifyScheduled(later);
        verifyNever(notifications.cancel);
      });
    });

    test('a lock-screen press is handled once the notification moved', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        cubit.hidden();
        async.flushMicrotasks();

        final moved = delaySchedule();
        var handled = false;
        when(workoutCubit.extendRest).thenAnswer(
          (_) => emitRest(Rest(endsAt: end.add(restExtension), after: first)),
        );
        restActions.add(
          LockScreenRestPress(
            LockScreenRestAction.extend,
            at: start,
            onHandled: () => handled = true,
          ),
        );
        async.elapse(Duration.zero);
        verifyScheduled(end.add(restExtension));
        expect(handled, isFalse);
        moved.complete(const Ok(null));
        async.flushMicrotasks();
        expect(handled, isTrue);
      });
    });

    test('skip, untick, finish and discard cancel it', () {
      run((async, cubit) {
        for (final ended in [
          ActiveWorkoutState(status: WorkoutStatus.active, workout: squats),
          ActiveWorkoutState(status: WorkoutStatus.finished, workout: squats),
          const ActiveWorkoutState(status: WorkoutStatus.none),
        ]) {
          emitRest(Rest(endsAt: end, after: first));
          cubit.hidden();
          async.flushMicrotasks();
          clearInteractions(notifications);
          emitWorkout(ended);
          async.flushMicrotasks();
          verify(notifications.cancel).called(1);
          verifyNothingScheduled();
          cubit.shown();
        }
      });
    });

    test('no notification once the rest is over', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: start.add(const Duration(seconds: 5))));
        async.elapse(const Duration(seconds: 5));
        cubit.hidden();
        async.flushMicrotasks();
        verifyNothingScheduled();
      });
    });

    test('none unless the user said yes', () {
      for (final notify in [null, false]) {
        setWish(notify);
        run((async, cubit) {
          emitRest(Rest(endsAt: end));
          cubit.hidden();
          async.flushMicrotasks();
          verifyNothingScheduled();
        });
      }
    });

    test('a failure to schedule is only logged', () {
      when(
        () => notifications.schedule(
          any(),
          title: any(named: 'title'),
          body: any(named: 'body'),
          alert: any(named: 'alert'),
        ),
      ).thenAnswer((_) async => const Err(UnknownFailure('no')));
      run((async, cubit) {
        emitRest(Rest(endsAt: end));
        cubit.hidden();
        async.flushMicrotasks();
        expect(cubit.state, running(90));
      });
    });

    group('scheduled in front (iOS)', () {
      test('as the rest starts, kept when the app hides and shows', () {
        run((async, cubit) {
          emitRest(Rest(endsAt: end, after: first));
          async.flushMicrotasks();
          verifyScheduled(end);
          clearInteractions(notifications);
          cubit.hidden();
          cubit.shown();
          async.flushMicrotasks();
          verifyNothingScheduled();
          verifyNever(notifications.cancel);
        }, scheduleInFront: true);
      });

      test('taken away when the rest ends in front', () {
        run((async, cubit) {
          emitRest(Rest(endsAt: end, after: first));
          async.flushMicrotasks();
          clearInteractions(notifications);
          async.elapse(const Duration(seconds: 90));
          verify(notifications.cancel).called(1);
        }, scheduleInFront: true);
      });

      test('left alone when the rest ends while hidden', () {
        run((async, cubit) {
          emitRest(Rest(endsAt: end, after: first));
          cubit.hidden();
          async.flushMicrotasks();
          clearInteractions(notifications);
          async.elapse(const Duration(seconds: 90));
          verifyNever(notifications.cancel);
        }, scheduleInFront: true);
      });

      test('not without the user\'s yes', () {
        setWish(false);
        run((async, cubit) {
          emitRest(Rest(endsAt: end, after: first));
          async.flushMicrotasks();
          verifyNothingScheduled();
        }, scheduleInFront: true);
      });
    });

    group('a schedule that lands late is cancelled', () {
      test('when the app came back meanwhile', () {
        run((async, cubit) {
          emitRest(Rest(endsAt: end));
          final done = delaySchedule();
          cubit.hidden();
          async.flushMicrotasks();
          cubit.shown();
          async.flushMicrotasks();
          clearInteractions(notifications);
          done.complete(const Ok(null));
          async.flushMicrotasks();
          verify(notifications.cancel).called(1);
        });
      });

      test('when the rest changed meanwhile', () {
        run((async, cubit) {
          emitRest(Rest(endsAt: end));
          final done = delaySchedule();
          cubit.hidden();
          async.flushMicrotasks();
          emitRest(null);
          async.flushMicrotasks();
          clearInteractions(notifications);
          done.complete(const Ok(null));
          async.flushMicrotasks();
          verify(notifications.cancel).called(1);
        });
      });

      test('when the user changed in the background meanwhile', () {
        run((async, cubit) {
          emitRest(Rest(endsAt: end));
          final done = delaySchedule();
          cubit.hidden();
          async.flushMicrotasks();
          emitWorkout(const ActiveWorkoutState());
          async.flushMicrotasks();
          clearInteractions(notifications);
          done.complete(const Ok(null));
          async.flushMicrotasks();
          verify(notifications.cancel).called(1);
        });
      });

      test('but kept when nothing changed', () {
        run((async, cubit) {
          emitRest(Rest(endsAt: end));
          final done = delaySchedule();
          cubit.hidden();
          async.flushMicrotasks();
          clearInteractions(notifications);
          done.complete(const Ok(null));
          async.flushMicrotasks();
          verifyNever(notifications.cancel);
        });
      });
    });
  });

  group('lock screen', () {
    final end = start.add(const Duration(seconds: 90));
    final allDone = workout('w1', [
      exercise('squat', [lift(100, 5), lift(100, 5)]),
    ]);

    /// The workout without a rest, its second set to do.
    final training = LockScreenWorkout(
      name: 'Workout w1',
      startedAt: start,
      current: 'squat now 2',
    );

    LockScreenWorkout resting(DateTime endsAt) => LockScreenWorkout(
      name: 'Workout w1',
      startedAt: start,
      current: 'squat now 2',
      rest: RestCountdown(
        startsAt: start,
        endsAt: endsAt,
        title: 'Rest',
        detail: 'squat 2',
      ),
    );

    void verifyShown(LockScreenWorkout shown) =>
        verify(() => lockScreen.show(shown)).called(1);

    void verifyNotShown() => verifyNever(() => lockScreen.show(any()));

    /// Runs [body] once the start has shown the workout.
    void runStarted(
      void Function(FakeAsync async, RestTimerCubit cubit) body,
    ) => run((async, cubit) {
      clearInteractions(lockScreen);
      body(async, cubit);
    });

    group('at start', () {
      test('a workout in progress is shown, replacing one left from an '
          'earlier run', () {
        run((async, cubit) {
          verifyShown(training);
          verifyNever(lockScreen.clear);
        });
      });

      test('with none in progress, one left from an earlier run is '
          'removed', () {
        workoutState = const ActiveWorkoutState(status: WorkoutStatus.none);
        run((async, cubit) {
          verify(lockScreen.clear).called(1);
          verifyNotShown();
        });
      });

      test('one the server refused is not shown', () {
        workoutState = ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: squats,
          keptEnd: start,
        );
        run((async, cubit) {
          verify(lockScreen.clear).called(1);
          verifyNotShown();
        });
      });

      test('it waits while the workout loads', () {
        workoutState = const ActiveWorkoutState();
        run((async, cubit) {
          verifyNotShown();
          verifyNever(lockScreen.clear);

          emitRest(null);
          async.flushMicrotasks();
          verifyShown(training);
          verifyNever(lockScreen.clear);
        });
      });

      test('a rest kept from before a restart is shown', () {
        workoutState = ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: squats,
          rest: Rest(endsAt: end, after: first),
        );
        run((async, cubit) {
          verifyShown(resting(end));
          verifyNever(lockScreen.clear);
        });
      });
    });

    test('an empty workout is not in progress until an exercise is in it', () {
      workoutState = ActiveWorkoutState(
        status: WorkoutStatus.active,
        workout: workout('w1', const []),
      );
      run((async, cubit) {
        verify(lockScreen.clear).called(1);
        verifyNotShown();

        emitRest(null);
        async.flushMicrotasks();
        verifyShown(training);
      });
    });

    test('a change to the workout updates it, an unseen one does not', () {
      runStarted((async, cubit) {
        emitWorkout(
          ActiveWorkoutState(status: WorkoutStatus.active, workout: allDone),
        );
        async.flushMicrotasks();
        verifyShown(LockScreenWorkout(name: 'Workout w1', startedAt: start));

        // Finishing keeps it until the workout is stored.
        emitWorkout(
          ActiveWorkoutState(status: WorkoutStatus.finishing, workout: allDone),
        );
        async.flushMicrotasks();
        verifyNotShown();
        verifyNever(lockScreen.clear);
      });
    });

    test('a started rest shows its end and the next set, once', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));

        async.elapse(const Duration(seconds: 30));
        verifyNotShown();
        verifyNever(lockScreen.clear);
      });
    });

    test('without a set left neither the rest nor the workout names one', () {
      runStarted((async, cubit) {
        emitWorkout(
          ActiveWorkoutState(
            status: WorkoutStatus.active,
            workout: allDone,
            rest: Rest(endsAt: end, after: (exercise: 0, set: 1)),
          ),
        );
        async.flushMicrotasks();
        verifyShown(
          LockScreenWorkout(
            name: 'Workout w1',
            startedAt: start,
            rest: RestCountdown(startsAt: start, endsAt: end, title: 'Rest'),
          ),
        );
      });
    });

    test('+15 s and a restart on the next set replace it', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.elapse(const Duration(seconds: 10));
        final extended = end.add(restExtension);
        emitRest(Rest(endsAt: extended, after: first));
        async.elapse(const Duration(seconds: 10));
        final restarted = start.add(const Duration(seconds: 110));
        emitRest(Rest(endsAt: restarted, after: first));
        async.flushMicrotasks();

        verifyInOrder([
          () => lockScreen.show(resting(end)),
          () => lockScreen.show(resting(extended)),
          () => lockScreen.show(resting(restarted)),
        ]);
        verifyNever(lockScreen.clear);
      });
    });

    test('skip turns it back into the workout', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));
        emitRest(null);
        async.flushMicrotasks();
        verifyShown(training);
        verifyNever(lockScreen.clear);
      });
    });

    test('the end in front turns it back into the workout, once', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.elapse(const Duration(seconds: 89));
        verifyShown(resting(end));
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state.phase, RestPhase.over);
        verifyShown(training);
        async.elapse(RestTimerCubit.overFor);
        verifyNotShown();
        verifyNever(lockScreen.clear);
      });
    });

    test('a rest that ended while the app was away shows the workout when '
        'it is back', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));
        cubit.hidden();
        async.elapse(const Duration(minutes: 5));
        verifyShown(training);
        cubit.shown();
        async.flushMicrotasks();
        verifyShown(training);
      });
    });

    test('finishing, discarding and signing out clear it', () {
      runStarted((async, cubit) {
        for (final ended in [
          ActiveWorkoutState(status: WorkoutStatus.finished, workout: squats),
          const ActiveWorkoutState(status: WorkoutStatus.none),
          // Signed out or another user: the user's workout is dropped.
          const ActiveWorkoutState(),
        ]) {
          emitRest(Rest(endsAt: end, after: first));
          async.flushMicrotasks();
          clearInteractions(lockScreen);
          emitWorkout(ended);
          async.flushMicrotasks();
          verify(lockScreen.clear).called(1);
          verifyNotShown();
        }
      });
    });

    test('with the rest timer off in the settings it shows the workout '
        'only', () {
      settingsState = SettingsState(
        base.copyWith(restTimer: const RestTimerSettings(enabled: false)),
      );
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.elapse(const Duration(seconds: 10));
        verifyNotShown();
        verifyNever(lockScreen.clear);
      });
    });

    test('turning the rest timer off shows the workout, on the rest '
        'again', () {
      void setEnabled(bool enabled) {
        settingsState = SettingsState(
          base.copyWith(restTimer: RestTimerSettings(enabled: enabled)),
        );
        settingsStates.add(settingsState);
      }

      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));

        setEnabled(false);
        async.flushMicrotasks();
        verifyShown(training);

        setEnabled(true);
        async.flushMicrotasks();
        verifyShown(resting(end));
      });
    });

    test('the notification wish does not matter: it never alerts', () {
      setWish(false);
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));
      });
    });

    test('calls run one after another, so the last one wins', () {
      runStarted((async, cubit) {
        // Made on fake time, so completing it runs on fake time.
        final showing = Completer<Result<void>>();
        when(() => lockScreen.show(any())).thenAnswer((_) => showing.future);
        emitRest(Rest(endsAt: end, after: first));
        emitWorkout(const ActiveWorkoutState(status: WorkoutStatus.none));
        async.flushMicrotasks();
        verify(() => lockScreen.show(any())).called(1);
        verifyNever(lockScreen.clear);

        showing.complete(const Ok(null));
        async.flushMicrotasks();
        verify(lockScreen.clear).called(1);
      });
    });

    test('a failed show is not tried again until the app shows again', () {
      var failing = true;
      when(() => lockScreen.show(any())).thenAnswer(
        (_) async =>
            failing ? const Err(UnknownFailure('off')) : const Ok(null),
      );
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));

        // Neither every second nor on a change that shows the same.
        async.elapse(const Duration(seconds: 5));
        emitWorkout(
          ActiveWorkoutState(
            status: WorkoutStatus.active,
            workout: squats,
            rest: Rest(endsAt: end, after: first),
            stats: const {'squat': null},
          ),
        );
        async.flushMicrotasks();
        verifyNotShown();

        failing = false;
        cubit.hidden();
        cubit.shown();
        async.flushMicrotasks();
        verifyShown(resting(end));

        // Not again while the app stays in front.
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyNotShown();
      });
    });

    test('the same is shown again each time the app shows again, as the '
        'user may have swiped it away', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));

        for (var i = 0; i < 2; i++) {
          cubit.hidden();
          cubit.shown();
          async.flushMicrotasks();
          verifyShown(resting(end));
        }
      });
    });

    test('but at once when what it shows changes', () {
      when(() => lockScreen.show(any()))
          .thenAnswer((_) async => const Err(UnknownFailure('off')));
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));
        emitRest(null);
        async.flushMicrotasks();
        verifyShown(training);
      });
    });

    test('outside a rest, when the app shows again', () {
      var failing = true;
      when(() => lockScreen.show(any())).thenAnswer(
        (_) async =>
            failing ? const Err(UnknownFailure('off')) : const Ok(null),
      );
      run((async, cubit) {
        verifyShown(training);

        failing = false;
        async.elapse(const Duration(minutes: 1));
        verifyNotShown();

        cubit.shown();
        async.flushMicrotasks();
        verifyShown(training);
      });
    });

    group('the set to do now follows the set ticked last', () {
      // A set of the first exercise left undone, then the second one's.
      Workout state({bool second = false}) => workout('w1', [
        exercise('squat', [const WorkoutSet()]),
        exercise('lunge', [lift(20, 10, done: second), const WorkoutSet()]),
      ]);
      const ticked = (exercise: 1, set: 0);
      final onLunge = LockScreenWorkout(
        name: 'Workout w1',
        startedAt: start,
        current: 'lunge now 2',
      );

      setUp(
        () => workoutState = ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: state(),
        ),
      );

      test('after a skipped rest', () {
        runStarted((async, cubit) {
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: state(second: true),
              rest: Rest(endsAt: end, after: ticked),
            ),
          );
          async.flushMicrotasks();
          clearInteractions(lockScreen);
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: state(second: true),
            ),
          );
          async.flushMicrotasks();
          verifyShown(onLunge);
        });
      });

      test('with the rest timer off', () {
        runStarted((async, cubit) {
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: state(second: true),
            ),
          );
          async.flushMicrotasks();
          verifyShown(onLunge);
        });
      });

      test('until it is unticked', () {
        runStarted((async, cubit) {
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: state(second: true),
            ),
          );
          emitWorkout(
            ActiveWorkoutState(status: WorkoutStatus.active, workout: state()),
          );
          async.flushMicrotasks();
          verifyInOrder([
            () => lockScreen.show(onLunge),
            () => lockScreen.show(
              LockScreenWorkout(
                name: 'Workout w1',
                startedAt: start,
                current: 'squat now 1',
              ),
            ),
          ]);
        });
      });
    });

    group('in a superset, sets that moved forget the set ticked last', () {
      WorkoutSet todo() => const WorkoutSet();
      WorkoutSet done() => lift(100, 5);
      Workout superset(List<WorkoutSet> squats, List<WorkoutSet> rows) =>
          workout('w1', [
            exercise('squat', squats, group: 'A'),
            exercise('row', rows, group: 'A'),
          ]);
      LockScreenWorkout now(String set) =>
          LockScreenWorkout(name: 'Workout w1', startedAt: start, current: set);

      test('a warm-up inserted before the ticked set', () {
        // Squat 1 ticked, row 1 skipped, squat 2 ticked last.
        workoutState = ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: superset([todo(), todo(), todo()], [todo(), todo()]),
        );
        runStarted((async, cubit) {
          for (final step in [
            superset([done(), todo(), todo()], [todo(), todo()]),
            superset([done(), done(), todo()], [todo(), todo()]),
          ]) {
            emitWorkout(
              ActiveWorkoutState(status: WorkoutStatus.active, workout: step),
            );
            async.flushMicrotasks();
          }
          clearInteractions(lockScreen);
          // Squat 2's old place now holds squat 1, which would name row 1.
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: superset(
                [
                  const WorkoutSet(type: SetType.warmup),
                  done(),
                  done(),
                  todo(),
                ],
                [todo(), todo()],
              ),
            ),
          );
          async.flushMicrotasks();
          // The new warm-up, as the workout screen selects it.
          verifyShown(now('squat now 1'));
        });
      });

      test('the last undone set made a warm-up', () {
        workoutState = ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: superset([done(), todo(), todo()], [todo(), todo()]),
        );
        runStarted((async, cubit) {
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: superset([done(), done(), todo()], [todo(), todo()]),
            ),
          );
          async.flushMicrotasks();
          clearInteractions(lockScreen);
          // As many squats as before, one place on each.
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: superset(
                [const WorkoutSet(type: SetType.warmup), done(), done()],
                [todo(), todo()],
              ),
            ),
          );
          async.flushMicrotasks();
          verifyShown(now('squat now 1'));
        });
      });

      test('a set removed before the ticked set', () {
        // Squats 1, 3, then 2 ticked; the rows not yet.
        workoutState = ActiveWorkoutState(
          status: WorkoutStatus.active,
          workout: superset([todo(), todo(), todo()], [todo(), todo(), todo()]),
        );
        runStarted((async, cubit) {
          for (final step in [
            superset([done(), todo(), todo()], [todo(), todo(), todo()]),
            superset([done(), todo(), done()], [todo(), todo(), todo()]),
            superset([done(), done(), done()], [todo(), todo(), todo()]),
          ]) {
            emitWorkout(
              ActiveWorkoutState(status: WorkoutStatus.active, workout: step),
            );
            async.flushMicrotasks();
          }
          clearInteractions(lockScreen);
          // Squat 1 removed: squat 2's old place holds squat 3, which would
          // name row 2.
          emitWorkout(
            ActiveWorkoutState(
              status: WorkoutStatus.active,
              workout: superset([done(), done()], [todo(), todo(), todo()]),
            ),
          );
          async.flushMicrotasks();
          verifyShown(now('row now 1'));
        });
      });
    });

    test('a throwing call counts as failed and later calls still run', () {
      runStarted((async, cubit) {
        when(() => lockScreen.show(any())).thenThrow(StateError('bug'));
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        emitWorkout(const ActiveWorkoutState(status: WorkoutStatus.none));
        async.flushMicrotasks();
        verify(() => lockScreen.show(any())).called(1);
        verify(lockScreen.clear).called(1);
      });
    });

    test('allowing notifications mid-rest shows it again at once', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));

        unawaited(cubit.setNotify(true));
        async.flushMicrotasks();
        verifyShown(resting(end));
      });
    });

    test('a refused permission shows nothing again', () {
      requestGrants = false;
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyShown(resting(end));

        unawaited(cubit.setNotify(true));
        async.flushMicrotasks();
        verifyNotShown();
      });
    });

    test('shows the set to do now in parts, weights in the user\'s unit', () {
      settingsState = SettingsState(base.copyWith(weightUnit: WeightUnit.lb));
      const parts = LockScreenSet(
        exercise: 'squat',
        position: 'Exercise 1 of 1',
        line: 'Set 2 of 2 · lb',
        done: [true, false],
      );
      setText = (active, next, unit) {
        expect(active.workout, squats);
        expect(next, (exercise: 0, set: 1));
        return LockScreenSet(
          exercise: 'squat',
          position: 'Exercise 1 of 1',
          line: 'Set 2 of 2 · ${unit.name}',
          done: const [true, false],
        );
      };
      run((async, cubit) {
        verifyShown(
          LockScreenWorkout(
            name: 'Workout w1',
            startedAt: start,
            current: 'squat now 2',
            set: parts,
          ),
        );
      });
    });

    test('a rest shows from its start, kept when -15 s moves its end', () {
      runStarted((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.elapse(const Duration(seconds: 20));
        final shortened = end.subtract(restExtension);
        emitRest(Rest(endsAt: shortened, after: first));
        async.flushMicrotasks();
        expect(cubit.state, running(55, of: 75));
        verifyInOrder([
          () => lockScreen.show(resting(end)),
          () => lockScreen.show(resting(shortened)),
        ]);
      });
    });
  });

  group('lock screen rest buttons', () {
    final end = start.add(const Duration(seconds: 60));

    LockScreenRestPress press(LockScreenRestAction action, DateTime at) =>
        LockScreenRestPress(action, at: at);

    void verifyNoRestChange() {
      verifyNever(workoutCubit.shortenRest);
      verifyNever(workoutCubit.extendRest);
      verifyNever(workoutCubit.skipRest);
    }

    test('-15 s, +15 s and Skip change the rest of the workout', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        restActions
          ..add(press(LockScreenRestAction.shorten, start))
          ..add(press(LockScreenRestAction.extend, start))
          ..add(press(LockScreenRestAction.skip, start));
        async.flushMicrotasks();
        verifyInOrder([
          workoutCubit.shortenRest,
          workoutCubit.extendRest,
          workoutCubit.skipRest,
        ]);
      });
    });

    test('one pressed before the workout was loaded waits for it', () {
      workoutState = const ActiveWorkoutState();
      run((async, cubit) {
        restActions.add(press(LockScreenRestAction.extend, start));
        async.flushMicrotasks();
        verifyNever(workoutCubit.extendRest);

        emitRest(Rest(endsAt: end));
        async.flushMicrotasks();
        verify(workoutCubit.extendRest).called(1);
      });
    });

    test('one pressed after the rest ended (a stale activity) does '
        'nothing', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.elapse(const Duration(seconds: 70));
        for (final action in [
          LockScreenRestAction.shorten,
          LockScreenRestAction.extend,
          LockScreenRestAction.skip,
        ]) {
          restActions.add(press(action, end.add(const Duration(seconds: 5))));
        }
        async.flushMicrotasks();
        verifyNoRestChange();
      });
    });

    test('one pressed before the current rest began does nothing', () {
      run((async, cubit) {
        async.elapse(const Duration(seconds: 30));
        emitRest(Rest(endsAt: end.add(const Duration(seconds: 30))));
        for (final action in [
          LockScreenRestAction.shorten,
          LockScreenRestAction.extend,
          LockScreenRestAction.skip,
        ]) {
          restActions.add(press(action, start));
        }
        async.flushMicrotasks();
        verifyNoRestChange();
      });
    });

    test('the same rest moved stays the one pressed on', () {
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.elapse(const Duration(seconds: 10));
        emitRest(Rest(endsAt: end.add(restExtension), after: first));
        restActions.add(press(LockScreenRestAction.skip, start));
        async.flushMicrotasks();
        verify(workoutCubit.skipRest).called(1);
      });
    });

    test('one kept from before the app ran counts for the loaded rest, '
        'and for it once an earlier press moved it', () {
      workoutState = const ActiveWorkoutState();
      run((async, cubit) {
        // The cubit's state moves at once; its stream tells later.
        when(workoutCubit.extendRest).thenAnswer(
          (_) => workoutState = ActiveWorkoutState(
            status: WorkoutStatus.active,
            workout: squats,
            rest: Rest(endsAt: end.add(restExtension)),
          ),
        );
        async.elapse(const Duration(seconds: 66));
        restActions
          ..add(press(LockScreenRestAction.extend, start))
          // After the loaded rest's end, within the one +15 s made.
          ..add(
            press(
              LockScreenRestAction.skip,
              end.add(const Duration(seconds: 5)),
            ),
          );
        emitRest(Rest(endsAt: end));
        async.flushMicrotasks();
        verifyInOrder([workoutCubit.extendRest, workoutCubit.skipRest]);
      });
    });
  });

  group('a timed set', () {
    const second = (exercise: 0, set: 1);
    final begun = start.add(const Duration(seconds: 10));
    final stopwatch = SetStopwatch(
      exerciseId: 'squat',
      set: second,
      begunAt: begun,
      goalS: 60,
    );

    void emitStopwatch(SetStopwatch? stopwatch, {Rest? rest}) => emitWorkout(
      ActiveWorkoutState(
        status: WorkoutStatus.active,
        workout: squats,
        rest: rest,
        stopwatch: stopwatch,
      ),
    );

    LockScreenWorkout shown({Duration? frozen, SetStopwatch? of}) =>
        LockScreenWorkout(
          name: 'Workout w1',
          startedAt: start,
          current: 'squat now 2',
          timer: LockScreenTimer(
            exercise: 'squat',
            line: 'Set 2',
            since: (of ?? stopwatch).countsFrom,
            frozen: frozen,
          ),
        );

    group('on the lock screen', () {
      test('counts from where its wait ends, over a rest', () {
        run((async, cubit) {
          clearInteractions(lockScreen);
          emitStopwatch(
            stopwatch,
            rest: Rest(endsAt: start.add(const Duration(seconds: 60))),
          );
          async.flushMicrotasks();
          verify(() => lockScreen.show(shown())).called(1);
          expect(stopwatch.countsFrom, begun.add(stopwatchLeadIn));
        });
      });

      test('stands still, with its time, while paused', () {
        run((async, cubit) {
          emitStopwatch(stopwatch);
          clearInteractions(lockScreen);
          final paused = stopwatch.pause(
            begun.add(const Duration(seconds: 13)),
          );
          emitStopwatch(paused);
          async.flushMicrotasks();
          verify(
            () => lockScreen.show(
              shown(frozen: const Duration(seconds: 10), of: paused),
            ),
          ).called(1);
        });
      });

      test('gives way to the workout when it ends', () {
        run((async, cubit) {
          emitStopwatch(stopwatch);
          clearInteractions(lockScreen);
          emitStopwatch(null);
          async.flushMicrotasks();
          verify(
            () => lockScreen.show(
              LockScreenWorkout(
                name: 'Workout w1',
                startedAt: start,
                current: 'squat now 2',
              ),
            ),
          ).called(1);
        });
      });

      test('one for a set that is gone is not shown', () {
        run((async, cubit) {
          clearInteractions(lockScreen);
          emitStopwatch(
            SetStopwatch(
              exerciseId: 'squat',
              set: (exercise: 0, set: 5),
              begunAt: begun,
            ),
          );
          async.flushMicrotasks();
          verifyNever(
            () => lockScreen.show(
              any(that: predicate<LockScreenWorkout>((w) => w.timer != null)),
            ),
          );
        });
      });
    });

    test('its buttons act at the time they were pressed', () {
      run((async, cubit) {
        final at = start.subtract(const Duration(minutes: 3));
        restActions.add(
          LockScreenRestPress(LockScreenRestAction.pause, at: at),
        );
        async.flushMicrotasks();
        verify(() => workoutCubit.pauseStopwatch(at: at)).called(1);
        restActions.add(LockScreenRestPress(LockScreenRestAction.stop, at: at));
        async.flushMicrotasks();
        verify(() => workoutCubit.stopStopwatch(at: at)).called(1);
      });
    });

    test('its buttons pause, resume and stop it', () {
      run((async, cubit) {
        restActions
          ..add(LockScreenRestPress(LockScreenRestAction.pause))
          ..add(LockScreenRestPress(LockScreenRestAction.resume))
          ..add(LockScreenRestPress(LockScreenRestAction.stop));
        async.flushMicrotasks();
        verifyInOrder([
          () => workoutCubit.pauseStopwatch(at: any(named: 'at')),
          () => workoutCubit.resumeStopwatch(at: any(named: 'at')),
          () => workoutCubit.stopStopwatch(at: any(named: 'at')),
        ]);
      });
    });

    group('its goal', () {
      final goal = begun.add(const Duration(seconds: 63));

      void verifyGoalScheduled(DateTime at) => verify(
        () => notifications.schedule(
          at,
          title: 'Goal reached',
          body: 'Plank',
          alert: RestAlert.chimeVibrate,
        ),
      ).called(1);

      test('is notified while the app is hidden, like a rest\'s end', () {
        run((async, cubit) {
          emitStopwatch(stopwatch);
          async.flushMicrotasks();
          verifyNothingScheduled();
          cubit.hidden();
          async.flushMicrotasks();
          verifyGoalScheduled(goal);
          clearInteractions(notifications);
          cubit.shown();
          async.flushMicrotasks();
          verify(notifications.cancel).called(1);
        });
      });

      test('moves with a pause and is dropped while paused or stopped', () {
        run((async, cubit) {
          cubit.hidden();
          emitStopwatch(stopwatch);
          async.flushMicrotasks();
          clearInteractions(notifications);

          emitStopwatch(
            stopwatch.pause(begun.add(const Duration(seconds: 13))),
          );
          async.flushMicrotasks();
          verify(notifications.cancel).called(1);

          emitStopwatch(
            stopwatch
                .pause(begun.add(const Duration(seconds: 13)))
                .resume(begun.add(const Duration(seconds: 23))),
          );
          async.flushMicrotasks();
          verifyGoalScheduled(goal.add(const Duration(seconds: 10)));
        });
      });

      test('is not notified without one, once reached, or without a yes', () {
        run((async, cubit) {
          cubit.hidden();
          emitStopwatch(
            SetStopwatch(exerciseId: 'squat', set: second, begunAt: begun),
          );
          async.flushMicrotasks();
          verifyNothingScheduled();

          async.elapse(const Duration(minutes: 5));
          emitStopwatch(stopwatch);
          async.flushMicrotasks();
          verifyNothingScheduled();
        });
        setWish(null);
        run((async, cubit) {
          cubit.hidden();
          emitStopwatch(stopwatch);
          async.flushMicrotasks();
          verifyNothingScheduled();
        });
      });

      test('a rest running comes first', () {
        run((async, cubit) {
          cubit.hidden();
          final rest = Rest(endsAt: start.add(const Duration(seconds: 30)));
          emitStopwatch(stopwatch, rest: rest);
          async.flushMicrotasks();
          verifyScheduled(rest.endsAt);
        });
      });
    });
  });

  group('permission', () {
    final end = start.add(const Duration(seconds: 90));

    /// Whether [cubit] would ask as a workout starts.
    bool asks(FakeAsync async, RestTimerCubit cubit) {
      bool? asked;
      unawaited(cubit.shouldAskNotify().then((value) => asked = value));
      async.flushMicrotasks();
      return asked!;
    }

    test('is asked as the first workout starts, once', () {
      setWish(null);
      askedHere = false;
      allowed = false;
      run((async, cubit) {
        expect(asks(async, cubit), isTrue);
        verifyNever(notifications.request);
        unawaited(cubit.answerNotify(allow: false));
        async.flushMicrotasks();
        askedHere = true;
        expect(asks(async, cubit), isFalse);
      });
    });

    test('a rest starting never asks', () {
      setWish(null);
      askedHere = false;
      run((async, cubit) {
        emitRest(Rest(endsAt: end, after: first));
        async.flushMicrotasks();
        verifyNever(notifications.request);
        verifyNever(notifications.markAskedHere);
      });
    });

    test('is not asked with the rest timer off', () {
      settingsState = SettingsState(
        base.copyWith(restTimer: const RestTimerSettings(enabled: false)),
      );
      askedHere = false;
      run((async, cubit) => expect(asks(async, cubit), isFalse));
    });

    test('"not now" stays on this device and stores no wish', () {
      setWish(null);
      askedHere = false;
      run((async, cubit) {
        unawaited(cubit.answerNotify(allow: false));
        async.flushMicrotasks();
        verify(notifications.markAskedHere).called(1);
        expect(wish(), isNull);
        verifyNever(() => settings.update(any()));
      });
    });

    test('a yes asks the device and is stored for the user', () {
      setWish(null);
      askedHere = false;
      run((async, cubit) {
        unawaited(cubit.answerNotify(allow: true));
        async.flushMicrotasks();
        verify(notifications.request).called(1);
        expect(wish(), isTrue);
      });
    });

    test('a device refusal leaves the wish, so a device that allows it '
        'still notifies', () {
      setWish(null);
      askedHere = false;
      requestGrants = false;
      run((async, cubit) {
        unawaited(cubit.answerNotify(allow: true));
        async.flushMicrotasks();
        expect(wish(), isTrue);
      });
      // The other device, where it is allowed.
      allowed = true;
      workoutState = ActiveWorkoutState(
        status: WorkoutStatus.active,
        workout: squats,
      );
      run((async, cubit) {
        emitRest(Rest(endsAt: end));
        cubit.hidden();
        async.flushMicrotasks();
        verifyScheduled(end, body: 'squat 2');
      });
    });

    test('a yes from another device asks here in the app first, '
        'never the system on its own', () {
      allowed = false;
      askedHere = false;
      run((async, cubit) {
        expect(asks(async, cubit), isTrue);
        verifyNever(notifications.request);
      });
    });

    test('with no wish, a device that allows it already is a yes without '
        'asking', () {
      setWish(null);
      askedHere = false;
      run((async, cubit) {
        expect(asks(async, cubit), isFalse);
        expect(wish(), isTrue);
        verify(notifications.markAskedHere).called(1);
        expect(asks(async, cubit), isFalse);
      });
    });

    test('with no wish, a device that does not allow it is asked in the '
        'app', () {
      setWish(null);
      askedHere = false;
      allowed = false;
      run((async, cubit) {
        expect(asks(async, cubit), isTrue);
        expect(wish(), isNull);
        verifyNever(notifications.request);
      });
    });

    test('a yes on a device that allows it asks nothing', () {
      askedHere = false;
      run((async, cubit) => expect(asks(async, cubit), isFalse));
    });

    test('a device asked before is not asked again', () {
      setWish(null);
      run((async, cubit) => expect(asks(async, cubit), isFalse));
    });

    test('a no is never asked about', () {
      setWish(false);
      askedHere = false;
      run((async, cubit) => expect(asks(async, cubit), isFalse));
    });

    test('the settings switch stores the wish and asks the device', () {
      setWish(null);
      run((async, cubit) {
        unawaited(cubit.setNotify(true));
        async.flushMicrotasks();
        verify(notifications.request).called(1);
        expect(wish(), isTrue);
        unawaited(cubit.setNotify(false));
        async.flushMicrotasks();
        expect(wish(), isFalse);
      });
    });
  });
}
