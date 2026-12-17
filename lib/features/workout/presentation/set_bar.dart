import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../analytics/domain/analytics.dart';
import '../../calculators/domain/calculation.dart';
import '../../calculators/domain/plates.dart';
import '../../calculators/presentation/calculator_format.dart';
import '../../calculators/presentation/plates_sheet.dart';
import '../../exercises/domain/vocabulary.dart';
import '../../exercises/presentation/exercise_catalogue_cubit.dart';
import '../../programs/domain/program.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../../subscription/presentation/premium.dart';
import '../domain/effort.dart';
import '../domain/set_logging.dart';
import '../domain/set_stopwatch.dart';
import '../domain/workout.dart';
import '../domain/workout_tips.dart';
import 'active_workout_cubit.dart';
import 'rest_timer_cubit.dart';
import 'stopwatch_cubit.dart';
import 'widgets/effort_question.dart';
import 'workout_editor.dart';
import 'workout_help.dart';
import 'widgets/plates_strip.dart';
import 'widgets/set_panel.dart';
import 'widgets/stopwatch_panel.dart';
import 'widgets/set_type_menu.dart';
import 'workout_editor_view.dart';
import 'workout_text.dart';

/// What to load on the bar for a set's weight: see
/// [ActiveWorkoutCubit.loadPlates].
typedef PlateLoader = Calculation<PlateLoad> Function(
  double targetKg, {
  required double barKg,
  required List<Plate> plates,
});

/// What the set bar does with a timed set's stopwatch: the [running] one,
/// which replaces the bar while it runs, and starting, pausing or resuming,
/// and stopping it.
typedef StopwatchControls = ({
  SetStopwatch? running,
  ValueChanged<SetRef> onStart,
  VoidCallback onPause,
  VoidCallback onResume,
  VoidCallback onStop,
});

/// A page logging a workout: [content] above, and at the bottom the
/// [panel] (a [SetBar], or what the workout in progress shows in its place)
/// over the safe area on the surface. The panel takes at most
/// [maxBottomShare] of the page (of what the keyboard leaves), or with
/// [fullHeight] all of it; what does not fit scrolls inside it. What the
/// panel leaves goes to [content].
class SetBarLayout extends StatelessWidget {
  const SetBarLayout({
    super.key,
    required this.content,
    required this.panel,
    this.fullHeight = false,
  });

  final Widget content;
  final Widget panel;

  /// For a panel that should show whole, as a done set with its effort
  /// steps: it scrolls only when taller than the page.
  final bool fullHeight;

