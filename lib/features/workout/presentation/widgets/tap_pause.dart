import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Lets no tap through to [child] for [length] after [TapPauseState.start],
/// so the second tap of a hurried double tap on Log does not land on what
/// moved under the finger. Scrolling goes on, and screen readers, which send
/// no touches, are not held up.
class TapPause extends StatefulWidget {
  const TapPause({super.key, required this.child});

  final Widget child;

  static const length = Duration(milliseconds: 500);

  static TapPauseState of(BuildContext context) =>
      context.findAncestorStateOfType<TapPauseState>()!;

  @override
  State<TapPause> createState() => TapPauseState();
}

class TapPauseState extends State<TapPause> {
  Timer? _timer;

  bool get paused => _timer != null;

  void start() {
    _timer?.cancel();
    _timer = Timer(TapPause.length, () => _timer = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    excludeFromSemantics: true,
    gestures: {
      _TapSwallower: GestureRecognizerFactoryWithHandlers<_TapSwallower>(
        () => _TapSwallower(active: () => paused),
        (_) {},
      ),
    },
    child: widget.child,
  );
}

/// Wins every tap that begins while [active], over whatever is under it.
class _TapSwallower extends OneSequenceGestureRecognizer {
  _TapSwallower({required this.active});

  final bool Function() active;

  Offset _down = Offset.zero;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      active() && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _down = event.position;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent &&
        (event.position - _down).distance >
            computeHitSlop(event.kind, gestureSettings)) {
      resolve(GestureDisposition.rejected);
    } else if (event is PointerUpEvent) {
      resolve(GestureDisposition.accepted);
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void didStopTrackingLastPointer(int pointer) =>
      resolve(GestureDisposition.rejected);

  @override
  String get debugDescription => 'tap pause';
}
