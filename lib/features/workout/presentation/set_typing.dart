import 'dart:async';

import 'package:flutter/widgets.dart';

import '../domain/workout.dart';

/// A value of set [set] that can be typed: its weight or its [count] (reps
/// or seconds), of the set itself or of its [drop].
typedef TypedValue = ({SetRef set, int? drop, bool count});

/// The keyboard focus of the value boxes on the workout page, one for each
/// value of each set, so a box can be typed in from outside: from a closed
/// row, the step bar or a refused log. Notifies when [typed] changes.
class SetTyping extends ChangeNotifier {
  final _nodes = <TypedValue, FocusNode>{};
  TypedValue? _typed;
  bool _disposed = false;

  /// The value being typed, null for none.
  TypedValue? get typed => _typed;

  FocusNode nodeOf(TypedValue value) =>
      _nodes.putIfAbsent(value, () => FocusNode()..addListener(_changed));

  /// Opens the keyboard in the box of [value], or once its row is open.
  void start(TypedValue value) => nodeOf(value).requestFocus();

  /// Closes the keyboard.
  void stop() {
    if (_typed case final typed?) nodeOf(typed).unfocus();
  }

  /// Another row may have opened in place of the one typed in: its boxes
  /// are gone, which no node tells. After the focus asked for meanwhile has
  /// moved, so that typing on in the new row is no end of it.
  void rowChanged() => WidgetsBinding.instance.addPostFrameCallback(
    (_) => scheduleMicrotask(() {
      if (!_disposed) _changed();
    }),
  );

  void _changed() {
    final typed = _nodes.entries
        .where((entry) => entry.value.hasFocus)
        .firstOrNull
        ?.key;
    if (typed == _typed) return;
    _typed = typed;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final node in _nodes.values) {
      node
        ..removeListener(_changed)
        ..dispose();
    }
    super.dispose();
  }
}