  static const maxBottomShare = 0.6;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Column(
      children: [
        Expanded(child: content),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: fullHeight
                ? constraints.maxHeight
                : constraints.maxHeight * maxBottomShare,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(child: panel),
                ColoredBox(
                  color: ForgeStyle.of(context).colors.surface,
                  child: const SafeArea(top: false, child: SizedBox.shrink()),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// The selected set of the workout [editor] edits as a [SetPanel]: which
/// one it is, its values in steppers with the suggestion as hint, its
/// drops, its effort when it is done, its options and the tick, under the
/// line of a running [rest]; nothing while no set is selected. Right
/// after a working set is
/// ticked it shows [_EffortQuestion] instead. Log set is always on: empty
/// values are logged as their hints; a tick refused for a value with
/// neither rings the empty fields and says so under them until the set
/// can be ticked. With [loadPlates], the weight of a
/// set (weight × reps or time) of an exercise on a barbell, trap bar or EZ
/// bar has the plates strip under the values (see [_plates]) on the user's
/// bar of that kind and plates; the workout keeps no equipment, so the
/// exercise is looked up in the catalogue. With [stopwatch], a set of a
/// duration exercise has Start under its values, and the stopwatch running
/// takes the bar over (see [_Stopwatch]).
class SetBar extends StatelessWidget {
  const SetBar({
    super.key,
    required this.state,
    required this.editor,
    this.loadPlates,
    this.rest,
    this.stopwatch,
  });

  final EditedWorkout state;
  final WorkoutEditor<EditedWorkout> editor;
  final PlateLoader? loadPlates;
  final EffortRest? rest;
  final StopwatchControls? stopwatch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settingsState = context.select((SettingsCubit cubit) => cubit.state);
    final settings = settingsState.settings;
    final seen = settingsState.loaded ? settings.seenTips : null;
    final unit = settings.weightUnit;
    final controls = stopwatch;
    if (controls?.running case final running? when editor.canEdit) {
      final ref = running.set;
      final exercise = state.workout!.exercises[ref.exercise];
      return SetPanel.showing(
        child: _Stopwatch(
          running: running,
          title: l10n.setToDo(exercise, ref.set),
          details: _details(
            l10n,
            ref,
            exercise,
            exercise.sets[ref.set],
            unit,
          ).join(l10n.partSeparator),
          controls: controls!,
          onOptions: () => showForgeBottomSheet<void>(
            context: context,
            builder: (_) => _SetOptions(editor: editor),
          ),
        ),
      );
    }
    // Not while edits are refused (finishing): an answer would be lost.
    if (state.questionRef case final asked? when editor.canEdit) {
      return SetPanel.showing(
        child: _EffortQuestion(
          asked: asked,
          state: state,
          editor: editor,
          tip: effortTipDue(seen),
        ),
      );
    }
    final selection = state.selection;
    final index = selection?.set;
    if (selection == null || index == null) {
      return const SizedBox.shrink();
    }
    final ref = (exercise: selection.exercise, set: index);
    final exercise = state.workout!.exercises[ref.exercise];
    final set = exercise.sets[ref.set];
    final type = exercise.loggingType;
    final bar = context.select(
      (ExerciseCatalogueCubit catalogue) => switch (catalogue.state) {
        CatalogueReady(:final exercises) =>
          exercises
              .where((known) => known.id == exercise.exerciseId)
              .firstOrNull
              ?.loadedBar,
        _ => null,
      },
    );
    final hint = state.suggestion(ref);
    final previous = state.lastTime(ref);
    final details = _details(l10n, ref, exercise, set, unit);
    final blocked =
        !set.done && state.invalidSet == ref && editor.toggledSet(ref) == null;
    // Each empty field without a hint is ringed; with none such, the first.
    final weightMissing =
        type.logsWeight &&
        !type.weightOptional &&
        set.weightKg == null &&
        hint.weightKg == null;
    final countMissing = type.isDurationBased
        ? set.durationS == null && hint.durationS == null
        : set.reps == null && hint.reps == null;
    final weightInvalid =
        blocked && type.logsWeight && (weightMissing || !countMissing);
    final countInvalid = blocked && (countMissing || !weightInvalid);
    final values = [
      if (type.logsWeight)
        _weight(
          l10n,
          type,
          unit,
          set.weightKg,
          hint.weightKg,
          (text) => editor.setWeight(ref, text, unit),
          invalid: weightInvalid,
        ),
      if (type.isDurationBased)
        _count(
          l10n,
          set.durationS,
          hint.durationS,
          l10n.setPanelSeconds,
          durationStepS,
          WorkoutLimits.maxDurationS,
          (text) => editor.setDuration(ref, text),
          invalid: countInvalid,
        )
      else
        _count(
          l10n,
          set.reps,
          hint.reps,
          l10n.setPanelReps,
          1,
          WorkoutLimits.maxReps,
          (text) => editor.setReps(ref, text),
          invalid: countInvalid,
        ),
    ];
    return SetPanel(
      title: l10n.setToDo(exercise, ref.set),
      description: set.type == SetType.warmup
          ? l10n.setTypeHint(set.type)
          : null,
      details: [if (details.isNotEmpty) details.join(l10n.partSeparator)],
      labels: SetPanelLabels(
        log: l10n.workoutLogSet,
        done: l10n.setPanelDone,
        options: l10n.workoutSetOptions,
        addDrop: l10n.workoutAddDrop,
        removeDrop: l10n.workoutRemoveDrop,
      ),
      onOptions: () => showForgeBottomSheet<void>(
        context: context,
        builder: (_) => _SetOptions(editor: editor),
      ),
      values: values,
      error: blocked ? l10n.workoutSetInvalid : null,
      drops: set.type == SetType.drop
          ? [
              for (final (d, drop) in set.drops.indexed)
                SetPanelDrop(
                  label: l10n.workoutDrop(d + 1),
                  values: [
                    if (type.logsWeight)
                      _weight(
                        l10n,
                        type,
                        unit,
                        drop.weightKg,
                        null,
                        (text) => editor.setDropWeight(ref, d, text, unit),
                      ),
                    _count(
                      l10n,
                      drop.reps,
                      null,
                      l10n.setPanelReps,
                      1,
                      WorkoutLimits.maxReps,
                      (text) => editor.setDropReps(ref, d, text),
                    ),
                  ],
                  onRemove: () => editor.removeDrop(ref, d),
                ),
            ]
          : null,
      onAddDrop: set.drops.length < WorkoutLimits.maxDrops
          ? () => editor.addDrop(ref)
          : null,
      effort: state.effortRowRef == null
          ? null
          : _EffortRow(
              rated: state.effortRowRef!,
              state: state,
              editor: editor,
            ),
      done: set.done,
      onLog: () => _log(
        context,
        ref,
        kg: type.logsWeight && !set.done ? set.weightKg ?? hint.weightKg : null,
        lastTime: previous,
        unit: unit,
      ),
      rest: rest,
      start: controls != null && type.isDurationBased && !set.done
          ? ForgeButton(
              label: l10n.stopwatchStart,
              onPressed: () {
                FocusScope.of(context).unfocus();
                controls.onStart(ref);
              },
              variant: ForgeButtonVariant.secondary,
              leadingIcon: ForgeIcons.playArrow,
            )
          : null,
      plates: switch ((loadPlates, bar, set.weightKg ?? hint.weightKg)) {
        (final loadPlates?, final bar?, final kg?)
            when settings.platesInWorkout &&
                (type == LoggingType.weightReps ||
                    type == LoggingType.weightDuration) =>
          _plates(context, loadPlates, kg, bar, settings),
        _ => null,
      },
    );
  }

  /// What the set's head says under its title: last time, a timed set's
  /// goal, its note.
  List<String> _details(
    AppLocalizations l10n,
    SetRef ref,
    WorkoutExercise exercise,
    WorkoutSet set,
    WeightUnit unit,
  ) {
    final previous = state.lastTime(ref);
    return [
      if (previous != null)
        l10n.workoutLastTimeSet(
          l10n.setWithDropsText(previous, exercise.loggingType, unit),
        ),
      if (exercise.loggingType.isDurationBased && !set.isWarmup)
        ?l10n.stopwatchGoalText(exercise),
      ?set.note,
    ];
  }

  /// The plates of [kg] on the user's [bar] of that kind: the strip for a
  /// Premium user, a placeholder row for a free one, the folded row for
  /// both when the user folded it, and nothing while Premium is unknown.
  Widget? _plates(
    BuildContext context,
    PlateLoader loadPlates,
    double kg,
    Equipment bar,
    UserSettings settings,
  ) {
    final status = context.watchPremium();
    if (status == PremiumStatus.unknown) return null;
    final settingsCubit = context.read<SettingsCubit>();
    void toggle() => settingsCubit.update(
      settings.copyWith(platesCollapsed: !settings.platesCollapsed),
    );
    if (settings.platesCollapsed) {
      return PlatesStrip.collapsed(onToggle: toggle);
    }
    if (status == PremiumStatus.free) {
      return PlatesStrip.locked(
        onOpen: () => context.unlockPremium(PremiumFeature.plates),
        onToggle: toggle,
      );
    }
    final l10n = AppLocalizations.of(context);
    final format = CalculatorFormat(
      l10n,
      weightUnit: settings.weightUnit,
      lengthUnit: settings.lengthUnit,
    );
    final barKg = settings.barWeightKgFor(bar);
    final barText = format.weight(barKg, maxDecimals: 2);
    final result = loadPlates(kg, barKg: barKg, plates: settings.plates);
    switch (result) {
      case Calculated(:final value):
        final stacks = format.plateStacks(value);
        final plates = [
          for (final stack in stacks)
            for (var i = 0; i < stack.count; i++) stack.short,
        ].join(' + ');
        return PlatesStrip(
          plates: stacks,
          title: stacks.isEmpty
              ? l10n.platesNone
              : l10n.platesStripTitle(
                  format.weight((value.totalKg - barKg) / 2, maxDecimals: 2),
                ),
          summary: switch ((stacks.isEmpty, value.exact)) {
            (true, _) => l10n.platesStripBarOnly(barText),
            (false, true) => l10n.platesStripSummary(plates, barText),
            (false, false) => l10n.platesStripSummaryClosest(
              plates,
              barText,
              format.weight(value.totalKg, maxDecimals: 2),
            ),
          },
          onOpen: () => showPlatesSheet(
            context,
            load: value,
            targetKg: kg,
            barKg: barKg,
            settings: settings,
          ),
          onToggle: toggle,
        );
      case Rejected(problem: CalculatorProblem.targetBelowBar):
        return PlatesStrip(
          plates: const [],
          title: l10n.platesLighterThanBar(barText),
          onToggle: toggle,
        );
      case _:
        return null;
    }
  }

  /// A weight of [type] for a field: stored as kg, typed and stepped as
  /// [unit] shows it.
  SetPanelValue _weight(
    AppLocalizations l10n,
    LoggingType type,
    WeightUnit unit,
    double? kg,
    double? hintKg,
    ValueChanged<String> onChanged, {
    bool invalid = false,
  }) {
    final label = l10n.weightUnitLabel(unit);
    return SetPanelValue(
      value: kg == null ? null : unit.shownFromKg(kg),
      hint: hintKg == null ? null : unit.shownFromKg(hintKg),
      unit: switch (type) {
        LoggingType.weightedBodyweight => l10n.setPanelAdded(label),
        LoggingType.assistedBodyweight => l10n.setPanelAssist(label),
        _ => label,
      },
      step: unit.weightStep,
      min: 0,
      max: unit.shownFromKg(WorkoutLimits.maxWeightKg),
      signed: type == LoggingType.weightedBodyweight,
      invalid: invalid,
      onChanged: (value) =>
          onChanged(value == null ? '' : l10n.numberField(value)),
    );
  }

  /// Reps or seconds for a field.
  SetPanelValue _count(
    AppLocalizations l10n,
    int? value,
    int? hint,
    String unit,
    int step,
    int max,
    ValueChanged<String> onChanged, {
    bool invalid = false,
  }) => SetPanelValue(
    value: value?.toDouble(),
    hint: hint?.toDouble(),
    unit: unit,
    step: step.toDouble(),
    min: 1,
    max: max.toDouble(),
    invalid: invalid,
    onChanged: (value) =>
        onChanged(value == null ? '' : l10n.numberField(value)),
  );

  /// Ticks or unticks the set; a tick at [kg] far above the set before it
  /// asks first (see [implausibleWeightReference]).
  Future<void> _log(
    BuildContext context,
    SetRef ref, {
    required double? kg,
    required WorkoutSet? lastTime,
    required WeightUnit unit,
  }) async {
    FocusScope.of(context).unfocus();
    final exercise = state.workout!.exercises[ref.exercise];
    final reference = kg == null
        ? null
        : implausibleWeightReference(exercise, ref.set, kg, lastTime: lastTime);
    if (kg != null && reference != null) {
      final confirmed = await _confirmWeight(context, kg, reference, unit);
      if (!confirmed || !context.mounted) return;
    }
    editor.toggleDone(ref);
  }

  Future<bool> _confirmWeight(
    BuildContext context,
    double kg,
    double referenceKg,
    WeightUnit unit,
  ) async {
    final l10n = AppLocalizations.of(context);
    final weight = l10n.liftedWeightText(kg, unit);
    final confirmed = await showForgeDialog<bool>(
      context: context,
      builder: (dialog) => ForgeDialog(
        title: l10n.workoutWeightCheckTitle(weight),
        message: l10n.workoutWeightCheckBody(
          l10n.liftedWeightText(referenceKg, unit),
        ),
        action: ForgeButton(
          label: l10n.workoutWeightCheckLog(weight),
          onPressed: () => Navigator.pop(dialog, true),
        ),
        cancel: ForgeButton(
          label: l10n.workoutWeightCheckFix,
          variant: ForgeButtonVariant.secondary,
          onPressed: () => Navigator.pop(dialog, false),
        ),
      ),
    );
    return confirmed ?? false;
  }
}

/// The bar while [running] counts, as a [StopwatchPanel] that follows the
/// [StopwatchCubit] by the second.
class _Stopwatch extends StatelessWidget {
  const _Stopwatch({
    required this.running,
    required this.title,
    required this.details,
    required this.controls,
    required this.onOptions,
  });

  final SetStopwatch running;
  final String title;
  final String details;
  final StopwatchControls controls;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<StopwatchCubit, StopwatchState>(
      builder: (context, timing) {
        final paused = timing.phase == StopwatchPhase.paused;
        return StopwatchPanel(
          title: title,
          details: details.isEmpty ? null : details,
          time: l10n.elapsedText(Duration(seconds: timing.seconds)),
          status: switch (timing.phase) {
            StopwatchPhase.paused => l10n.stopwatchPaused,
            StopwatchPhase.leadIn =>
              timing.side == StopwatchSide.left
                  ? l10n.stopwatchSwitchSides
                  : l10n.stopwatchGetReady,
            _ =>
              timing.unilateral
                  ? l10n.stopwatchSideText(timing.side)
                  : l10n.stopwatchRunning,
          },
          paused: paused,
          pauseLabel: l10n.stopwatchPause,
          resumeLabel: l10n.stopwatchResume,
          stopLabel: l10n.stopwatchStop,
          optionsLabel: l10n.workoutSetOptions,
          onPauseResume: paused ? controls.onResume : controls.onPause,
          onStop: controls.onStop,
          onOptions: onOptions,
        );
      },
    );
  }
}

/// The effort of the selected set [rated], which is done: which set it
/// is, the help, and the steps as the same rows, each with its meaning, as
/// the [EffortQuestion].
class _EffortRow extends StatelessWidget {
  const _EffortRow({
    required this.rated,
    required this.state,
    required this.editor,
  });

  final SetRef rated;
  final EditedWorkout state;
  final WorkoutEditor<EditedWorkout> editor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scale = context.select(
      (SettingsCubit cubit) => cubit.state.settings.effortScale,
    );
    final exercise = state.workout!.exercises[rated.exercise];
    final steps = scale.steps;
    final chosen = scale.stepOf(exercise.sets[rated.set]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.effortRowQuestion(scale, exercise, rated.set),
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            EffortHelpButton(onPressed: () => openWorkoutHelp(context)),
          ],
        ),
        ChoiceGrid.list(
          options: [
            for (final step in steps)
              ChoiceOption(
                label: l10n.effortStepLabel(step, scale),
                hint: l10n.effortStepShortMeaning(step, scale),
              ),
          ],
          selected: chosen == null ? null : steps.indexOf(chosen),
          onSelected: (index) {
            final step = steps[index];
            // Picking the chosen step again clears it.
            editor.setEffort(rated, step == chosen ? null : step);
            context.read<SettingsCubit>().tipSeen(Tip.effort);
          },
          form: ChoiceListForm.inline,
        ),
      ],
    );
  }
}

