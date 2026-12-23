import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_auth/forge_auth.dart';
import 'package:forge_core/forge_core.dart';

import '../../analytics/domain/analytics.dart';
import '../../calculators/domain/calculation.dart';
import '../../calculators/domain/calculators_usecases.dart';
import '../../calculators/domain/plates.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../programs/domain/program.dart';
import '../../programs/domain/program_usecases.dart' show WatchPremium;
import '../../programs/presentation/program_list_cubit.dart';
import '../../settings/domain/settings_usecases.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/exercise_stats.dart';
import '../domain/rest.dart';
import '../domain/set_logging.dart';
import '../domain/set_selection.dart';
import '../domain/set_stopwatch.dart';
import '../domain/warmups.dart';
import '../domain/workout.dart';
import '../domain/workout_editing.dart' as editing;
import '../domain/workout_end_notice.dart';
import '../domain/workout_repository.dart';
import '../domain/workout_usecases.dart';
import '../domain/progression.dart';
import '../domain/progression_card.dart';
import '../domain/progression_step.dart';
import 'workout_editor.dart';

enum WorkoutStatus {
  /// The signed-in user's workout in progress is being looked for.
  loading,

  /// No workout in progress.
  none,

  /// A workout is open; it is in progress only once it is not empty (see
  /// [ActiveWorkoutState.inProgress]).
  active,
  finishing,

  /// Stored; [ActiveWorkoutState.summary] tells how it went.
  finished,
}

/// Whether a workout started, and how many of its program day's exercises
/// were left out as no longer available.
typedef WorkoutStart = ({bool started, int skipped});

class ActiveWorkoutState extends Equatable implements EditedWorkout {
  const ActiveWorkoutState({
    this.status = WorkoutStatus.loading,
    this.workout,
    this.rest,
    this.stopwatch,
    this.stats = const {},
    this.invalidSet,
    this.summary,
    this.failure,
    this.restored,
    this.keptEnd,
    this.localUnreadable = false,
    this.savingProgram = false,
    this.savedProgramId,
    this.dayChanges,
    this.updatingDay = false,
    this.dayUpdated = false,
    this.picked,
    this.asking = const [],
    this.panelAsks = false,
    this.askingWithRest = false,
    this.entryWaitsForRest = false,
    this.doneSetPicked = false,
    this.warmupsAdded = false,
    this.weightUnit,
    this.warmupSteps = const [],
    this.selfEnded = false,
    this.workoutCount,
    this.progressionMode = ProgressionMode.suggest,
    this.premium,
    this.offers = const {},
    this.choices = const ProgressionChoices(),
  });

  final WorkoutStatus status;

  /// In progress, or once [WorkoutStatus.finished] as stored.
  @override
  final Workout? workout;

  /// The rest of the workout in progress, also once it is over (until the
  /// next one replaces it).
  final Rest? rest;

  /// The stopwatch timing a duration set of the workout in progress.
  final SetStopwatch? stopwatch;

  /// The stats of the workout's exercises that have arrived; null when an
  /// exercise has none yet.
  @override
  final Map<String, ExerciseStats?> stats;

  @override
  final SetRef? invalidSet;
  final WorkoutSummary? summary;

  /// Finishing or saving as a program failed; tell the user, then call
  /// [ActiveWorkoutCubit.failureShown].
  final Failure? failure;

  /// The server refused a finished workout, now in progress again; tell
  /// the user its name, then call [ActiveWorkoutCubit.restoredShown].
  final String? restored;

  /// When [workout] had ended, while it is one the server refused, so back
  /// in progress though nobody may be training; null for any other.
  final DateTime? keptEnd;

  /// How long [workout] has run at [now]; one the server refused, how long
  /// it ran.
  Duration elapsedAt(DateTime now) =>
      (keptEnd ?? now).difference(workout!.startedAt);

  /// Workouts kept on the device could not be read and were set aside; tell
  /// the user, then call [ActiveWorkoutCubit.localUnreadableShown].
  final bool localUnreadable;
  final bool savingProgram;

  /// The program the finished workout was saved as.
  final String? savedProgramId;

  /// The items the finished program-day workout would give its day, null
  /// when it did the day as planned (see `changedProgramDay`).
  final List<ProgramItem>? dayChanges;
  final bool updatingDay;

  /// The program day took [dayChanges].
  final bool dayUpdated;

  @override
  final SetSelection? picked;
  @override
  final List<int> asking;
  @override
  final bool panelAsks;
  @override
  final bool askingWithRest;

  /// The last tick started the rest and left a set to do, so that set's
  /// values wait until the rest is over (see [workoutPanel]): while it
  /// runs, the panel shows the rest. Picking a set or adding one shows it
  /// at once.
  final bool entryWaitsForRest;

  /// A set was picked while every set was done, so the panel shows it
  /// instead of offering to finish (see [workoutPanel]); until a set is
  /// to do again or the app starts anew.
  final bool doneSetPicked;

  /// Warm-ups were added to this workout automatically, which its tip
  /// tells.
  final bool warmupsAdded;

  /// The user's, which warm-ups are suggested in (see [suggestedValues]);
  /// null until their settings arrive, and warm-ups suggest no ramp.
  final WeightUnit? weightUnit;

  /// The user's warm-up sets that warm-ups' suggestions follow by position
  /// ([WarmupSettings.rampSteps]); set with [weightUnit].
  final List<WarmupStep> warmupSteps;

  /// The finished workout ended itself, left open past
  /// [workoutIdleLimit]: its summary opens by itself and offers Edit.
  final bool selfEnded;

  /// The user's finished workouts with the one just finished; null while
  /// none is or when the server could not count them.
  final int? workoutCount;

  /// The user's progression setting and whether they have Premium (null
  /// while unknown), as the cubit last saw them.
  final ProgressionMode progressionMode;
  final bool? premium;

  /// Today's target and step for each exercise of the workout, by exercise
  /// id, that has one; none while progression is off.
  final Map<String, ProgressionOffer> offers;

  /// What the user did about the offers in this workout.
  final ProgressionChoices choices;

  /// The set whose row is open: the selected one, but none once the last
  /// set was ticked, until a done one is picked.
  SetRef? get openSet {
    final selected = selection;
    final set = selected?.set;
    if (selected == null || set == null) return null;
    final ref = (exercise: selected.exercise, set: set);
    return workout!.hasUndoneSets || doneSetPicked ? ref : null;
  }

  /// A workout is in progress (or being finished), so another cannot start.
  /// An empty one is not ([Workout.isEmpty]): it is not kept, shows nowhere
  /// and another simply replaces it.
  bool get inProgress =>
      (status == WorkoutStatus.active || status == WorkoutStatus.finishing) &&
      !(workout?.isEmpty ?? true);

  /// The working sets of the exercise's latest workout.
  List<WorkoutSet> _lastSets(int exercise) {
    final id = workout?.exercises.elementAtOrNull(exercise)?.exerciseId;
    return stats[id]?.last?.sets ?? const [];
  }

  /// The target auto-fill puts in the place of last time's sets for
  /// [exercise], null while it does not apply.
  ProgressionTarget? _autoTarget(int exercise) {
    final id = workout?.exercises.elementAtOrNull(exercise)?.exerciseId;
    final offer = offers[id];
    return id != null &&
            autoFills(
              mode: progressionMode,
              premium: premium,
              exerciseId: id,
              offer: offer,
              choices: choices,
            )
        ? offer!.target
        : null;
  }

