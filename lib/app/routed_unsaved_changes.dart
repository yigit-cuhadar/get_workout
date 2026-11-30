import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:forge_ui/forge_ui.dart';
import 'package:go_router/go_router.dart';

/// [UnsavedChanges] on go_router: a page sits at its matched location, and
/// is shown before it asks with its tab up and anything above the tabs (the
/// workout, the paywall) put away.
class RoutedUnsavedChanges extends UnsavedChanges {
  RoutedUnsavedChanges() : super(locationOf: _locationOf, reveal: _reveal);

  static String _locationOf(BuildContext context) =>
      GoRouterState.of(context).matchedLocation;

  static Future<void> _reveal(BuildContext context) async {
    final shell = StatefulNavigationShell.maybeOf(context);
    if (shell == null) return;
    final navigator = Navigator.of(context);
    final tab = shell.route.branches.indexWhere(
      (branch) => branch.navigatorKey.currentState == navigator,
    );
    if (tab < 0) return;
    shell.goBranch(tab);
    await WidgetsBinding.instance.endOfFrame;
  }

  /// For [GoRouter.onEnter]. A `go` replaces the target tab's stack, so a
  /// page there with unsaved changes asks first, and the navigation is made
  /// again once it agrees. Push, a tab switch (restore) and a refresh drop no
  /// page; pops never come here, so a page's own back prompt is the only one.
  OnEnterResult onEnter(
    BuildContext context,
    GoRouterState current,
    GoRouterState next,
    GoRouter router,
  ) {
    final state = router.routeInformationProvider.value.state;
    final page =
        state is RouteInformationState && state.type == NavigatingType.go
        ? droppedBy(next.uri.path)
        : null;
    if (page == null) return const Allow();
    // Asked once the block is committed. Not through `Block.then`: that
    // keeps the block in go_router's loop history, so a few refusals in a
    // row would end in its too-many-redirects error.
    unawaited(
      Future(() async {
        if (await page.confirmDiscard()) {
          router.go(next.uri.toString(), extra: next.extra);
        }
      }),
    );
    return const Block.stop();
  }
}