/// The bar while it asks the effort of [asked], the working set just
/// ticked, as an [EffortQuestion]: with the rest's line on top while the
/// rest its tick started runs, and the first time its [tip] under it. No
/// field or tick, so nothing is logged to the wrong set; any touch keeps
/// the question from timing out. Picking the chosen step again clears it.
class _EffortQuestion extends StatelessWidget {
  const _EffortQuestion({
    required this.asked,
    required this.state,
    required this.editor,
    required this.tip,
  });

  final SetRef asked;
  final EditedWorkout state;
  final WorkoutEditor<EditedWorkout> editor;
  final bool tip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.read<SettingsCubit>();
    final current = context.select(
      (SettingsCubit cubit) => cubit.state.settings,
    );
    final scale = current.effortScale;
    final workout = state.workout!;
    final exercise = workout.exercises[asked.exercise];
    final steps = scale.steps;
    final chosen = scale.stepOf(exercise.sets[asked.set]);
    final values = l10n.effortAskValues(
      workout,
      asked,
      state.selection,
      current.weightUnit,
    );
    final options = [
      for (final step in steps)
        ChoiceOption(
          label: l10n.effortStepLabel(step, scale),
          hint: l10n.effortStepShortMeaning(step, scale),
        ),
    ];
    void pick(int index) {
      final step = steps[index];
      editor.setEffort(asked, step == chosen ? null : step);
      // Used, so its tip has nothing left to tell.
      settings.tipSeen(Tip.effort);
    }

