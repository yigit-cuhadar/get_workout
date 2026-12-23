import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/grouping.dart';
import '../../../l10n/app_localizations.dart';
import '../../exercises/presentation/equipment_cubit.dart';
import '../../exercises/presentation/widgets/exercise_motion_button.dart';
import '../../programs/presentation/program_text.dart';
import '../../settings/domain/user_settings.dart';
import '../../settings/presentation/settings_cubit.dart';
import '../domain/workout.dart';
import '../domain/warmups.dart';
import '../../programs/presentation/exercise_picker_page.dart';
import 'active_workout_cubit.dart';
import 'effort_views.dart';
import 'keep_in_view.dart';
import 'progression_view.dart';
import 'set_rows.dart';
import 'set_typing.dart';
import 'widgets/exercise_card.dart';
import 'widgets/large_text.dart';
import 'workout_editor.dart';
import 'workout_editor_view.dart';
import 'workout_text.dart';
import '../../settings/presentation/app_language.dart';

/// The exercises of the workout in progress, as a sliver: a card for each
/// one or each superset or circuit. Only the card of the selected set is
/// open, showing its sets as rows under today's target; the others say
/// their plan and last time, or what was done, on one line, and tapping one
/// opens it. What was finished last asks on its card how hard it was.
/// [picker] is the route of the exercise picker above the page.
///
/// Holding an exercise's header shows every card as its one-line exercises,
/// then drags its card (a group as one) to another place; once it is
/// dropped the cards open as before, the selection having followed its
/// exercise. Screen readers move a card up or down instead.
class ExerciseCards extends StatefulWidget {
  const ExerciseCards({
    super.key,
    required this.state,
    required this.cubit,
    required this.typing,
    required this.places,
    required this.picker,
    required this.exerciseRoute,
  });

  final ActiveWorkoutState state;
  final ActiveWorkoutCubit cubit;
  final SetTyping typing;
  final WorkoutPlaces places;
  final String Function({required int max, required bool multiple}) picker;

  /// Where an exercise's detail page opens above the page.
  final String Function(String id) exerciseRoute;

  @override
  State<ExerciseCards> createState() => _ExerciseCardsState();
}

/// A pointer held on the header of [exercise] since [down].
typedef _Hold = ({int pointer, int exercise, Offset down});

/// The drag of a card goes through these, all owned by
/// [_ExerciseCardsState]: a header is held as long as a long press, the
/// cards collapse to their lines, the held line is scrolled back under the
/// finger, and only then is the drag let start ([_HoldGate.open]), so it
/// measures the one-line card; once the finger is lifted the cards expand
/// when the drop has been applied (or at the latest after [_dropFallback]).
/// Any pointer end, a scroll first, or the page going away ends it.
class _ExerciseCardsState extends State<ExerciseCards> {
  /// The held exercise's line while [_collapsed].
  final _heldLine = GlobalKey();

  _Hold? _hold;

  /// The drag of the held header, waiting for [_HoldGate.open].
  _HoldGate? _gate;

  /// The gate a header just made, before [_holdStarted] takes it.
  _HoldGate? _newGate;

  /// Where the held pointer is now.
  Offset _finger = Offset.zero;
  Timer? _holdTimer;

  /// Every card shows only its one-line exercises: from the moment a header
  /// is held until its card is dropped, so the dragged card and the list
  /// are short. Headers cannot be held meanwhile.
  bool _collapsed = false;
  bool _dragging = false;
  Animation<double>? _proxyAnimation;
  Timer? _dropTimer;

  /// Expands the cards should the drop's own end not be seen (a drag the
  /// list cancelled); longer than the drop animation.
  static const _dropFallback = Duration(milliseconds: 500);

