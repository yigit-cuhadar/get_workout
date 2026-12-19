import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_health/forge_health.dart';
import 'package:forge_purchases/forge_purchases.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/calendar/presentation/calendar_cubit.dart';
import '../../features/profile/domain/obstacle.dart';
import '../../features/profile/presentation/profile_cubit.dart';
import '../../features/programs/presentation/program_list_cubit.dart';
import '../../features/recovery/presentation/recovery_card.dart';
import '../../features/settings/domain/user_settings.dart';
import '../../features/settings/presentation/settings_cubit.dart';
import '../../features/strength/domain/strength.dart';
import '../../features/strength/presentation/exercise_strength_cubit.dart';
import '../../features/subscription/subscription_module.dart';
import '../../features/today/presentation/today_page.dart';
import '../../features/volume/presentation/volume_cubit.dart';
import '../../features/workout/presentation/active_workout_cubit.dart';
import '../../features/workout/presentation/rest_timer_cubit.dart';
import '../../features/workout/presentation/start_workout.dart';
import '../router.dart';
import 'capture_handshake.dart';
import 'capture_health.dart';
import 'store_capture.dart';

/// The request of a launch by `tool/store/capture.sh`, once [takeStoreCapture]
/// found one.
String? _request;

/// Takes the store capture's request for this launch, if the host left one,
/// and hides the debug banner for it. Before `runApp`, in debug builds only:
/// called under `kDebugMode`, so a release build holds none of it.
Future<void> takeStoreCapture() async {
  WidgetsFlutterBinding.ensureInitialized();
  _request = await (await _handshake()).takeRun();
  if (_request != null) WidgetsApp.debugAllowBannerOverride = false;
}

/// Takes the store screenshots with `tool/store/capture.sh` when
/// [takeStoreCapture] found a request.
Future<void> startStoreCapture(GoRouter router) async {
  final request = _request;
  if (request == null) return;
  // Before any calendar asks for it.
  final health = sl<HealthSteps>();
  await sl.unregister<HealthSteps>();
  sl.registerSingleton<HealthSteps>(CaptureHealth(health));
  try {
    await runCapture(request, AppCapture(router), await _handshake());
  } on Object catch (error, stack) {
    Log.e('capture', 'store capture stopped', error, stack);
  }
}

Future<CaptureHandshake> _handshake() async => CaptureHandshake(
  Directory(
    '${(await getApplicationDocumentsDirectory()).path}/$captureFolder',
  ),
);

/// The app's side of the capture, on the demo account `tool/seed_demo.dart`
/// writes: screens opened through the router, and what a user would tap
/// done through the cubits.
class AppCapture implements CaptureScreens {
  AppCapture(this._router);

  final GoRouter _router;

  static const _benchPress = 'ex_barbell_bench_press';
  static const _timeout = Duration(minutes: 2);

  /// The most rest left when the host is asked for the lock screen: the
  /// host captures at 55 s, so it has some 20 s or more to lock the device.
  static const _restShown = Duration(seconds: 90);

  @override
  Future<String> signedInUid() async {
    final state = await _until(sl<AuthCubit>(), (s) => s is Authenticated);
    return guestUid((state as Authenticated).user);
  }

  @override
  Future<void> prepare() async {
    final uid = await signedInUid();
    // The seed completes onboarding.
    await _until(sl<ProfileCubit>(), (s) => s.uid == uid && s.pastOnboarding);
    final settings = sl<SettingsCubit>();
    final loaded = await _until(settings, (s) => s.loaded);
    await settings.update(
      loaded.settings.copyWith(muscleHintPlays: muscleHintLimit),
    );
    // A settings update never writes the seen tips.
    for (final tip in Tip.values) {
      await settings.tipSeen(tip);
    }
    await _until(settings, (s) => s.settings.seenTips.containsAll(Tip.values));
    final entitlement = sl<EntitlementCubit>();
    await _until(entitlement, (s) => s is! EntitlementUnknown);
    if (!entitlement.isActive) {
      // The monthly plan has no trial, so no trial reminder is scheduled.
      final bought = await sl<FakePurchasesRepository>().purchase(
        fakePlans.first,
      );
      if (bought.failureOrNull case final failure?) {
        throw StateError('Premium not bought: ${failure.message}');
      }
      await _until(entitlement, (s) => s is EntitlementActive);
    }
    final workout = sl<ActiveWorkoutCubit>();
    final current = await _until(
      workout,
      (s) => s.status != WorkoutStatus.loading,
    );
    if (current.inProgress) await workout.discard();
    // The one the last lock screen left open ended itself if four hours
    // passed (the host's seed removes it): no bar for its summary.
    workout.summaryShown();
    final rest = sl<RestTimerCubit>();
    if (await rest.shouldAskNotify()) await rest.answerNotify(allow: false);
  }