    return BlocBuilder<RestTimerCubit, RestTimerState>(
      buildWhen: (previous, current) =>
          previous.phase != current.phase ||
          previous.remainingS != current.remainingS ||
          previous.totalS != current.totalS,
      builder: (context, rest) {
        final resting = state.askingWithRest && rest.phase == RestPhase.running;
        return EffortQuestion(
          question: resting
              ? l10n.effortAskTitle(scale, exercise, asked.set)
              : l10n.effortQuestionText(scale),
          values: resting
              ? values
              : l10n.effortDoneValues(
                  workout,
                  asked,
                  state.selection,
                  current.weightUnit,
                ),
          options: options,
          selected: chosen == null ? null : steps.indexOf(chosen),
          onSelected: pick,
          onHelp: () => openWorkoutHelp(context),
          rest: resting ? _rest(context, rest) : null,
          tip: tip
              ? TipBanner(
                  message: l10n.tipEffort,
                  dismissLabel: l10n.tipDismiss,
                  onDismiss: () => settings.tipSeen(Tip.effort),
                )
              : null,
        );
      },
    );
  }

  EffortRest _rest(BuildContext context, RestTimerState rest) {
    final workout = context.read<ActiveWorkoutCubit>();
    return EffortRest(
      time: AppLocalizations.of(context)
          .elapsedText(Duration(seconds: rest.remainingS)),
      progress: rest.progress,
      onAddTime: workout.extendRest,
      onSkip: workout.skipRest,
    );
  }
}

