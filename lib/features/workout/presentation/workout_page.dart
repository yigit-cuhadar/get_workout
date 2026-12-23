import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_core/forge_core.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/pages.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/domain/exercise.dart';
import '../../programs/domain/program.dart';
import '../../programs/presentation/program_list_cubit.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../../settings/domain/user_settings.dart';
import '../domain/rest.dart';
import '../domain/workout.dart';
import '../domain/workout_tips.dart';
import 'active_workout_cubit.dart';
import 'elapsed_text.dart';
import 'exercise_cards.dart';
import 'keep_in_view.dart';
import 'set_typing.dart';
import 'widgets/large_text.dart';
import 'widgets/tap_pause.dart';
import 'workout_bottom.dart';
import 'workout_editor.dart';
import 'workout_editor_view.dart';
import 'workout_summary_view.dart';
import 'workout_text.dart';
import '../../settings/presentation/app_language.dart';

/// The workout in progress, risen from the bottom over the tabs; ⌄, back
/// or a drag down on its header minimizes it to the bar, or ends it while
/// it is empty. Once finished it shows the
/// summary. Each time it opens it goes on where the user left it (see
/// [ActiveWorkoutCubit.pageOpened]).
class WorkoutPage extends StatefulWidget {
  const WorkoutPage({super.key});

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  @override
  void initState() {
    super.initState();
    context.read<ActiveWorkoutCubit>().pageOpened();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ActiveWorkoutCubit>();
    return BlocConsumer<ActiveWorkoutCubit, ActiveWorkoutState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          current.failure != null ||
          previous.savedProgramId != current.savedProgramId ||
          !previous.dayUpdated && current.dayUpdated,
      listener: (context, state) {
        if (state.failure case final failure?) {
          showForgeSnackbar(
            context,
            message: failure is NetworkFailure
                ? l10n.errorNetwork
                : state.status == WorkoutStatus.finished &&
                      state.workout!.isFromProgram
                ? l10n.programActionFailed
                : state.status == WorkoutStatus.finished
                ? l10n.workoutSaveAsProgramFailed(ProgramLimits.maxItemsPerDay)
                : l10n.workoutFinishFailed,
            error: true,
          );
          cubit.failureShown();
        }
        if (state.savedProgramId case final id?) {
          showForgeSnackbar(
            context,
            message: l10n.workoutSavedAsProgram,
            actionLabel: l10n.workoutViewProgram,
            onAction: () => context.go(Routes.program(id, created: true)),
          );
        }
        final updated = state.workout;
        if (state.dayUpdated && updated != null) {
          showForgeSnackbar(
            context,
            message: l10n.summaryDayUpdated(
              l10n.workoutShortName(
                updated,
                context.read<ProgramListCubit>().state.programs,
              ),
            ),
          );
        }
        // Discarded, put away after the summary, or another user; not when
        // leaving the page ended it.
        final page = ModalRoute.of(context);
        if ((state.status == WorkoutStatus.none ||
                state.status == WorkoutStatus.loading) &&
            page != null &&
            page.isActive) {
          // A sheet over the page goes with it, not in its place.
          Navigator.of(context).popUntil((route) => route == page);
          context.canPop() ? context.pop() : context.go(Routes.home);
        }
      },
      builder: (context, state) => switch (state.status) {
        WorkoutStatus.finished => WorkoutSummaryView(state),
        WorkoutStatus.active ||
        WorkoutStatus.finishing => _ActiveWorkout(state),
        _ => const _Loading(),
      },
    );
  }
}