  @override
  Future<DateTime?> show(Shot shot) async {
    switch (shot) {
      case Shot.plan:
        sl<OnboardingObstacle>().value = Obstacle.dontKnowWhat;
        // A new guest is sent to the plan by the seed, before the obstacle
        // was set: away and back builds it again with it.
        _router.go(Routes.today);
        await _element((widget) => widget is TodayPage);
        _router.go(Routes.afterOnboarding);
      case Shot.today:
        _router.go(Routes.today);
        await _showRecovery(await _element((widget) => widget is TodayPage));
      case Shot.progress:
        _router.go(Routes.progress);
      case Shot.calendar:
        _router.go(Routes.calendar);
        if (calendarShowsLastMonth(DateTime.now())) {
          // Its user arriving shows today's month again.
          final calendar = await _provided<CalendarCubit>();
          await _until(calendar, (s) => s.status == CalendarStatus.ready);
          calendar.move(-1);
        }
      case Shot.volume:
        _router.go(Routes.volume);
        // Last week is whole on every weekday and with either first
        // weekday, as the figure drawn over this page is.
        final volume = await _provided<VolumeCubit>();
        await _until(volume, (s) => s.status == VolumeStatus.ready);
        volume.previousWeek();
        await _until(
          volume,
          (s) => s.status == VolumeStatus.ready && !s.isThisWeek,
        );
      case Shot.strength:
        _router.go(Routes.strengthExercise(_benchPress));
        // Its user arriving chooses two weeks again.
        final strength = await _provided<ExerciseStrengthCubit>();
        await _until(strength, (s) => s.status == ExerciseStrengthStatus.ready);
        strength.selectRange(StrengthRange.months6);
      case Shot.exerciseBench:
        _router.go(Routes.exercise(_benchPress));
      case Shot.lock:
        return _restRunning();
    }
    return null;
  }

  /// Today's program day started, its first exercise's two warm-ups and
  /// first working set logged; the end of the rest after it.
  Future<DateTime> _restRunning() async {
    _router.go(Routes.today);
    final programs = await _until(
      sl<ProgramListCubit>(),
      (s) => s.active != null && s.program(s.active!.programId) != null,
    );
    final active = programs.active!;
    final today = await _element((widget) => widget is TodayPage);
    final workout = sl<ActiveWorkoutCubit>();
    // It returns once the workout page closes.
    unawaited(
      startProgramDay(
        today,
        programs.program(active.programId)!,
        active.nextDayIndex,
      ),
    );
    await _until(workout, (s) => s.status == WorkoutStatus.active);
    const working = (exercise: 0, set: 2);
    for (var set = 0; set <= working.set; set++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      workout.toggleDone((exercise: working.exercise, set: set));
    }
    var rest = (await _until(workout, (s) => s.rest?.after == working)).rest!;
    // The host captures with under a minute left: nobody waits for the
    // rest of it. One step a second: of several sent at once the lock
    // screen can keep an earlier one.
    while (rest.endsAt.difference(DateTime.now()) > _restShown) {
      await Future<void>.delayed(const Duration(seconds: 1));
      workout.shortenRest();
      rest = workout.state.rest!;
    }
    return rest.endsAt;
  }

  Future<S> _until<S>(BlocBase<S> cubit, bool Function(S) test) async =>
      test(cubit.state)
      ? cubit.state
      : await cubit.stream.firstWhere(test).timeout(_timeout);

  /// The [T] a page on screen provides, once it is built.
  Future<T> _provided<T extends StateStreamableSource<Object?>>() async {
    final provider = await _element((widget) => widget is BlocProvider<T>);
    T? found;
    void visit(Element element) {
      if (found != null) return;
      try {
        found = element.read<T>();
      } on ProviderNotFoundException {
        // Still above the provider's scope.
        element.visitChildren(visit);
      }
    }

    provider.visitChildren(visit);
    return found ?? (throw StateError('No $T below its provider'));
  }

  /// [page]'s list left at its top, so today's workout card shows whole
  /// under the title, once its cards have loaded; where the Recovery card's
  /// last line would then be under the tab bar, scrolled just far enough to
  /// show it.
  static Future<void> _showRecovery(Element page) async {
    await Future<void>.delayed(const Duration(seconds: 2));
    final card = _first(page, (element) => element.widget is RecoveryCard);
    if (card == null) throw StateError('No Recovery card on the page');
    final box = card.renderObject!;
    // The composer continues a card whose bottom padding the tab bar hides.
    final shown =
        RenderAbstractViewport.of(box).getOffsetToReveal(box, 1).offset - 12;
    final position = Scrollable.of(card).position;
    position.jumpTo(shown.clamp(0, position.maxScrollExtent));
  }

  /// The first element under [root] passing [test], depth first.
  static Element? _first(Element root, bool Function(Element element) test) {
    Element? found;
    void visit(Element element) {
      if (found != null) return;
      if (test(element)) {
        found = element;
      } else {
        element.visitChildren(visit);
      }
    }

    root.visitChildren(visit);
    return found;
  }

  /// The first element in the tree whose widget passes [test], once a
  /// frame has built one.
  Future<Element> _element(bool Function(Widget widget) test) async {
    final waited = Stopwatch()..start();
    while (true) {
      await WidgetsBinding.instance.endOfFrame;
      final root = WidgetsBinding.instance.rootElement;
      final found = root == null
          ? null
          : _first(root, (element) => test(element.widget));
      if (found case final element?) return element;
      if (waited.elapsed > _timeout) throw StateError('Not on screen');
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }
}