  @override
  void dispose() {
    _endTracking();
    _dropTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverReorderableList(
    itemCount: groupBlocks(widget.state.workout!.exercises).length,
    onReorderStart: (_) => _dragging = true,
    onReorderItem: widget.cubit.moveBlock,
    proxyDecorator: (_, index, animation) {
      _expandWhenDropped(animation);
      // The proxy is built in the navigator's overlay, above this page's
      // providers: it gets those its cards read, and no drag listeners.
      return MultiBlocProvider(
        providers: [
          BlocProvider.value(value: context.read<SettingsCubit>()),
          BlocProvider.value(value: context.read<EquipmentCubit>()),
        ],
        child: _card(index, proxy: true),
      );
    },
    itemBuilder: (context, index) => _card(index, key: ValueKey(index)),
  );

  /// Card [block] of [groupBlocks]; as the drag's [proxy], only its lines.
  Widget _card(int block, {Key? key, bool proxy = false}) {
    final exercises = widget.state.workout!.exercises;
    final blocks = groupBlocks(exercises);
    final (start, _) = blocks[block];
    // Nothing to hold while a card moves or edits are refused.
    final holdable = !proxy && !_collapsed && widget.cubit.canEdit;
    final moves = holdable ? _moves(block, blocks.length) : null;
    final card = _Card(
      key: proxy ? null : widget.places.card(block),
      block: block,
      form: proxy
          ? ExerciseCardForm.lifted
          : _collapsed
          ? ExerciseCardForm.line
          : null,
      state: widget.state,
      cubit: widget.cubit,
      typing: widget.typing,
      places: widget.places,
      picker: widget.picker,
      exerciseRoute: widget.exerciseRoute,
      wrapLine: (item, line) {
        final exercise = start + item;
        var wrapped = line;
        if (moves != null) {
          wrapped = Semantics(
            customSemanticsActions: moves,
            child: Listener(
              onPointerDown: (event) => _holdStarted(event, exercise),
              child: _HoldDragStartListener(
                index: block,
                onGate: (gate) => _newGate = gate,
                child: wrapped,
              ),
            ),
          );
        }
        return _collapsed && !proxy && _hold?.exercise == exercise
            ? KeyedSubtree(key: _heldLine, child: wrapped)
            : wrapped;
      },
    );
    return KeyedSubtree(key: key, child: card);
  }

  Map<CustomSemanticsAction, VoidCallback> _moves(int block, int count) {
    final labels = WidgetsLocalizations.of(context);
    return {
      if (block > 0)
        CustomSemanticsAction(label: labels.reorderItemUp): () =>
            widget.cubit.moveBlock(block, block - 1),
      if (block < count - 1)
        CustomSemanticsAction(label: labels.reorderItemDown): () =>
            widget.cubit.moveBlock(block, block + 1),
    };
  }

  /// Follows the pointer down on exercise [exercise]'s header, wherever the
  /// header goes, and collapses the cards once it is held as long as a
  /// long press. The header's [_HoldDragStartListener] has made [_gate]
  /// just before.
  void _holdStarted(PointerDownEvent event, int exercise) {
    final gate = _newGate;
    _newGate = null;
    if (_hold != null || _collapsed || _dragging) {
      gate?.reject();
      return;
    }
    _gate = gate;
    _hold = (pointer: event.pointer, exercise: exercise, down: event.position);
    _finger = event.position;
    GestureBinding.instance.pointerRouter.addRoute(event.pointer, _held);
    _holdTimer = Timer(kLongPressTimeout, _collapse);
  }

  void _held(PointerEvent event) {
    final hold = _hold;
    if (hold == null) return;
    if (event is PointerMoveEvent) {
      _finger = event.position;
      final slop = computeHitSlop(
        event.kind,
        MediaQuery.maybeGestureSettingsOf(context),
      );
      // Moved before the drag started: a scroll, so no drag comes.
      if (!_dragging && (event.position - hold.down).distance > slop) {
        _holdEnded();
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _holdEnded();
    }
  }

  void _holdEnded() {
    _endTracking();
    if (_dragging) {
      _dropTimer = Timer(_dropFallback, _expand);
    } else {
      _expand();
    }
  }

  void _endTracking() {
    _holdTimer?.cancel();
    _holdTimer = null;
    // A drag that has not started never will.
    _gate?.reject();
    _gate = null;
    if (_hold case final hold?) {
      GestureBinding.instance.pointerRouter.removeRoute(hold.pointer, _held);
    }
    _hold = null;
  }

  void _collapse() {
    if (!mounted || _hold == null) return;
    setState(() => _collapsed = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _keepUnderFinger());
  }

  /// Scrolls the held exercise's line back under the finger, the open card
  /// above it having shrunk, then lets the drag start once that is laid
  /// out. A line laid out of reach gets no drag.
  void _keepUnderFinger() {
    if (!mounted || _hold == null) return;
    final line = _heldLine.currentContext?.findRenderObject();
    if (line is! RenderBox || !line.hasSize) return _holdEnded();
    final position = Scrollable.of(context).position;
    final centre = line.localToGlobal(line.size.center(Offset.zero)).dy;
    position.jumpTo(
      (position.pixels + centre - _finger.dy).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _hold == null) return;
      final line = _heldLine.currentContext?.findRenderObject();
      if (line is! RenderBox || !line.hasSize) return _holdEnded();
      final gate = _gate;
      _gate = null;
      gate?.open();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Expands the cards once [animation], the dragged card's, has carried it
  /// to where it was dropped and the drop has been applied.
  void _expandWhenDropped(Animation<double> animation) {
    if (identical(animation, _proxyAnimation)) return;
    _proxyAnimation = animation;
    animation.addListener(() {
      // The list applies the drop right after this last tick, in the same
      // frame the cards expand in.
      if (animation.isDismissed) _expand();
    });
  }

  void _expand() {
    _dropTimer?.cancel();
    _dragging = false;
    _proxyAnimation = null;
    if (mounted && _collapsed) setState(() => _collapsed = false);
  }
}

/// Starts dragging card [index] only when its [_HoldGate], handed to
/// [onGate], opens.
class _HoldDragStartListener extends ReorderableDragStartListener {
  const _HoldDragStartListener({
    required super.index,
    required this.onGate,
    required super.child,
  });

  final ValueChanged<_HoldGate> onGate;

  @override
  MultiDragGestureRecognizer createRecognizer() =>
      _HoldRecognizer(onGate: onGate, debugOwner: this);
}

class _HoldRecognizer extends MultiDragGestureRecognizer {
  _HoldRecognizer({required this.onGate, super.debugOwner});

  final ValueChanged<_HoldGate> onGate;

  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) {
    final gate = _HoldGate(event.position, event.kind, gestureSettings);
    onGate(gate);
    return gate;
  }

  @override
  String get debugDescription => 'hold to drag';
}

/// A pointer that drags only once [open]ed, and gives way to a scroll if
/// it moves first.
class _HoldGate extends MultiDragPointerState {
  _HoldGate(super.initialPosition, super.kind, super.gestureSettings);

  bool _open = false;
  bool _done = false;
  GestureMultiDragStartCallback? _starter;

  /// Lets the drag start: claims the pointer, or starts at once when it
  /// was already given.
  void open() {
    if (_done || _open) return;
    _open = true;
    final starter = _starter;
    _starter = null;
    starter != null
        ? starter(initialPosition)
        : resolve(GestureDisposition.accepted);
  }

  /// Gives the pointer up; no drag starts.
  void reject() {
    if (_done || _open) return;
    _done = true;
    resolve(GestureDisposition.rejected);
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    if (_done) return;
    _open ? starter(initialPosition) : _starter = starter;
  }

  @override
  void checkForResolutionAfterMove() {
    if (_open || _done) return;
    if (pendingDelta!.distance > computeHitSlop(kind, gestureSettings)) {
      reject();
    }
  }

  @override
  void dispose() {
    _done = true;
    super.dispose();
  }
}

/// Card [block] of [groupBlocks] as an [ExerciseCard]: open when it has
/// the selected set, else collapsed, unless [form] says otherwise. Within
/// an open group, tapping an exercise moves the selection to it; tapping a
/// collapsed one opens it.
class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.block,
    required this.form,
    required this.state,
    required this.cubit,
    required this.typing,
    required this.places,
    required this.picker,
    required this.exerciseRoute,
    required this.wrapLine,
  });

  final int block;
  final ExerciseCardForm? form;
  final ActiveWorkoutState state;
  final ActiveWorkoutCubit cubit;
  final SetTyping typing;
  final WorkoutPlaces places;
  final String Function({required int max, required bool multiple}) picker;
  final String Function(String id) exerciseRoute;
  final Widget Function(int item, Widget line) wrapLine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unit = context.select(
      (SettingsCubit cubit) => cubit.state.settings.weightUnit,
    );
    final exercises = state.workout!.exercises;
    final (start, end) = groupBlocks(exercises)[block];
    final selected = state.selection?.exercise;
    final grouped = end - start > 1;
    final form =
        this.form ??
        (selected != null && selected >= start && selected < end
            ? ExerciseCardForm.open
            : ExerciseCardForm.collapsed);
    final open = form == ExerciseCardForm.open;
    final group = grouped
        ? l10n.groupLabel(exercises[start].group!, end - start)
        : null;
    final roundRest = group == null || !open ? null : cubit.roundRestS(start);
    return Padding(
      padding: const EdgeInsets.all(Gap.sm),
      child: ExerciseCard(
        form: form,
        optionsLabel: l10n.programItemActions,
        group: roundRest == null
            ? group
            : l10n.workoutGroupRest(
                group!,
                l10n.elapsedText(Duration(seconds: roundRest)),
              ),
        wrapLine: wrapLine,
        rows: open
            ? _rows(start, end, grouped ? selected! : start, unit)
            : null,
        effort: FinishedEffort.asked(state, start, end)
            ? FinishedEffort(state: state, cubit: cubit, start: start, end: end)
            : null,
        items: [
          for (var i = start; i < end; i++)
            _item(context, i, open: open, grouped: grouped, unit: unit),
        ],
      ),
    );
  }

  /// The sets from exercise [start] to before [end], under today's target
  /// of [suggested]: the card's exercise, or the selected one of a group.
  Widget _rows(int start, int end, int suggested, WeightUnit unit) {
    final progression = cubit.progressionCard(suggested);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (progression != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: Gap.xs,
            ),
            child: ProgressionView(
              card: progression,
              exercise: state.workout!.exercises[suggested],
              index: suggested,
              running: cubit,
              unit: unit,
              letter: end - start == 1
                  ? null
                  : groupItemLabel(state.workout!.exercises, suggested),
            ),
          ),
        SetRows(
          state: state,
          cubit: cubit,
          typing: typing,
          places: places,
          start: start,
          end: end,
        ),
      ],
    );
  }

  ExerciseCardItem _item(
    BuildContext context,
    int index, {
    required bool open,
    required bool grouped,
    required WeightUnit unit,
  }) {
    final l10n = AppLocalizations.of(context);
    final exercises = state.workout!.exercises;
    final exercise = exercises[index];
    final total = exercise.sets.length;
    final done = exercise.doneSets.length;
    final known = state.stats.containsKey(exercise.exerciseId);
    final last = state.stats[exercise.exerciseId]?.last;
    return ExerciseCardItem(
      name: exercise.name,
      count: l10n.exerciseCardCount(done, total),
      progress: total == 0 ? 0 : done / total,
      allDone: total > 0 && done == total,
      letter: grouped ? groupItemLabel(exercises, index) : null,
      current: grouped && state.openSet?.exercise == index,
      summary: open
          ? null
          : l10n.closedCardText(exercise, last, unit, known: known),
      details: !open
          ? const []
          : grouped
          ? [?l10n.goalText(exercise, unit), ?exercise.note]
          : l10n.openCardLines(
              exercise,
              last,
              unit,
              known: known,
              apart: isLargeText(context),
            ),
      openAction: open
          ? ExerciseMotionButton(
              key: ValueKey(exercise.exerciseId),
              exerciseId: exercise.exerciseId,
              detailRoute: exerciseRoute(exercise.exerciseId),
            )
          : null,
      onTap: !open || grouped ? () => cubit.openExercise(index) : null,
      onOptions: (button) => ExerciseMenu(
        index: index,
        state: state,
        editor: cubit,
        running: cubit,
        picker: picker,
        exerciseRoute: exerciseRoute,
      ).show(button),
    );
  }
}

