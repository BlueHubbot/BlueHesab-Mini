// T-013: sheets and dialogs hold the theme (ADR-UI-011 §2: never switch
// while a sheet is open).
//
// Every `PopupRoute` (modal bottom sheets, dialogs) holds the controller
// from its push until its exit animation has finished
// (`TransitionRoute.completed`), so a sheet never repaints in a new theme,
// not even while it slides away.

import 'dart:async';

import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:flutter/widgets.dart';

/// Add to the app's `navigatorObservers`.
final class ThemeSwitchObserver extends NavigatorObserver {
  ThemeSwitchObserver(this._controller);

  final AppThemeController _controller;

  void _holdFor(Route<dynamic>? route) {
    if (route is! PopupRoute<dynamic>) {
      return;
    }
    final ThemeHold hold = _controller.hold();
    unawaited(route.completed.then<void>(
      (Object? _) => hold.release(),
      onError: (Object _) => hold.release(),
    ));
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _holdFor(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _holdFor(newRoute);
}
