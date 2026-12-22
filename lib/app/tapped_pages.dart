import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';

import 'router.dart';

/// Opens the page a tapped notification or lock-screen activity leads to,
/// once the app is past its start ([isPastStart]) and no paywall that may
/// not be closable is open ([offeringPaywallOpen]): until then the tap is
/// held, the last one only.
class TappedPages {
  TappedPages(this._router) {
    _router.routerDelegate.addListener(_check);
  }

  final GoRouter _router;
  Destination? Function(List<String> open)? _tapped;

  /// [destination] is asked when the page may open, with the pages open
  /// then ([openLocations]); null stays.
  void open(Destination? Function(List<String> open) destination) {
    _tapped = destination;
    _check();
  }

  /// After the frame: never from inside the router delegate's own
  /// notification.
  void _check() {
    if (_tapped == null) return;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => _open())
      ..ensureVisualUpdate();
  }

  void _open() {
    final tapped = _tapped;
    if (tapped == null) return;
    final stack = _router.routerDelegate.currentConfiguration;
    final open = openLocations(stack);
    if (open.isEmpty || !isPastStart(open.last) || offeringPaywallOpen(stack)) {
      return;
    }
    _tapped = null;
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