/// The actions on exercise [index]: swap, its detail page, note, group;
/// in the workout in progress ([running]) its rest and warm-ups; remove.
class ExerciseMenu {
  const ExerciseMenu({
    required this.index,
    required this.state,
    required this.editor,
    required this.running,
    required this.picker,
    required this.exerciseRoute,
  });

  final int index;
  final EditedWorkout state;
  final WorkoutEditor<EditedWorkout> editor;
  final RunningWorkout? running;
  final String Function({required int max, required bool multiple}) picker;

  /// Where an exercise's detail page opens above the page.
  final String Function(String id) exerciseRoute;

  /// Opens under [button], the exercise's menu button.
  void show(BuildContext button) =>
      showForgeMenu(context: button, items: items(button));

  /// The menu's rows; [button] is where it opens.
  List<ForgeMenuItem> items(BuildContext button) {
    final l10n = AppLocalizations.of(button);
    final exercises = state.workout!.exercises;
    final exercise = exercises[index];
    final running = this.running;
    return [
      // Nothing is left to move once every set is done.
      if (exercise.sets.isEmpty || exercise.sets.any((set) => !set.done))
        ForgeMenuItem(
          label: l10n.workoutSwap,
          icon: ForgeIcons.sync,
          onTap: () => _swap(button),
        ),
      ForgeMenuItem(
        label: l10n.workoutExerciseDetails,
        icon: ForgeIcons.info,
        onTap: () => button.push(exerciseRoute(exercise.exerciseId)),
      ),
      ForgeMenuItem(
        label: exercise.note == null
            ? l10n.workoutAddNote
            : l10n.workoutEditNote,
        icon: ForgeIcons.edit,
        onTap: () => _editNote(button, exercise),
      ),
      if (canLinkWithNext(exercises, index))
        ForgeMenuItem(
          label: linkedSize(exercises, index) == 2
              ? l10n.programMakeSuperset
              : l10n.programMakeCircuit,
          icon: ForgeIcons.dragHandle,
          onTap: () => editor.linkWithNext(index),
        ),
      if (exercise.group != null)
        ForgeMenuItem(
          label: l10n.programUngroup,
          icon: ForgeIcons.remove,
          onTap: () => editor.ungroup(index),
        ),
      if (running != null)
        ForgeMenuItem(
          label: l10n.workoutRestTimeRow(
            l10n.elapsedText(Duration(seconds: running.exerciseRestS(index))),
          ),
          icon: ForgeIcons.timer,
          onTap: () => _editRest(button, running),
        ),
      if (editor.warmupSettings != null && takesWarmups(exercise.loggingType))
        ForgeMenuItem(
          label: l10n.workoutWarmupSets,
          icon: ForgeIcons.trendingUp,
          onTap: () => editor.toggleWarmups(index),
        ),
      ForgeMenuItem(
        label: l10n.workoutRemoveExercise,
        icon: ForgeIcons.delete,
        destructive: true,
        onTap: () => _remove(button, exercise),
      ),
    ];
  }