/// The workout loading: shimmering bars where the header, an open card
/// with its rows and two closed cards will be.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    final style = ForgeStyle.of(context);
    final colors = style.colors;
    Widget card(List<Widget> children) => DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(style.radii.lg),
        border: Border.all(color: colors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.md, 14, Gap.md, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: children,
        ),
      ),
    );
    const row = SizedBox(
      height: 42,
      child: Row(
        spacing: Gap.md,
        children: [
          SkeletonBar(width: 28, height: 28, radius: 14),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SkeletonBar(width: 56, height: 10),
            ),
          ),
          SkeletonBar(width: 48, height: 14),
          SkeletonBar(width: 28, height: 14),
          SizedBox(width: 60),
        ],
      ),
    );
    return Scaffold(
      body: PageBody(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: ForgeAppBar.height,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, Gap.md, 14, Gap.xs),
                  child: Row(
                    spacing: 10,
                    children: [
                      ForgeIcon(ForgeIcons.expandMore, color: colors.inkMuted),
                      const Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 6,
                          children: [
                            SkeletonBar(widthFactor: 0.3, height: 24),
                            SkeletonBar(widthFactor: 0.45, height: 10),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Gap.sm,
                    children: [
                      card(const [
                        SkeletonBar(widthFactor: 0.45, height: 14),
                        SkeletonBar(widthFactor: 0.7, height: 10),
                        row,
                        row,
                        row,
                        row,
                      ]),
                      for (var i = 0; i < 2; i++)
                        card(const [
                          SkeletonBar(widthFactor: 0.45, height: 14),
                          SkeletonBar(widthFactor: 0.4, height: 10),
                        ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The exercises above what the moment needs at the bottom
/// ([WorkoutBottom]), the header on top with the time since the start; an
/// empty workout says how to begin.
class _ActiveWorkout extends StatefulWidget {
  const _ActiveWorkout(this.state);
  final ActiveWorkoutState state;

  @override
  State<_ActiveWorkout> createState() => _ActiveWorkoutState();
}

class _ActiveWorkoutState extends State<_ActiveWorkout> {
  final _typing = SetTyping();
  final _places = WorkoutPlaces();
  final _view = GlobalKey<KeepInViewState>();

  /// The set to do that was open before a done one was picked to correct.
  SetRef? _left;

  @override
  void initState() {
    super.initState();
    _typing.addListener(_typingChanged);
  }

  void _typingChanged() {
    if (_typing.typed case final typed?) {
      context.read<ActiveWorkoutCubit>().typingStarted(typed.set);
    }
  }

  @override
  void didUpdateWidget(_ActiveWorkout old) {
    super.didUpdateWidget(old);
    final workout = widget.state.workout!;
    final (before, open) = (old.state.openSet, widget.state.openSet);
    final stands = sameShape(old.state.workout!, workout);
    if (!stands) _left = null;
    if (open == before) return;
    _typing.rowChanged();
    bool done(SetRef ref) => workout.exercises[ref.exercise].sets[ref.set].done;
    if (open == null || !done(open)) {
      _left = null;
    } else if (stands && before != null && !done(before)) {
      _left = before;
    }
  }

  /// Every card is laid out, so any of them can be scrolled to.
  static const _whole = ScrollCacheExtent.pixels(100000);

  @override
  void dispose() {
    _typing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ActiveWorkoutCubit>();
    final workout = state.workout!;
    final seen = context.select(
      (SettingsCubit cubit) =>
          cubit.state.loaded ? cubit.state.settings.seenTips : null,
    );
    final full = workout.exercises.length >= WorkoutLimits.maxExercises;
    void add() => _addExercises(context, workout);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(cubit.leave());
      },
      child: Scaffold(
        appBar: _Header(state),
        body: PageBody(
          child: TapPause(
            child: Column(
              children: [
                if (state.status == WorkoutStatus.finishing)
                  Progress.indeterminate(label: l10n.workoutSaving),
                Expanded(
                  child: KeepInView(
                    key: _view,
                    state: state,
                    typing: _typing,
                    places: _places,
                    child: CustomScrollView(
                      scrollCacheExtent: _whole,
                      slivers: [
                        SliverList.list(
                          children: [
                            if (autoWarmupsTipDue(
                              seen,
                              added: state.warmupsAdded,
                            ))
                              Padding(
                                padding: const EdgeInsets.all(Gap.sm),
                                child: TipBanner(
                                  message: l10n.tipAutoWarmups,
                                  dismissLabel: l10n.tipDismiss,
                                  onDismiss: () => context
                                      .read<SettingsCubit>()
                                      .tipSeen(Tip.autoWarmups),
                                ),
                              ),
                            if (workout.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(Gap.sm),
                                // In place of the exercise cards.
                                child: EmptyView(
                                  icon: ForgeIcons.fitnessCenter,
                                  message: l10n.workoutEmpty,
                                  card: true,
                                  actions: [
                                    ForgeButton(
                                      label: l10n.programAddExercises,
                                      leadingIcon: ForgeIcons.add,
                                      onPressed: add,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        ExerciseCards(
                          state: state,
                          cubit: cubit,
                          typing: _typing,
                          places: _places,
                          picker: Routes.workoutPicker,
                          exerciseRoute: Routes.workoutExercise,
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            Gap.sm,
                            0,
                            Gap.sm,
                            // With no bar the list ends over the home
                            // indicator.
                            Gap.xl + MediaQuery.paddingOf(context).bottom,
                          ),
                          sliver: SliverList.list(
                            children: [
                              if (!workout.isEmpty && !full)
                                Padding(
                                  padding: const EdgeInsets.all(Gap.sm),
                                  child: ForgeAddButton(
                                    label: l10n.programAddExercises,
                                    onPressed: add,
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.all(Gap.sm),
                                child: WorkoutNoteCard(
                                  note: workout.note,
                                  onSaved: cubit.setNote,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                WorkoutBottom(
                  state: state,
                  cubit: cubit,
                  typing: _typing,
                  left: _left,
                  onTouched: () => _view.currentState?.showOpenRow(),
                  onFinish: () => finishWorkout(context, state),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addExercises(BuildContext context, Workout workout) async {
    final cubit = context.read<ActiveWorkoutCubit>();
    final language = context.appLanguageCode;
    final picked = await context.push<List<Exercise>>(
      Routes.workoutPicker(
        max: WorkoutLimits.maxExercises - workout.exercises.length,
        multiple: true,
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      cubit.addExercises(picked, language);
    }
  }
}

/// The grabber, then minimize, the workout's name with the selected
/// exercise's place under it, the time since the start, Finish (its loading
/// state while it finishes) and ⋯ with Discard workout.
class _Header extends StatelessWidget implements PreferredSizeWidget {
  const _Header(this.state);
  final ActiveWorkoutState state;

  @override
  Size get preferredSize => ForgeAppBar.valuePreferredSize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final workout = state.workout!;
    final finishing = state.status == WorkoutStatus.finishing;
    final programs = context.select(
      (ProgramListCubit cubit) => cubit.state.programs,
    );
    // The grabber under the status bar, the header under it.
    return DragToClose(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: ForgeStyle.of(context).colors.ground,
            child: const SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.only(top: Gap.sm),
                child: ForgeGrabber(),
              ),
            ),
          ),
          MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: largestTightText,
              child: _bar(context, l10n, workout, finishing, programs),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(
    BuildContext context,
    AppLocalizations l10n,
    Workout workout,
    bool finishing,
    List<Program> programs,
  ) => EverySecond(
    builder: (context) => ForgeAppBar.value(
      leading: ForgeAppBarAction.icon(
        icon: ForgeIcons.expandMore,
        label: l10n.workoutMinimize,
        onPressed: () => context.pop(),
      ),
      value: l10n.elapsedText(state.elapsedAt(clock.now())),
      title: l10n.workoutShortName(workout, programs),
      subtitle: l10n.workoutHeaderPlace(workout, state.selection),
      actions: [
        ForgeButton(
          label: l10n.workoutFinish,
          onPressed: () => finishWorkout(context, state),
          variant: ForgeButtonVariant.text,
          size: ForgeButtonSize.small,
          loading: finishing,
        ),
        Builder(
          builder: (button) => ForgeAppBarAction.icon(
            icon: ForgeIcons.moreHoriz,
            label: l10n.workoutMenu,
            onPressed: finishing
                ? null
                : () => showForgeMenu(
                    context: button,
                    items: [
                      ForgeMenuItem(
                        label: l10n.workoutDiscard,
                        icon: ForgeIcons.delete,
                        destructive: true,
                        onTap: () => _discard(context, state),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    ),
  );

  Future<void> _discard(BuildContext context, ActiveWorkoutState state) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<ActiveWorkoutCubit>();
    if (state.workout!.isEmpty ||
        await confirmChoice(
          context,
          title: l10n.workoutDiscardTitle,
          body: l10n.workoutDiscardBody,
          cancel: l10n.cancel,
          confirm: l10n.workoutDiscardConfirm,
          destructive: true,
        )) {
      await cubit.discard();
    }
  }
}

/// Finishes the workout of [state] after asking what needs asking: nothing
/// for an empty one, discarding when no set is ticked, and whether to
/// leave the unticked sets out.
Future<void> finishWorkout(
  BuildContext context,
  ActiveWorkoutState state,
) async {
  final l10n = AppLocalizations.of(context);
  final cubit = context.read<ActiveWorkoutCubit>();
  final workout = state.workout!;
  // Nothing to lose, so nothing to confirm.
  if (workout.isEmpty) return cubit.discard();
  if (workout.doneSetCount == 0) {
    final discard = await confirmChoice(
      context,
      title: l10n.workoutNothingDoneTitle,
      body: l10n.workoutNothingDoneBody,
      cancel: l10n.programKeepEditing,
      confirm: l10n.workoutDiscard,
      destructive: true,
    );
    if (discard) await cubit.discard();
    return;
  }
  final undone = workout.exercises.fold(
    0,
    (count, e) => count + e.sets.where((s) => !s.done).length,
  );
  final total = workout.exercises.fold(0, (count, e) => count + e.sets.length);
  if (undone > 0 &&
      !await confirmChoice(
        context,
        title: l10n.workoutUnfinishedTitle,
        body: l10n.workoutUnfinishedBody(undone),
        cancel: l10n.workoutKeepGoing,
        confirm: l10n.workoutFinishAnyway,
        // With most of the workout still unlogged, finishing is rarely what
        // the tap meant: Keep going leads.
        confirmLeads: undone * 2 <= total,
      )) {
    return;
  }
  await cubit.finish();
}
