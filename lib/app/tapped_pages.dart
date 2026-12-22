import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';

import 'router.dart';

/// Opens the page a tapped notification or lock-screen activity leads to,
/// once the app is past its start ([isPastStart]) and no paywall that may
/// not be closable is open ([offeringPaywallOpen]): until then the tap is
/// held, the last one only, and only for the user it was tapped for.
class TappedPages {
  TappedPages(this._router, {required this._userId}) {
    _router.routerDelegate.addListener(_check);
  }

  final GoRouter _router;

  /// The signed-in user now; null while not known.
  final String? Function() _userId;
  Destination? Function(List<String> open)? _tapped;
  String? _tappedFor;

  RouteMatchList get _stack => _router.routerDelegate.currentConfiguration;

  static bool _pastStart(List<String> open) =>
      open.isNotEmpty && isPastStart(open.last);

  /// [destination] is asked when the page may open, with the pages open
  /// then ([openLocations]); null stays. A tap that already stays on the
  /// pages open now is not held: closing the paywall would open it again.
  void open(Destination? Function(List<String> open) destination) {
    final open = openLocations(_stack);
    final stays = _pastStart(open) && destination(open) == null;
    _tapped = stays ? null : destination;
    _tappedFor = _userId();
    _check();
  }

  /// After the frame: never from inside the router delegate's own
  /// notification.
  void _check() {
    if (_tapped == null) return;
    // A tap that launches the app comes before its user is known.
    _tappedFor ??= _userId();
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => _open())
      ..ensureVisualUpdate();
  }

  void _open() {
    final tapped = _tapped;
    if (tapped == null) return;
    final open = openLocations(_stack);
    if (!_pastStart(open) || offeringPaywallOpen(_stack)) return;
    _tapped = null;
    if (_tappedFor != _userId()) return;
    final destination = tapped(open);
    if (destination == null) return;
    if (destination.push) {
      unawaited(_router.push(destination.to));
    } else {
      _router.go(destination.to);
    }
  }

  void dispose() {
    _tapped = null;
    _router.routerDelegate.removeListener(_check);
  }
}