  @override
  WorkoutSet? lastTime(SetRef ref) => lastTimeSet(
    workout!.exercises[ref.exercise],
    ref.set,
    _lastSets(ref.exercise),
  );

  @override
  SetValues suggestion(SetRef ref) => suggestedValues(
    workout!.exercises[ref.exercise],
    ref.set,
    switch (_autoTarget(ref.exercise)) {
      final target? => targetSets(target),
      null => _lastSets(ref.exercise),
    },
    ramp: switch (weightUnit) {
      final unit? => (unit: unit, steps: warmupSteps),
      null => null,
    },
    lastFirst: _autoTarget(ref.exercise) != null,
  );

  ActiveWorkoutState copyWith({
    WorkoutStatus? status,
    Workout? Function()? workout,
    Rest? Function()? rest,
    SetStopwatch? Function()? stopwatch,
    Map<String, ExerciseStats?>? stats,
    SetRef? Function()? invalidSet,
    WorkoutSummary? Function()? summary,
    Failure? Function()? failure,
    String? Function()? restored,
    DateTime? Function()? keptEnd,
    bool? localUnreadable,
    bool? savingProgram,
    String? Function()? savedProgramId,
    List<ProgramItem>? Function()? dayChanges,
    bool? updatingDay,
    bool? dayUpdated,
    SetSelection? Function()? picked,
    List<int>? asking,
    bool? panelAsks,
    bool? askingWithRest,
    bool? entryWaitsForRest,
    bool? doneSetPicked,
    bool? warmupsAdded,
    WeightUnit? Function()? weightUnit,
    List<WarmupStep>? warmupSteps,
    bool? selfEnded,
    int? Function()? workoutCount,
    ProgressionMode? progressionMode,
    bool? Function()? premium,
    Map<String, ProgressionOffer>? offers,
    ProgressionChoices? choices,
  }) => ActiveWorkoutState(
    status: status ?? this.status,
    workout: workout != null ? workout() : this.workout,
    rest: rest != null ? rest() : this.rest,
    stopwatch: stopwatch != null ? stopwatch() : this.stopwatch,
    stats: stats ?? this.stats,
    invalidSet: invalidSet != null ? invalidSet() : this.invalidSet,
    summary: summary != null ? summary() : this.summary,
    failure: failure != null ? failure() : this.failure,
    restored: restored != null ? restored() : this.restored,
    keptEnd: keptEnd != null ? keptEnd() : this.keptEnd,
    localUnreadable: localUnreadable ?? this.localUnreadable,
    savingProgram: savingProgram ?? this.savingProgram,
    savedProgramId: savedProgramId != null
        ? savedProgramId()
        : this.savedProgramId,
    dayChanges: dayChanges != null ? dayChanges() : this.dayChanges,
    updatingDay: updatingDay ?? this.updatingDay,
    dayUpdated: dayUpdated ?? this.dayUpdated,
    picked: picked != null ? picked() : this.picked,
    asking: asking ?? this.asking,
    panelAsks: panelAsks ?? this.panelAsks,
    askingWithRest: askingWithRest ?? this.askingWithRest,
    entryWaitsForRest: entryWaitsForRest ?? this.entryWaitsForRest,
    doneSetPicked: doneSetPicked ?? this.doneSetPicked,
    warmupsAdded: warmupsAdded ?? this.warmupsAdded,
    weightUnit: weightUnit != null ? weightUnit() : this.weightUnit,
    warmupSteps: warmupSteps ?? this.warmupSteps,
    selfEnded: selfEnded ?? this.selfEnded,
    workoutCount: workoutCount != null ? workoutCount() : this.workoutCount,
    progressionMode: progressionMode ?? this.progressionMode,
    premium: premium != null ? premium() : this.premium,
    offers: offers ?? this.offers,
    choices: choices ?? this.choices,
  );

  @override
  List<Object?> get props => [
    status,
    workout,
    rest,
    stopwatch,
    stats,
    invalidSet,
    summary,
    failure,
    restored,
    keptEnd,
    localUnreadable,
    savingProgram,
    savedProgramId,
    dayChanges,
    updatingDay,
    dayUpdated,
    picked,
    asking,
    panelAsks,
    askingWithRest,
    entryWaitsForRest,
    doneSetPicked,
    warmupsAdded,
    weightUnit,
    warmupSteps,
    selfEnded,
    workoutCount,
    progressionMode,
    premium,
    offers,
    choices,
  ];
}

/// The notice that [workout] ended itself: stored at [lastSetAt], or,
/// with none, discarded.
typedef WorkoutEndText = ({String title, String body}) Function(
  Workout workout,
  DateTime? lastSetAt,
);