  /// The rest after each set of the exercise, or each round of its group,
  /// picked from [restChoicesS] in a sheet.
  Future<void> _editRest(BuildContext context, RunningWorkout running) async {
    final l10n = AppLocalizations.of(context);
    final exercises = state.workout!.exercises;
    final exercise = exercises[index];
    final current = running.exerciseRestS(index);
    final (start, end) = groupRange(exercises, index);
    final seconds = await showForgeBottomSheet<int>(
      context: context,
      builder: (context) => ForgeBottomSheet(
        title: l10n.workoutRestTimeTitle,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Gap.sm,
            children: [
              Text(
                exercise.group == null
                    ? l10n.workoutRestAfterEachSet(exercise.name)
                    : l10n.workoutRestAfterEachRound(
                        l10n.groupLabel(exercise.group!, end - start),
                      ),
                style: Theme.of(context).textTheme.bodySmall!
                    .copyWith(color: ForgeStyle.of(context).colors.inkMuted),
              ),
              ChoiceGrid.list(
                form: ChoiceListForm.inline,
                options: [
                  for (final seconds in restChoicesS)
                    ChoiceOption(
                      label: l10n.elapsedText(Duration(seconds: seconds)),
                    ),
                ],
                selected: switch (restChoicesS.indexOf(current)) {
                  -1 => null,
                  final i => i,
                },
                onSelected: (i) => Navigator.pop(context, restChoicesS[i]),
              ),
            ],
          ),
        ),
      ),
    );
    if (seconds != null) running.setExerciseRest(index, seconds);
  }

  /// The picked exercise takes its place; done sets stay, which a full
  /// workout has no room for (see [WorkoutEditor.swapExercise]).
  Future<void> _swap(BuildContext context) async {
    final language = context.appLanguageCode;
    final exercise = state.workout!.exercises[index];
    final id = await pickSwap(
      context,
      exerciseId: exercise.exerciseId,
      logged: exercise.doneSets.where((set) => !set.isWarmup).length,
      warmups: exercise.doneSets.where((set) => set.isWarmup).length,
      picker: picker,
    );
    final replacement = editor.knownExercises[id];
    if (replacement == null ||
        editor.swapExercise(index, replacement, language) ||
        !context.mounted) {
      return;
    }
    showForgeSnackbar(
      context,
      message: AppLocalizations.of(context).workoutAddFailed,
      error: true,
    );
  }

  Future<void> _editNote(BuildContext context, WorkoutExercise exercise) async {
    final l10n = AppLocalizations.of(context);
    var text = exercise.note ?? '';
    final saved = await showForgeBottomSheet<bool>(
      context: context,
      builder: (context) => ForgeBottomSheet(
        title: l10n.workoutExerciseNoteTitle(exercise.name),
        action: ForgeButton(
          label: l10n.programSave,
          onPressed: () => Navigator.pop(context, true),
          size: ForgeButtonSize.large,
        ),
        child: NoteField(
          initial: exercise.note,
          label: l10n.workoutExerciseNote,
          hint: l10n.workoutNoteHint,
          maxLength: WorkoutLimits.maxExerciseNoteLength,
          onChanged: (changed) => text = changed,
          autofocus: true,
        ),
      ),
    );
    if (saved == true) editor.setExerciseNote(index, text);
  }

  Future<void> _remove(BuildContext context, WorkoutExercise exercise) async {
    final l10n = AppLocalizations.of(context);
    if (exercise.doneSets.isNotEmpty &&
        !await confirmChoice(
          context,
          title: l10n.workoutRemoveExerciseTitle,
          body: l10n.workoutRemoveExerciseBody(exercise.sets.length),
          cancel: l10n.cancel,
          confirm: l10n.programRemoveItem,
          destructive: true,
        )) {
      return;
    }
    editor.removeExercise(index);
  }
}

/// The rests offered for an exercise in the workout, in seconds.
const restChoicesS = [60, 90, 120, 150, 180, 240];