/// The selected set's kind, note and removal; every change applies at
/// once. It follows the selection, which follows the set when a change of
/// kind moves it.
class _SetOptions extends StatelessWidget {
  const _SetOptions({required this.editor});

  final WorkoutEditor<EditedWorkout> editor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<WorkoutEditor<EditedWorkout>, EditedWorkout>(
      bloc: editor,
      builder: (context, state) {
        final selection = state.selection;
        final index = selection?.set;
        if (selection == null || index == null) return const SizedBox.shrink();
        final ref = (exercise: selection.exercise, set: index);
        final exercise = state.workout!.exercises[ref.exercise];
        final set = exercise.sets[ref.set];
        return ForgeBottomSheet(
          title: l10n.setToDo(exercise, ref.set),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                SetTypeList(
                  types: [
                    for (final type in exercise.loggingType.setTypes)
                      SetTypeMenuItem(
                        label: l10n.setTypeLabel(type),
                        bubble: l10n.setLabelAs(exercise, ref.set, type),
                        warmup: type == SetType.warmup,
                        current: type == set.type,
                        onTap: () => editor.setType(ref, type),
                      ),
                  ],
                ),
                NoteField(
                  key: ValueKey(ref),
                  initial: set.note,
                  label: l10n.workoutSetNote,
                  hint: l10n.workoutNoteHint,
                  maxLength: WorkoutLimits.maxSetNoteLength,
                  onChanged: (text) => editor.setSetNote(ref, text),
                ),
                ListRow(
                  title: l10n.workoutRemoveSet,
                  leading: const ForgeIcon(ForgeIcons.delete),
                  destructive: true,
                  onTap: () {
                    Navigator.pop(context);
                    editor.removeSet(ref);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