/// The workout in progress of whoever is signed in, for the whole app: one
/// at a time, kept on the device after every change and brought back on the
/// next launch. On every user change it starts over with that user's own,
/// so one user's workout never shows for another.
///
/// A finished workout stays on the device until the server confirms it; one
/// the server refuses comes back as the workout in progress. Stats computed
/// from what the device knew are rebuilt from the workouts once online.
///
/// Ticking a set starts its rest under the user's rest timer settings; see
/// [_restAfterEdit]. Only this workout has rests; editing a stored one
/// does not.
class ActiveWorkoutCubit extends Cubit<ActiveWorkoutState>
    with WorkoutEditor<ActiveWorkoutState>
    implements RunningWorkout {
  ActiveWorkoutCubit({
    required WatchAuthUser watchAuthUser,
    required this._loadLocal,
    required this._keepLocal,
    required this._newWorkoutId,
    required this._watchStats,
    required this._finishWorkout,
    required this._confirmStored,
    required this._rebuildStats,
    required this._saveAsProgram,
    required this._updateProgramDay,
    required this._programs,
    required this._catalogue,
    required this._settingsCubit,
    required this._saveStep,
    required WatchPremium watchPremium,
    required this._loadPlates,
    required this._scheduleEndNotice,
    required this._cancelEndNotice,
    required this._endText,
    required this._analytics,
    DateTime Function()? clock,
    this.retryDelay = const Duration(minutes: 1),
  }) : _clock = clock ?? DateTime.now,
       super(const ActiveWorkoutState()) {
    _userSubscription = watchAuthUser()
        .map((user) => user?.id)
        .distinct()
        .listen(_onUser);
    _catalogueSubscription = _catalogue.stream.listen((_) {
      _catalogueChanged = true;
      if (!isClosed) emit(state);
    });
    _premiumSubscription = watchPremium().listen((premium) {
      _premium = premium;
      if (!isClosed) emit(state);
    });
    _settingsSubscription = _settingsCubit.stream.listen((_) {
      if (!isClosed) _applySettings();
    });
  }

  final LoadLocalWorkouts _loadLocal;
  final KeepLocalWorkouts _keepLocal;
  final NewWorkoutId _newWorkoutId;
  final WatchExerciseStats _watchStats;
  final FinishWorkout _finishWorkout;
  final ConfirmStoredWorkout _confirmStored;
  final RebuildExerciseStats _rebuildStats;
  final SaveWorkoutAsProgram _saveAsProgram;
  final UpdateProgramDay _updateProgramDay;
  final ProgramListCubit _programs;
  final ExerciseCatalogueCubit _catalogue;
  final SettingsCubit _settingsCubit;
  final SaveProgressionStep _saveStep;
  final LoadPlates _loadPlates;
  final ScheduleWorkoutEndNotice _scheduleEndNotice;
  final CancelWorkoutEndNotice _cancelEndNotice;
  final WorkoutEndText _endText;
  final Analytics _analytics;
  final DateTime Function() _clock;

  /// When a set of the workout in progress was last ticked done, null
  /// before any; for one the server refused, when it had ended (see
  /// [ActiveWorkoutState.keptEnd]). Kept on the device only.
  DateTime? _lastSetAt;

  /// Ends the workout in progress once it has been left
  /// [workoutIdleLimit]; see [_followIdle].
  Timer? _idleTimer;

  /// The notice now scheduled, so an edit that changes nothing of it
  /// does not schedule it again.
  EndNotice? _notice;

  /// How long to wait before syncing again after the server could not be
  /// asked, and before following failed stats again.
  final Duration retryDelay;

  /// The plates to load on a [barKg] bar from [plates] for the set's
  /// [targetKg], for its plate breakdown.
  Calculation<PlateLoad> loadPlates(
    double targetKg, {
    required double barKg,
    required List<Plate> plates,
  }) => _loadPlates(targetKg: targetKg, barKg: barKg, plates: plates);
  late final StreamSubscription<String?> _userSubscription;
  late final StreamSubscription<bool?> _premiumSubscription;
  late final StreamSubscription<ExerciseCatalogueState> _catalogueSubscription;

  /// Whether the user has Premium; null while unknown.
  bool? _premium;
  late final StreamSubscription<SettingsState> _settingsSubscription;

  /// As every screen shows it, with what the user changed before their
  /// settings were loaded.
  RestTimerSettings get _restTimer => _settingsCubit.state.settings.restTimer;

  /// The user's settings once they are loaded; until then no warm-up is
  /// added automatically.
  UserSettings? get _settings =>
      _settingsCubit.state.loaded ? _settingsCubit.state.settings : null;
  final _statsSubscriptions = <String, StreamSubscription<ExerciseStats?>>{};

  /// How often the stats of each exercise of the workout in progress failed;
  /// [_statsRetry] follows them again, up to [maxStatsRetries] times each.
  final _statsFailures = <String, int>{};
  Timer? _statsRetry;
  String? _uid;

  /// The user [releaseUser] let go of.
  String? _released;

  /// What the device keeps for [_uid]; null until loaded, and while it
  /// cannot be read nothing is kept.
  LocalWorkouts? _local;

  /// The user a sync runs for, and whether another was asked for meanwhile.
  String? _syncing;
  bool _syncAgain = false;
  Timer? _retry;

  /// The exercise whose stats a sync is rebuilding, and whether a write to
  /// them started meanwhile: the rebuild may have read before it and
  /// written after it, so it is done again.
  String? _rebuilding;
  bool _rebuildOutdated = false;

  /// Counts finishes, whose stats writes a rebuild may have crossed.
  int _finishes = 0;

  /// How long starting a program day waits for the catalogue.
  static const catalogueWait = Duration(seconds: 10);

  /// How long a program day that ended itself waits for the programs, which
  /// at a launch arrive after the workout, so that its program moves on.
  static const programsWait = Duration(seconds: 5);

  static const maxStatsRetries = 5;

  @override
  WarmupSettings? get warmupSettings => _settings?.warmups;

  @override
  Map<String, Exercise> get knownExercises => switch (_catalogue.state) {
    CatalogueReady(:final exercises) => {for (final e in exercises) e.id: e},
    _ => const {},
  };

  void _applySettings() {
    final settings = _settings;
    emit(
      state.copyWith(
        weightUnit: () => settings?.weightUnit,
        warmupSteps: settings?.warmups.rampSteps ?? const [],
        asking: _asksEffort ? null : const [],
      ),
    );
  }

  Future<void> _onUser(String? uid) async {
    if (uid != null) _released = null;
    _uid = uid;
    _local = null;
    _retry?.cancel();
    _stopStats();
    emit(
      ActiveWorkoutState(
        status: uid == null ? WorkoutStatus.none : WorkoutStatus.loading,
      ),
    );
    _applySettings();
    if (uid == null) return;
    final result = await _loadLocal(uid);
    if (isClosed || _uid != uid || state.status != WorkoutStatus.loading) {
      return;
    }
    // Set aside by the store; what is kept from now on starts empty.
    final kept = result.valueOrNull ?? const LocalWorkouts();
    // An empty one kept by an older version is no workout in progress.
    final local = kept.draft?.isEmpty ?? false
        ? kept.copyWith(draft: () => null, rest: () => null)
        : kept;
    _local = local;
    // A refused one whose end an older version did not keep: now, but no
    // later than an untouched workout would have ended.
    final noteEnd =
        local.lastSetAt == null && local.refused.contains(local.draft?.id);
    final now = _clock();
    final latest = local.draft?.startedAt.add(workoutIdleLimit);
    _lastSetAt = !noteEnd
        ? local.lastSetAt
        : latest!.isBefore(now)
        ? latest
        : now;
    if (result.failureOrNull case final failure?) {
      Log.e('workout', 'kept workouts unreadable: ${failure.message}');
      emit(state.copyWith(localUnreadable: true));
    }
    _emitWorkout(
      local.draft,
      status: local.draft == null ? WorkoutStatus.none : WorkoutStatus.active,
      rest: () => local.rest,
      stopwatch: () => local.stopwatch,
      picked: local.picked,
      choices: local.progression,
    );
    if (noteEnd) _keep();
    _followIdle();
    unawaited(_sync(uid));
  }

  /// Stops keeping and syncing [uid]'s workouts, as if they signed out,
  /// while their account is being deleted, so nothing of theirs is written
  /// after the server deleted it. [resumeUser] undoes it when the deletion
  /// did not happen.
  Future<void> releaseUser(String uid) async {
    if (_uid != uid) return;
    _released = uid;
    await _onUser(null);
  }

  /// Follows the user [releaseUser] let go again, unless another signed in
  /// meanwhile.
  Future<void> resumeUser() async {
    final uid = _released;
    _released = null;
    if (uid != null && _uid == null) await _onUser(uid);
  }

  /// Starts an empty workout named [name]; false while another is in
  /// progress. It is not in progress itself until an exercise is added.
  bool startFree(String name) => _start(
    WorkoutSource.free,
    (id, now) => Workout(id: id, startedAt: now, name: name),
  );

  /// Starts an empty workout named [name] with [exercise] in it, named in
  /// [language]; false while another is in progress.
  bool startWith(Exercise exercise, String name, String language) => _start(
    WorkoutSource.free,
    (id, now) => Workout(
      id: id,
      startedAt: now,
      name: name,
      exercises: [
        switch ((editing.exerciseFor(exercise, language), warmupSettings)) {
          (final added, final settings?) => warmedUp(added, const [], settings),
          (final added, null) => added,
        },
      ],
    ),
  );

  /// Whether [program]'s days may be started now; see [programAccess].
  ProgramAccess access(Program program) => _programs.state.access(program);

  /// Starts day [dayIndex] of [program] with its items as goals, named
  /// [name], exercise names in [language], once the catalogue knows every
  /// item's exercise (custom ones included) and [access] is open (waiting,
  /// like for the catalogue, for a premium status that may still be on its
  /// way, e.g. right after the paywall). Items whose exercise is gone are
  /// left out and counted in [WorkoutStart.skipped]; nothing starts while
  /// another workout is in progress, the catalogue does not load, the
  /// program needs premium the user does not have, or none of the day's
  /// exercises is available.
  Future<WorkoutStart> startProgramDay(
    Program program,
    int dayIndex, {
    required String name,
    required String language,
  }) async {
    const notStarted = (started: false, skipped: 0);
    if (program.id == null || dayIndex < 0 || dayIndex >= program.days.length) {
      return notStarted;
    }
    if (access(program) != ProgramAccess.open) {
      try {
        await _programs.stream
            .firstWhere((state) => state.access(program) == ProgramAccess.open)
            .timeout(catalogueWait);
      } on Object {
        return notStarted;
      }
    }
    final ids = [
      for (final item in program.days[dayIndex].items) item.exerciseId,
    ];
    bool knowsAll(ExerciseCatalogueState state) =>
        state is CatalogueReady && ids.every(state.knows);
    if (!knowsAll(_catalogue.state)) {
      try {
        await _catalogue.stream.firstWhere(knowsAll).timeout(catalogueWait);
      } on Object {
        return notStarted;
      }
    }
    // Whether to add warm-ups is the user's choice: wait for it.
    if (_settings == null) {
      await _settingsCubit.firstRead.timeout(catalogueWait, onTimeout: () {});
    }
    if (isClosed) return notStarted;
    final settings = _settings;
    final catalogue = knownExercises;
    final started = _start(
      WorkoutSource.program,
      (id, now) => editing.workoutFromProgramDay(
        id: id,
        startedAt: now,
        name: name,
        program: program,
        dayIndex: dayIndex,
        catalogue: catalogue,
        language: language,
        warmups: settings?.warmups,
      ),
      allowEmpty: false,
    );
    return (
      started: started,
      skipped: started
          ? ids.where((id) => !catalogue.containsKey(id)).length
          : 0,
    );
  }

  bool _start(
    WorkoutSource source,
    Workout Function(String id, DateTime now) build, {
    bool allowEmpty = true,
  }) {
    final uid = _uid;
    final open =
        state.status == WorkoutStatus.none ||
        (state.status == WorkoutStatus.active && !state.inProgress);
    if (uid == null || _local == null || !open) return false;
    final workout = build(_newWorkoutId(uid), _clock());
    if (!allowEmpty && workout.exercises.isEmpty) return false;
    _emitWorkout(
      workout,
      status: WorkoutStatus.active,
      // A new workout has warm-ups only when they were added to it.
      warmupsAdded: workout.exercises.any((e) => e.sets.any((s) => s.isWarmup)),
    );
    _lastSetAt = null;
    _keep();
    _followIdle();
    unawaited(_analytics.workoutStart(source));
    return true;
  }

  /// The workout page opened, anew after it was left: it goes on where the
  /// user left it, as what they picked stays (kept on the device, so also
  /// after a relaunch). The set bar's question goes when its tick started no
  /// rest.
  void pageOpened() {
    final dropsQuestion = state.panelAsks && !state.askingWithRest;
    if (state.invalidSet == null && !dropsQuestion) return;
    emit(
      state.copyWith(
        invalidSet: () => null,
        panelAsks: dropsQuestion ? false : null,
      ),
    );
  }

  /// Ends the open workout when the user leaves it while it is empty; one
  /// in progress stays, minimized.
  Future<void> leave() async {
    if (state.status == WorkoutStatus.active && !state.inProgress) {
      await _discard();
    }
  }

  /// Throws the workout in progress away, as the user asked.
  Future<void> discard() async {
    if (state.inProgress && state.status == WorkoutStatus.active) {
      unawaited(_analytics.workoutDiscard());
    }
    await _discard();
  }

  Future<void> _discard() async {
    final uid = _uid;
    if (uid == null || state.status != WorkoutStatus.active) return;
    _emitWorkout(null, status: WorkoutStatus.none, rest: () => null);
    _lastSetAt = null;
    _keep();
    _followIdle();
    unawaited(_sync(uid));
  }

  /// Ticks the set done, its empty values taken from
  /// [ActiveWorkoutState.suggestion]; one that still lacks values stays
  /// undone and is marked as [ActiveWorkoutState.invalidSet]. A done set is
  /// unticked. Rests follow in [edit].
  @override
  void toggleDone(SetRef ref) {
    if (state.status != WorkoutStatus.active || !hasSet(ref)) return;
    final toggled = toggledSet(ref);
    if (toggled == null) {
      emit(state.copyWith(invalidSet: () => ref));
      return;
    }
    applyToggled(ref, toggled);
  }

  /// Adds [restExtension] to the running rest.
  void extendRest() {
    final rest = state.rest;
    final now = _clock();
    if (state.status != WorkoutStatus.active ||
        rest == null ||
        !rest.runsAt(now)) {
      return;
    }
    emit(state.copyWith(rest: () => rest.extendedAt(now)));
    _keep();
  }

  /// Takes [restExtension] off the running rest, ending it when less is
  /// left.
  void shortenRest() {
    final rest = state.rest;
    final now = _clock();
    if (state.status != WorkoutStatus.active ||
        rest == null ||
        !rest.runsAt(now)) {
      return;
    }
    emit(state.copyWith(rest: () => rest.shortenedAt(now)));
    _keep();
  }

  /// Starts timing duration set [ref] after a wait, ending a running rest:
  /// the next set has begun. A one-sided exercise is timed right, then
  /// left.
  void startStopwatch(SetRef ref) {
    final workout = state.workout;
    if (!canEdit ||
        workout == null ||
        state.stopwatch != null ||
        !hasSet(ref)) {
      return;
    }
    final exercise = workout.exercises[ref.exercise];
    if (!exercise.loggingType.isDurationBased || exercise.sets[ref.set].done) {
      return;
    }
    emit(
      state.copyWith(
        stopwatch: () => SetStopwatch(
          set: ref,
          exerciseId: exercise.exerciseId,
          begunAt: _clock(),
          unilateral:
              knownExercises[exercise.exerciseId]?.laterality ==
              Laterality.unilateral,
          goalS: exercise.goal?.durationS,
        ),
        rest: () => null,
        panelAsks: false,
        invalidSet: () => null,
        entryWaitsForRest: false,
      ),
    );
    _keep();
  }

  /// The time of a button pressed at [at], which may have waited for the
  /// app: never later than now.
  DateTime _pressedAt(DateTime? at) {
    final now = _clock();
    return at == null || at.isAfter(now) ? now : at;
  }

  /// Pauses the stopwatch at [at] (now by default), the time a button on the
  /// lock screen was pressed.
  void pauseStopwatch({DateTime? at}) {
    final stopwatch = state.stopwatch;
    if (!canEdit || stopwatch == null || stopwatch.isPaused) return;
    emit(state.copyWith(stopwatch: () => stopwatch.pause(_pressedAt(at))));
    _keep();
  }

  void resumeStopwatch({DateTime? at}) {
    final stopwatch = state.stopwatch;
    if (!canEdit || stopwatch == null || !stopwatch.isPaused) return;
    emit(state.copyWith(stopwatch: () => stopwatch.resume(_pressedAt(at))));
    _keep();
  }

  /// Stops the stopwatch at [at] (now by default): the right side of a one-sided exercise goes on
  /// to the left; otherwise the counted seconds are written to the set and
  /// it is ticked as Log set does, so its rest follows. Nothing counted yet
  /// ends it without a trace. A set that cannot be ticked (no weight) keeps
  /// the seconds, is selected and marked as invalid.
  void stopStopwatch({DateTime? at}) {
    final stopwatch = state.stopwatch;
    if (!canEdit || stopwatch == null) return;
    final stopped = stopwatch.stop(_pressedAt(at));
    emit(state.copyWith(stopwatch: () => stopped.next));
    final seconds = stopped.loggedS;
    if (seconds == null) {
      _keep();
      return;
    }
    final ref = stopwatch.set;
    final exercise = state.workout!.exercises[ref.exercise];
    final timed = exercise.sets[ref.set].copyWith(durationS: () => seconds);
    final done = completeSet(
      timed,
      exercise.loggingType,
      state.suggestion(ref),
    );
    if (done == null) {
      setDuration(ref, '$seconds');
      selectSet(ref);
      emit(state.copyWith(invalidSet: () => ref));
      return;
    }
    applyToggled(ref, done);
  }

  /// Ends the rest now.
  void skipRest() {
    if (state.status != WorkoutStatus.active || state.rest == null) return;
    emit(state.copyWith(rest: () => null));
    _keep();
    unawaited(_analytics.restSkip());
  }

  /// Finishes and stores the workout; its unticked sets are left out. The
  /// program moves on with it when the programs are known now; otherwise
  /// the summary says it did not.
  Future<void> finish() => _finish();

  /// [finish] at [at] (null: now, or for a workout the server refused the
  /// end it has kept); [selfEnded] when it ended itself.
  Future<void> _finish({DateTime? at, bool selfEnded = false}) async {
    final uid = _uid;
    final workout = state.workout;
    if (uid == null ||
        workout == null ||
        _local == null ||
        state.status != WorkoutStatus.active) {
      return;
    }
    emit(state.copyWith(status: WorkoutStatus.finishing));
    _finishes++;
    final refused = _isRefused(workout);
    if (selfEnded && workout.isFromProgram) {
      await _programsArrived();
      if (isClosed || _uid != uid || state.status != WorkoutStatus.finishing) {
        return;
      }
    }
    final programs = _programs.state;
    final dayProgram = programs.programs
        .where((program) => program.id == workout.programId)
        .firstOrNull;
    // Without the catalogue every exercise would look like a change.
    final dayChanges = dayProgram == null || _catalogue.state is! CatalogueReady
        ? null
        : editing.changedProgramDay(workout, dayProgram, knownExercises);
    final result = await _finishWorkout((
      uid: uid,
      workout: workout,
      program: programs.status == ProgramListStatus.ready
          ? (active: programs.active, program: programs.activeProgram)
          : null,
      at: at ?? (refused ? _lastSetAt : null),
    ));
    // Not finishing any more: the user left and is back, with the workout
    // loaded anew.
    if (isClosed || _uid != uid || state.status != WorkoutStatus.finishing) {
      return;
    }
    switch (result) {
      case Err(:final failure):
        emit(
          state.copyWith(status: WorkoutStatus.active, failure: () => failure),
        );
        // One that ended itself tries again when the app shows next.
        if (!selfEnded) _followIdle();
        unawaited(_sync(uid));
      case Ok(:final value):
        _stopStats();
        // As it is now: a stored workout may have changed meanwhile. [_keep]
        // drops what belonged to the workout in progress.
        final local = _local!;
        _local = local.copyWith(
          finished: [
            for (final w in local.finished)
              if (w.id != value.workout.id) w,
            value.workout,
          ],
          staleStats: {...local.staleStats, ...value.staleStats},
          refused: {...local.refused}..remove(workout.id),
        );
        emit(
          state.copyWith(
            status: WorkoutStatus.finished,
            rest: () => null,
            stopwatch: () => null,
            workout: () => value.workout,
            summary: () => value.summary,
            dayChanges: () => dayChanges,
            invalidSet: () => null,
            selfEnded: selfEnded,
            workoutCount: () => _countOf(value),
          ),
        );
        _lastSetAt = null;
        _keep();
        _followIdle();
        unawaited(_sync(uid));
        // Logged when first finished, before the server refused it.
        if (!refused) _logFinished(value, selfEnded: selfEnded);
    }
  }

  /// Waits until the programs are known or failed, at most [programsWait].
  Future<void> _programsArrived() async {
    bool settled(ProgramListState state) =>
        state.status != ProgramListStatus.loading;
    if (settled(_programs.state)) return;
    try {
      await _programs.stream.firstWhere(settled).timeout(programsWait);
    } on Object {
      // Finished without them, as [finish] is.
    }
  }

  /// Whether the server refused [workout], now in progress again.
  bool _isRefused(Workout workout) =>
      _local?.refused.contains(workout.id) ?? false;

  /// The user's finished workouts with [finished]; 1 for the first one
  /// even when the server could not count them.
  int? _countOf(FinishedWorkout finished) =>
      finished.workoutCount ?? (finished.summary.firstEver ? 1 : null);

  /// `workout_complete`, `first_workout_complete` with the user's first
  /// one, and a `personal_record` for each record it set.
  void _logFinished(FinishedWorkout finished, {required bool selfEnded}) {
    final summary = finished.summary;
    final count = finished.workoutCount;
    unawaited(
      _analytics.workoutComplete(
        source: finished.workout.isFromProgram
            ? WorkoutSource.program
            : WorkoutSource.free,
        duration: summary.duration,
        exercises: summary.exerciseCount,
        sets: summary.setCount,
        records: summary.records.length,
        selfEnded: selfEnded,
        workoutCount: count,
      ),
    );
    if (count == 1 || (count == null && summary.firstEver)) {
      unawaited(_analytics.firstWorkoutComplete());
    }
    for (final record in summary.records) {
      for (final kind in record.kinds) {
        unawaited(_analytics.personalRecord(record.exerciseId, kind));
      }
    }
  }

  /// Settles what the device keeps for [uid] with the server: finished
  /// workouts it confirmed are dropped, one it refused comes back as the
  /// workout in progress (once none is), then stale stats are rebuilt. Waits
  /// while offline; tries again after [retryDelay] when the server could
  /// not be asked.
  Future<void> _sync(String uid) async {
    if (_uid != uid || isClosed) return;
    if (_syncing == uid) {
      _syncAgain = true;
      return;
    }
    _syncing = uid;
    try {
      do {
        _syncAgain = false;
        if (!await _syncOnce(uid)) {
          _retry?.cancel();
          _retry = Timer(retryDelay, () => unawaited(_sync(uid)));
          return;
        }
      } while (_syncAgain && _uid == uid && !isClosed);
    } finally {
      if (_syncing == uid) _syncing = null;
    }
  }

  /// False when the server could not be asked.
  Future<bool> _syncOnce(String uid) async {
    for (final workout in [...?_local?.finished]) {
      final stored = await _confirmStored((uid: uid, id: workout.id));
      if (isClosed || _uid != uid) return true;
      // Deleted by the user meanwhile.
      if (!_local!.finished.any((w) => w.id == workout.id)) continue;
      switch (stored) {
        case Err(:final failure):
          Log.e('workout', 'workout not confirmed: ${failure.message}');
          return false;
        case Ok(value: true):
          _dropFinished(workout.id);
        case Ok(value: false):
          _restore(workout);
      }
    }
    if (_local?.finished.isNotEmpty ?? true) return true;
    for (final id in [..._local!.staleStats]) {
      // A finish writes the stats it read before; it syncs again after.
      if (state.status == WorkoutStatus.finishing) return true;
      final finishes = _finishes;
      _rebuilding = id;
      _rebuildOutdated = false;
      final rebuilt = await _rebuildStats((uid: uid, exerciseId: id));
      _rebuilding = null;
      if (isClosed || _uid != uid) return true;
      if (rebuilt.failureOrNull case final failure?) {
        Log.e('workout', 'stats of $id not rebuilt: ${failure.message}');
        return false;
      }
      if (_rebuildOutdated || _finishes != finishes) {
        // Still stale; the next round rebuilds it after that write.
        _syncAgain = true;
        continue;
      }
      final local = _local!;
      _local = local.copyWith(staleStats: {...local.staleStats}..remove(id));
      _keep();
    }
    return true;
  }

  void _dropFinished(String id) {
    final local = _local!;
    _local = local.copyWith(
      finished: [
        for (final w in local.finished)
          if (w.id != id) w,
      ],
    );
    _keep();
  }

  /// Brings back [workout], refused by the server, as the workout in
  /// progress, unless another is in progress or its summary is open; it is
  /// then tried again after that one. It never ends by itself and keeps the
  /// end it had unless training goes on (see [_noteTick]). Finishing it
  /// again logs nothing: it was logged the first time.
  void _restore(Workout workout) {
    if (state.status != WorkoutStatus.none) return;
    final restored = Workout(
      id: workout.id,
      startedAt: workout.startedAt,
      programId: workout.programId,
      dayIndex: workout.dayIndex,
      name: workout.name,
      note: workout.note,
      exercises: workout.exercises,
    );
    final local = _local!;
    _local = local.copyWith(
      finished: [
        for (final w in local.finished)
          if (w.id != workout.id) w,
      ],
      refused: {...local.refused, workout.id},
    );
    _lastSetAt = workout.finishedAt;
    _emitWorkout(restored, status: WorkoutStatus.active);
    emit(state.copyWith(restored: () => workout.name));
    _keep();
  }

  /// Stores the finished free workout as a program named [name].
  Future<void> saveAsProgram(String name) async {
    final uid = _uid;
    final workout = state.workout;
    if (uid == null ||
        workout == null ||
        workout.isFromProgram ||
        state.status != WorkoutStatus.finished ||
        state.savingProgram ||
        state.savedProgramId != null) {
      return;
    }
    emit(state.copyWith(savingProgram: true));
    final result = await _saveAsProgram((
      uid: uid,
      workout: workout,
      name: name,
      catalogue: knownExercises,
    ));
    if (isClosed || _uid != uid || state.status != WorkoutStatus.finished) {
      return;
    }
    emit(
      state.copyWith(
        savingProgram: false,
        savedProgramId: () => result.valueOrNull,
        failure: () => result.failureOrNull,
      ),
    );
  }

  /// Gives the finished workout's program day [ActiveWorkoutState.dayChanges].
  Future<void> updateProgramDay() async {
    final uid = _uid;
    final workout = state.workout;
    final items = state.dayChanges;
    final program = _programs.state.programs
        .where((program) => program.id == workout?.programId)
        .firstOrNull;
    if (uid == null ||
        workout == null ||
        items == null ||
        program == null ||
        state.status != WorkoutStatus.finished ||
        state.updatingDay ||
        state.dayUpdated) {
      return;
    }
    emit(state.copyWith(updatingDay: true));
    final result = await _updateProgramDay((
      uid: uid,
      program: program,
      dayIndex: workout.dayIndex!,
      items: items,
      catalogue: knownExercises,
    ));
    if (isClosed || _uid != uid || state.status != WorkoutStatus.finished) {
      return;
    }
    emit(
      state.copyWith(
        updatingDay: false,
        dayUpdated: result.isOk,
        failure: () => result.failureOrNull,
      ),
    );
  }

  /// The summary was seen; the next workout can start.
  void summaryShown() {
    final uid = _uid;
    if (uid == null || state.status != WorkoutStatus.finished) return;
    emit(
      ActiveWorkoutState(
        status: WorkoutStatus.none,
        localUnreadable: state.localUnreadable,
        weightUnit: state.weightUnit,
        warmupSteps: state.warmupSteps,
      ),
    );
    unawaited(_sync(uid));
  }

  /// Takes note of a change user [uid] made to stored workout [id]: the
  /// stats of [staleStats] are rebuilt from the server's workouts once the
  /// finished workouts are confirmed, like those finishing computed from
  /// the cache; a rebuild of one already running is done again, as it may
  /// have read before the change and write after it. A deleted workout is no longer awaited, so a confirmation
  /// that finds it gone never brings it back.
  void storedWorkoutChanged(
    String uid,
    String id, {
    required bool deleted,
    required Set<String> staleStats,
  }) {
    final local = _local;
    if (uid != _uid || local == null) return;
    if (staleStats.contains(_rebuilding)) _rebuildOutdated = true;
    _local = local.copyWith(
      finished: [
        for (final w in local.finished)
          if (!deleted || w.id != id) w,
      ],
      staleStats: {...local.staleStats, ...staleStats},
    );
    _keep();
    unawaited(_sync(uid));
  }

  void failureShown() => emit(state.copyWith(failure: () => null));

  void restoredShown() => emit(state.copyWith(restored: () => null));

  void localUnreadableShown() => emit(state.copyWith(localUnreadable: false));

  @override
  bool get canEdit =>
      state.status == WorkoutStatus.active && state.workout != null;

  /// Applies [change] to the workout in progress and keeps the result.
  @override
  void edit(
    Workout Function(Workout workout) change, {
    bool movesSets = false,
    MovedTo? movedTo,
    SetSelection? Function(Workout after)? select,
  }) {
    final workout = state.workout;
    if (!canEdit || workout == null) return;
    final changed = change(workout);
    if (changed == workout) return;
    final (rest, started) = _restAfterEdit(
      workout,
      changed,
      movesSets: movesSets,
    );
    // By position, so sets that moved would compare as ticked.
    final ticked = !movesSets && newlyDone(workout, changed) != null;
    if (ticked) _noteTick();
    final (:asking, :renewed) = _asksEffort
        ? effortAsked(workout, changed, state.asking, movedTo: movedTo)
        : (asking: const <int>[], renewed: false);
    final panelAsks =
        unratedSet(changed, asking) != null &&
        (ticked
            ? renewed
            : state.panelAsks &&
                  !movesSets &&
                  changed.doneSetCount == workout.doneSetCount);
    _emitWorkout(
      changed,
      status: WorkoutStatus.active,
      rest: () => rest,
      stopwatch: () =>
          state.stopwatch?.followEdit(changed, movesSets: movesSets),
      picked: select == null ? state.picked : select(changed),
      asking: asking,
      panelAsks: panelAsks,
      askingWithRest: panelAsks && (ticked ? started : state.askingWithRest),
      entryWaitsForRest: started
          ? nextSet(changed, null) != null
          : rest != null && state.entryWaitsForRest,
      doneSetPicked: state.doneSetPicked && !changed.hasUndoneSets && !ticked,
    );
    _keep();
    _followIdle();
  }

  /// A set was ticked now. In a workout the server refused, one ticked
  /// [workoutIdleLimit] or more after its end is a correction, not training,
  /// and leaves the end.
  void _noteTick() {
    final now = _clock();
    final end = state.keptEnd;
    if (end == null || now.isBefore(end.add(workoutIdleLimit))) {
      _lastSetAt = now;
    }
  }

  /// A new pick drops the message of a set that could not be ticked and
  /// shows the picked set even while resting or asked an effort. It is
  /// kept, so the workout opens on it again.
  @override
  void emitPicked(SetSelection? picked) {
    emit(
      state.copyWith(
        picked: () => picked,
        invalidSet: () => null,
        panelAsks: false,
        entryWaitsForRest: false,
        doneSetPicked:
            picked != null && !(state.workout?.hasUndoneSets ?? true),
      ),
    );
    _keep();
  }

  /// The set added is shown even while resting.
  @override
  void addSet(int index, SetType type) {
    super.addSet(index, type);
    if (state.entryWaitsForRest) {
      emit(state.copyWith(entryWaitsForRest: false));
    }
  }

  bool get _asksEffort => _settingsCubit.state.settings.askEffort;

  @override
  void noteWarmupsAdded() {
    if (!state.warmupsAdded) emit(state.copyWith(warmupsAdded: true));
  }

  @override
  int exerciseRestS(int index) {
    final catalogue = knownExercises;
    return groupRestS(
      state.workout!.exercises,
      index,
      defaultS: _restTimer.defaultS,
      exerciseRestS: (id) => catalogue[id]?.defaultRestS,
    );
  }

  @override
  int? roundRestS(int index) {
    if (!_restTimer.enabled) return null;
    final seconds = exerciseRestS(index);
    return seconds > 0 ? seconds : null;
  }

  /// Kept on the group's last exercise, whose rest [groupRestS] takes.
  @override
  void setExerciseRest(int index, int seconds) {
    final exercises = state.workout?.exercises;
    if (exercises == null || index < 0 || index >= exercises.length) return;
    final source = restSource(exercises, index);
    edit(
      (workout) => workout.copyWith(
        exercises: [
          for (final (i, e) in workout.exercises.indexed)
            i == source ? e.copyWith(restS: () => seconds) : e,
        ],
      ),
    );
  }

  @override
  void emit(ActiveWorkoutState state) => super.emit(
    _withProgression(
      state.copyWith(
        keptEnd: () => switch (state.workout) {
          final workout? when state.inProgress && _isRefused(workout) =>
            _lastSetAt,
          _ => null,
        },
      ),
    ),
  );

  /// [state] with the progression offers of its workout, and the choices
  /// of another workout forgotten.
  ActiveWorkoutState _withProgression(ActiveWorkoutState state) {
    final workout = state.workout;
    return state.copyWith(
      progressionMode: _settings?.progression ?? ProgressionMode.suggest,
      premium: () => _premium,
      offers: _offersFor(state),
      choices: state.choices.workoutId == workout?.id
          ? state.choices
          : ProgressionChoices(workoutId: workout?.id),
    );
  }

  /// What [_offers] was made from: offers change only with these, so a
  /// state that changes none of them (a tick, a typed value) keeps them.
  Map<String, ExerciseStats?>? _offersStats;
  UserSettings? _offersSettings;
  String? _offersExercises;
  var _catalogueChanged = true;
  Map<String, ProgressionOffer> _offers = const {};

  /// Today's target and step for each exercise of [state]'s workout that
  /// has one, as the user's settings, the stats and the catalogue (for
  /// its equipment and increment) give them; none while progression is off.
  Map<String, ProgressionOffer> _offersFor(ActiveWorkoutState state) {
    final settings = _settings;
    final workout = state.workout;
    final exercises = workout == null
        ? ''
        : [
            for (final e in workout.exercises)
              '${e.exerciseId}|${e.loggingType.code}|${e.goal?.repMin}|'
                  '${e.goal?.repMax}',
          ].join(',');
    if (!_catalogueChanged &&
        identical(state.stats, _offersStats) &&
        identical(settings, _offersSettings) &&
        exercises == _offersExercises) {
      return _offers;
    }
    _catalogueChanged = false;
    _offersStats = state.stats;
    _offersSettings = settings;
    _offersExercises = exercises;
    final offers = <String, ProgressionOffer>{};
    if (settings != null &&
        workout != null &&
        settings.progression != ProgressionMode.off) {
      final catalogue = state.stats.values.any((stats) => stats?.last != null)
          ? knownExercises
          : const <String, Exercise>{};
      for (final exercise in workout.exercises) {
        final stats = state.stats[exercise.exerciseId];
        if (stats == null || offers.containsKey(exercise.exerciseId)) continue;
        final known = catalogue[exercise.exerciseId];
        final picked = settings.progressionSteps[exercise.exerciseId];
        ProgressionStep step({double? picked}) => progressionStep(
          unit: settings.weightUnit,
          picked: picked,
          history: stats.history,
          incrementKg: known?.incrementKg,
          equipment: known?.equipment ?? const [],
        );
        final automatic = step();
        final used = picked == null ? automatic : step(picked: picked);
        final target = progressionTarget(
          type: exercise.loggingType,
          stats: stats,
          stepKg: used.kg,
          repMin: exercise.goal?.repMin,
          repMax: exercise.goal?.repMax,
        );
        if (target != null) {
          offers[exercise.exerciseId] = ProgressionOffer(
            target: target,
            step: used,
            automatic: automatic,
          );
        }
      }
    }
    return _offers = offers;
  }

  @override
  ProgressionCard? progressionCard(int index) {
    final exercise = state.workout?.exercises.elementAtOrNull(index);
    if (exercise == null) return null;
    return progressionCardOf(
      mode: state.progressionMode,
      premium: state.premium,
      exercise: exercise,
      offer: state.offers[exercise.exerciseId],
      choices: state.choices,
    );
  }

  @override
  void useProgression(int index) {
    final exercise = state.workout?.exercises.elementAtOrNull(index);
    final offer = state.offers[exercise?.exerciseId];
    if (exercise == null || offer == null || !canEdit) return;
    edit(
      (workout) => workout.copyWith(
        exercises: [
          for (final (i, e) in workout.exercises.indexed)
            i == index ? withTarget(e, offer.target) : e,
        ],
      ),
    );
    emit(
      state.copyWith(choices: state.choices.withHidden(exercise.exerciseId)),
    );
    _keep();
  }

  @override
  void hideProgression(int index) {
    final id = state.workout?.exercises.elementAtOrNull(index)?.exerciseId;
    if (id != null) {
      emit(state.copyWith(choices: state.choices.withHidden(id)));
      _keep();
    }
  }

  @override
  void undoProgression(int index) {
    final id = state.workout?.exercises.elementAtOrNull(index)?.exerciseId;
    if (id != null) {
      emit(state.copyWith(choices: state.choices.withUndone(id)));
      _keep();
    }
  }

  @override
  void dismissProgressionLock() {
    emit(state.copyWith(choices: state.choices.withLockDismissed()));
    _keep();
  }

  @override
  Future<bool> pickProgressionStep(int index, double? kg) async {
    final uid = _uid;
    final id = state.workout?.exercises.elementAtOrNull(index)?.exerciseId;
    if (uid == null || id == null) return false;
    final result = await _saveStep((uid: uid, exerciseId: id, kg: kg));
    if (result.failureOrNull case final failure?) {
      Log.e('workout', 'progression step not saved: ${failure.message}');
      return false;
    }
    return true;
  }

  /// The rest once an edit made [after] of [before], and whether the edit
  /// started it: a set ticked done starts the rest [restAfterTick] gives,
  /// replacing the running one, and the last set to do ends the running
  /// one; otherwise the running one goes on, ends
  /// when the set that started it is no longer done, or forgets that set
  /// when the edit [movesSets] (see [Rest.followEdit]).
  (Rest?, bool) _restAfterEdit(
    Workout before,
    Workout after, {
    required bool movesSets,
  }) {
    final ticked = movesSets ? null : newlyDone(before, after);
    if (ticked != null) {
      final catalogue = knownExercises;
      final duration = restAfterTick(
        after,
        ticked,
        settings: _restTimer,
        exerciseRestS: (id) => catalogue[id]?.defaultRestS,
      );
      if (duration != null) {
        return (Rest(endsAt: _clock().add(duration), after: ticked), true);
      }
      // The last set to do: nothing is left to rest for.
      if (!after.hasUndoneSets) return (null, false);
    }
    return (state.rest?.followEdit(after, movesSets: movesSets), false);
  }

  /// [picked] is null, the next set to do, for a workout that did not
  /// come from an edit.
  void _emitWorkout(
    Workout? workout, {
    required WorkoutStatus status,
    Rest? Function()? rest,
    SetStopwatch? Function()? stopwatch,
    SetSelection? picked,
    List<int> asking = const [],
    bool panelAsks = false,
    bool askingWithRest = false,
    bool entryWaitsForRest = false,
    bool doneSetPicked = false,
    bool? warmupsAdded,
    ProgressionChoices? choices,
  }) {
    emit(
      state.copyWith(
        status: status,
        choices: choices,
        workout: () => workout,
        rest: rest,
        stopwatch: stopwatch ?? (workout == null ? () => null : null),
        invalidSet: () => null,
        picked: () => picked,
        asking: asking,
        panelAsks: panelAsks,
        askingWithRest: askingWithRest,
        entryWaitsForRest: entryWaitsForRest,
        doneSetPicked: doneSetPicked,
        warmupsAdded: warmupsAdded,
      ),
    );
    _followStats();
  }

  /// The app came to the front: a workout left open past its time while
  /// the app was away ends now.
  void appShown() => _followIdle();

  /// Ends the workout in progress once [idleEnd] has come, and until then
  /// keeps a timer and the device's notice for that moment; with none in
  /// progress, or one the server refused, which only the user ends, cancels
  /// both.
  void _followIdle() {
    _idleTimer?.cancel();
    _idleTimer = null;
    final workout = state.workout;
    if (state.status != WorkoutStatus.active ||
        workout == null ||
        !state.inProgress ||
        _isRefused(workout)) {
      if (_notice != null) {
        _notice = null;
        unawaited(_log(_cancelEndNotice(const NoParams())));
      }
      return;
    }
    // Not noted by an older version: the sets count from now.
    final lastSetAt = workout.hasDoneSets ? _lastSetAt ??= _clock() : null;
    final end = idleEnd(workout, lastSetAt);
    final wait = end.difference(_clock());
    if (wait <= Duration.zero) {
      _endIdle(workout, lastSetAt);
      return;
    }
    _idleTimer = Timer(wait, _followIdle);
    final text = _endText(workout, lastSetAt);
    final notice = (at: end, title: text.title, body: text.body);
    if (notice == _notice) return;
    _notice = notice;
    unawaited(_log(_scheduleEndNotice(notice)));
  }

  /// [workout] was left open past its time: stored at its last set, or,
  /// with no set done, thrown away. The notice already told the user.
  void _endIdle(Workout workout, DateTime? lastSetAt) {
    _notice = null;
    if (lastSetAt == null) {
      unawaited(_discard());
      return;
    }
    unawaited(_finish(at: lastSetAt, selfEnded: true));
  }

  Future<void> _log(Future<Result<void>> call) async {
    if ((await call).failureOrNull case final failure?) {
      Log.e('workout', 'end notice not set: ${failure.message}');
    }
  }

  /// Writes what the device keeps, with the workout in progress as shown;
  /// the store writes only the latest of quick changes.
  void _keep() {
    final uid = _uid;
    final local = _local;
    if (uid == null || local == null) return;
    final draft = state.inProgress ? state.workout : null;
    final current = state.workout?.id;
    final kept = local.copyWith(
      // Only the workout on screen can be one brought back.
      refused: {
        for (final id in local.refused)
          if (id == current) id,
      },
      draft: () => draft,
      rest: () => draft == null ? null : state.rest,
      stopwatch: () => draft == null ? null : state.stopwatch,
      lastSetAt: () => draft == null ? null : _lastSetAt,
      picked: () => draft == null ? null : state.picked,
      progression: draft == null ? const ProgressionChoices() : state.choices,
    );
    _local = kept;
    unawaited(
      _keepLocal((uid: uid, workouts: kept)).then((result) {
        if (result.failureOrNull case final failure?) {
          Log.e('workout', 'workouts not kept: ${failure.message}');
        }
      }),
    );
  }

  /// Follows the stats of exactly the exercises of the workout in progress;
  /// those that failed only with [retry].
  void _followStats({bool retry = false}) {
    final uid = _uid;
    final ids =
        state.status == WorkoutStatus.active ||
            state.status == WorkoutStatus.finishing
        ? state.workout?.exerciseIds.toSet() ?? const <String>{}
        : const <String>{};
    for (final id in [..._statsSubscriptions.keys]) {
      if (!ids.contains(id)) {
        unawaited(_statsSubscriptions.remove(id)!.cancel());
      }
    }
    _statsFailures.removeWhere((id, _) => !ids.contains(id));
    if (uid == null) return;
    for (final id in ids) {
      final failures = _statsFailures[id] ?? 0;
      if (_statsSubscriptions.containsKey(id) ||
          failures > maxStatsRetries ||
          (failures > 0 && !retry)) {
        continue;
      }
      _statsSubscriptions[id] = _watchStats((uid: uid, exerciseId: id)).listen(
        (stats) {
          if (_uid != uid) return;
          emit(state.copyWith(stats: {...state.stats, id: stats}));
        },
        // Without them "last time" stays empty; nothing else needs them.
        onError: (Object error, StackTrace stack) {
          Log.e('workout', 'stats of $id failed', error, stack);
          // A failed stream gives nothing more.
          unawaited(_statsSubscriptions.remove(id)?.cancel());
          _statsFailures.update(id, (n) => n + 1, ifAbsent: () => 1);
          if (_statsRetry?.isActive ?? false) return;
          _statsRetry = Timer(retryDelay, () => _followStats(retry: true));
        },
      );
    }
  }

  void _stopStats() {
    for (final subscription in _statsSubscriptions.values) {
      unawaited(subscription.cancel());
    }
    _statsSubscriptions.clear();
    _statsRetry?.cancel();
    _statsFailures.clear();
    if (state.stats.isNotEmpty) emit(state.copyWith(stats: const {}));
  }

  @override
  Future<void> close() async {
    _retry?.cancel();
    _idleTimer?.cancel();
    await _userSubscription.cancel();
    await _premiumSubscription.cancel();
    await _catalogueSubscription.cancel();
    await _settingsSubscription.cancel();
    _stopStats();
    return super.close();
  }
}
