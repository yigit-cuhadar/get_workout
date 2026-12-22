import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../core/grouping.dart';
import '../domain/set_selection.dart';
import '../domain/workout.dart';
import 'active_workout_cubit.dart';
import 'set_typing.dart';
import 'workout_editor.dart';

/// Where the workout page's cards and rows are, to scroll to them.
class WorkoutPlaces {
  final _cards = <int, GlobalKey>{};
  final _rows = <SetRef, GlobalKey>{};

  /// Card [block] of [groupBlocks].
  GlobalKey card(int block) => _cards.putIfAbsent(block, GlobalKey.new);

  GlobalKey row(SetRef ref) => _rows.putIfAbsent(ref, GlobalKey.new);
}

/// Keeps the open row of [child], the list of cards, in view: when another
/// one opens, and when the keyboard or a bar takes room from the list,
/// unless the user had scrolled away from it. An exercise just finished
/// comes to the top with its effort question, the next one under it.
class KeepInView extends StatefulWidget {
  const KeepInView({
    super.key,
    required this.state,
    required this.typing,
    required this.places,
    required this.child,
  });

  final ActiveWorkoutState state;
  final SetTyping typing;
  final WorkoutPlaces places;
  final Widget child;

  @override
  State<KeepInView> createState() => _KeepInViewState();
}

class _KeepInViewState extends State<KeepInView> {
  static const double _margin = 8;

  /// The list's height as last laid out.
  double? _height;

  @override
  void initState() {
    super.initState();
    final state = widget.state;
    _revealAfterLayout(
      asked: unratedSet(state.workout, state.asking) != null,
      opened: true,
    );
  }

  @override
  void didUpdateWidget(KeepInView old) {
    super.didUpdateWidget(old);
    final (before, now) = (old.state, widget.state);
    final asked =
        now.workout!.doneSetCount > before.workout!.doneSetCount &&
        _askedBlock(now) != null &&
        _askedBlock(now) != _askedBlock(before);
    final opened = _openBlock(now) != _openBlock(before);
    if (asked || opened || now.openSet != before.openSet) {
      _revealAfterLayout(asked: asked, opened: opened);
    }
  }

  static int? _openBlock(ActiveWorkoutState state) =>
      _blockOf(state, state.selection?.exercise);

  static int? _askedBlock(ActiveWorkoutState state) => _blockOf(
    state,
    state.asking.where((i) => state.askedSet(i) != null).firstOrNull,
  );

  static int? _blockOf(ActiveWorkoutState state, int? exercise) =>
      exercise == null
      ? null
      : groupBlocks(state.workout!.exercises)
            .indexWhere((b) => exercise >= b.$1 && exercise < b.$2);

  void _revealAfterLayout({required bool asked, required bool opened}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reveal(asked: asked, opened: opened);
      });

  RenderBox? _box(GlobalKey? key) {
    final box = key?.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box : null;
  }

  RenderBox? _card(int? block) =>
      block == null ? null : _box(widget.places.card(block));

  /// The open row; once every set is done, the card with the question.
  RenderBox? get _wanted {
    final open = widget.state.openSet;
    return open != null
        ? _box(widget.places.row(open))
        : _card(_askedBlock(widget.state));
  }

  static double _atTop(RenderBox box) =>
      RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;

  static double _atBottom(RenderBox box) =>
      RenderAbstractViewport.of(box).getOffsetToReveal(box, 1).offset;

  void _reveal({bool asked = false, bool opened = false}) {
    final askedCard = asked ? _card(_askedBlock(widget.state)) : null;
    final openCard = opened ? _card(_openBlock(widget.state)) : null;
    final wanted = _wanted;
    final any = wanted ?? openCard ?? askedCard;
    if (any == null) return;
    final position = _positionOf(any);
    if (position == null) return;
    var offset = position.pixels;
    if (askedCard != null) {
      offset = _atTop(askedCard);
    } else if (openCard != null) {
      offset = math.min(offset, _atTop(openCard));
    }
    if (wanted != null) {
      final least = _atBottom(wanted) + _margin;
      final most = _atTop(wanted) - _margin;
      if (least <= most) {
        offset = offset.clamp(least, most);
      } else if (widget.state.openSet == null) {
        // The question is at the card's end.
        offset = least;
      } else if (widget.typing.typed == null) {
        offset = most;
      }
      // Else the box typed in keeps itself in view.
    }
    offset = offset.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((offset - position.pixels).abs() > 0.5) position.jumpTo(offset);
  }

  ScrollPosition? _positionOf(RenderBox box) {
    for (final key in [
      if (widget.state.openSet case final open?) widget.places.row(open),
      if (_openBlock(widget.state) case final block?) widget.places.card(block),
      if (_askedBlock(widget.state) case final block?)
        widget.places.card(block),
    ]) {
      if (key.currentContext case final context?) {
        return Scrollable.maybeOf(context)?.position;
      }
    }
    return null;
  }

  bool _measured(ScrollMetricsNotification notification) {
    if (notification.depth != 0) return false;
    final metrics = notification.metrics;
    final height = metrics.viewportDimension;
    final before = _height;
    _height = height;
    final wanted = _wanted;
    if (before == null || height >= before || wanted == null) return false;
    final open = widget.state.openSet;
    final typed = open != null && widget.typing.typed?.set == open;
    final wasInView =
        _atTop(wanted) >= metrics.pixels - 0.5 &&
        _atBottom(wanted) - (before - height) <= metrics.pixels + 0.5;
    if (typed || wasInView) _reveal();
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: _measured,
        child: widget.child,
      );
}
