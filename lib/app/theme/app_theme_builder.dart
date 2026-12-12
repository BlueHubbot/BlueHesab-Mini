// T-013: paints the applied theme and keeps it current
// (ADR-UI-011 §1–§2; TK-03; RM-01).
//
// - Rebuilds with the `ThemeData` of the controller's applied theme.
// - Re-checks the schedule once a minute (the schedule is minute-grained,
//   `HH:mm`, DATA_MODEL §6) and when the app is resumed.
// - Exposes the controller to `ThemeSwitchHold`.
// RM-01: a theme change is a swap, never a blend (`AppColors.lerp`), so it
// carries no motion to reduce.

import 'dart:async';

import 'package:bluehesab_mini/app/theme/app_theme_controller.dart';
import 'package:bluehesab_mini/design/theme/app_theme_data.dart';
import 'package:flutter/material.dart';

/// How often the schedule is re-checked: its resolution (one minute).
const Duration themeScheduleCheckInterval = Duration(minutes: 1);

/// Builds the app with the applied theme, e.g.
/// `AppThemeBuilder(controller: c, builder: (_, t) => MaterialApp(theme: t,
/// navigatorObservers: [ThemeSwitchObserver(c)], …))`.
class AppThemeBuilder extends StatefulWidget {
  const AppThemeBuilder({
    super.key,
    required this.controller,
    required this.builder,
  });

  /// The engine; the caller owns and disposes it.
  final AppThemeController controller;

  /// Builds the app with the applied theme's data.
  final Widget Function(BuildContext context, ThemeData theme) builder;

  @override
  State<AppThemeBuilder> createState() => _AppThemeBuilderState();
}

class _AppThemeBuilderState extends State<AppThemeBuilder> {
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
        themeScheduleCheckInterval, (Timer _) => _refresh());
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  void _refresh() => unawaited(widget.controller.refresh());

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ThemeControllerScope(
        controller: widget.controller,
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (BuildContext context, Widget? _) => widget.builder(
            context,
            appThemeData(effectiveThemeColors(widget.controller.applied)),
          ),
        ),
      );
}

class _ThemeControllerScope extends InheritedWidget {
  const _ThemeControllerScope({required this.controller, required super.child});

  final AppThemeController controller;

  @override
  bool updateShouldNotify(_ThemeControllerScope oldWidget) =>
      controller != oldWidget.controller;
}

/// The engine above [context], or null outside an [AppThemeBuilder].
AppThemeController? maybeAppThemeControllerOf(BuildContext context) => context
    .getInheritedWidgetOfExactType<_ThemeControllerScope>()
    ?.controller;

/// Wrap a form in this: while it is in the tree, the theme does not change
/// (ADR-UI-011 §2). Sheets and dialogs need no wrapper
/// (`ThemeSwitchObserver`).
class ThemeSwitchHold extends StatefulWidget {
  const ThemeSwitchHold({super.key, required this.child});

  /// The form.
  final Widget child;

  @override
  State<ThemeSwitchHold> createState() => _ThemeSwitchHoldState();
}

class _ThemeSwitchHoldState extends State<ThemeSwitchHold> {
  ThemeHold? _hold;
  AppThemeController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppThemeController? c = maybeAppThemeControllerOf(context);
    if (!identical(c, _controller)) {
      _hold?.release();
      _controller = c;
      _hold = c?.hold();
    }
  }

  @override
  void dispose() {
    // The tree is locked while elements unmount, so a pending theme may not
    // rebuild the app now: release after this frame.
    final ThemeHold? hold = _hold;
    if (hold != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((Duration _) => hold.release());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
