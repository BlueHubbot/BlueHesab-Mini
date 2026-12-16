// T-079: AppButton v0, the label button of 7-2 (variant table, shared
// geometry, state table; BU-01, BU-02, BU-03, BU-05, BU-06, BU-09, BU-10;
// CM-02, CM-04, CM-07; MO-01).
//
// The five variants and three sizes are fixed: no page adds a variant
// (CM-02). The label comes from the copy catalog (CM-10), never from here.
//
// Not in this slice (T-079 non-goals): `leadingIcon` and the «همه» chevron
// (BU-07, ADR-UI-005), `AppIconButton` (BU-08), loading and `loadingLabel`
// (BU-04, MO-13), the focus ring (2px ring with 2px offset have no tokens:
// the ESC-014 C interim default, as in `SummaryCard`; Tab focus and
// Enter/Space activation still work), `AccentScope` (so the `primary` fill
// is `primary`, as 7-2 says for a button outside any AccentScope) and
// goldens.
//
// D0 (T-079):
// - CM-04: the visual shape keeps its BU-10 height; the layout box around it
//   is at least `touch-min` in both directions with the shape centred, so a
//   `sm` button is 36 high visually and 44 as touch area (BU-09 measures the
//   touch area with `tester.getSize`).
// - BU-03 / CM-07: the label is never cut; it wraps (two lines for a label
//   of at most three words) and the button grows.
// - The 7-2 disabled row gives one surface for every variant; it is applied
//   literally, so the transparent variants also get the 0.12 surface.
// - `tertiary` label: `primary-text`, the text form of `primary` (SE-13
//   interim rule: it replaces `primary` in VTG-02); the fill stays
//   `primary`.
// - BU-06: the reason line sits directly above the shape; 7-2 names no gap,
//   so none is added (AG-05: no invented number).

import 'dart:math' as math;

import 'package:bluehesab_mini/design/app_motion/app_motion.dart';
import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The variants of 7-2; the role of each is fixed (CM-02).
enum AppButtonVariant { primary, secondary, tertiary, destructive, destructiveQuiet }

/// The sizes of 7-2: md = `control-md` (default), lg = `control-lg`,
/// sm = `control-sm` (BU-02).
enum AppButtonSize { md, lg, sm }

/// The label button of 7-2.
class AppButton extends StatefulWidget {
  /// [label] comes from the copy catalog (CM-10); [onPressed] null means
  /// disabled. [disabledReason] only for `primary` `lg` (BU-06).
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.expand = false,
    this.disabledReason,
  }) : assert(disabledReason == null ||
            (variant == AppButtonVariant.primary && size == AppButtonSize.lg));

  /// The visible label (BU-03).
  final String label;

  /// Called once per tap, Enter or Space; null disables the button.
  final VoidCallback? onPressed;

  /// The role (7-2 variant table).
  final AppButtonVariant variant;

  /// The size (BU-02, BU-10).
  final AppButtonSize size;

  /// Full width (the sticky form button of PG-03).
  final bool expand;

  /// BU-06: why a `primary` `lg` button is disabled; shown only while
  /// [onPressed] is null.
  final String? disabledReason;

  /// The visual shape (surface, border, label).
  static const Key shapeKey = Key('AppButton.shape');

  /// The touch area (CM-04).
  static const Key targetKey = Key('AppButton.target');

  /// The BU-06 reason line.
  static const Key reasonKey = Key('AppButton.reason');

  /// BU-10: the minimum visual height of [size] for a label line of
  /// [labelLine] logical pixels (22 × text scale), rounded up to whole px.
  static double minVisualHeight(AppButtonSize size, double labelLine) {
    final double control = switch (size) {
      AppButtonSize.sm => DesignTokens.controlSm,
      AppButtonSize.md => DesignTokens.controlMd,
      AppButtonSize.lg => DesignTokens.controlLg,
    };
    return math.max(control, labelLine.ceilToDouble() + 2 * _paddingV(size));
  }

  /// BU-10: `22×s + 8` for sm, `22×s + 16` for md and lg.
  static double _paddingV(AppButtonSize size) => size == AppButtonSize.sm
      ? DesignTokens.space1
      : DesignTokens.space2;

  /// Shared geometry: `space-3` for sm, `space-4` for md and lg.
  static double _paddingH(AppButtonSize size) => size == AppButtonSize.sm
      ? DesignTokens.space3
      : DesignTokens.space4;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> with TickerProviderStateMixin {
  MotionHandle? _hover;
  MotionHandle? _pressed;

  bool get _enabled => widget.onPressed != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool reduced = context.motion.reduced;
    if (_hover == null) {
      // MO-01: hover and pressed change only the state colour, `micro`.
      _hover = MotionHandle(
          context: context,
          vsync: this,
          id: MotionId.mo01,
          phase: MotionPhase.run,
          reduced: reduced);
      _pressed = MotionHandle(
          context: context,
          vsync: this,
          id: MotionId.mo01,
          phase: MotionPhase.run,
          reduced: reduced);
    } else {
      _hover!.updateReduced(reduced);
      _pressed!.updateReduced(reduced);
    }
  }

  @override
  void didUpdateWidget(AppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) {
      // A disabled button shows no hover or pressed state (7-2).
      _hover!.reverse();
      _pressed!.reverse();
    }
  }

  @override
  void dispose() {
    _hover?.dispose();
    _pressed?.dispose();
    super.dispose();
  }

  void _setHover(bool on) {
    if (!_enabled) return;
    on ? _hover!.forward() : _hover!.reverse();
  }

  void _setPressed(bool on) {
    if (!_enabled) return;
    on ? _pressed!.forward() : _pressed!.reverse();
  }

  void _activate() {
    final VoidCallback? cb = widget.onPressed;
    if (cb != null) cb();
  }

  @override
  Widget build(BuildContext context) {
    final TokenColors colors = context.colors;
    final TextStyle labelStyle = context.text.label;
    final double labelLine =
        MediaQuery.textScalerOf(context).scale(DesignTokens.textLabel.line);
    final AppButtonSize size = widget.size;

    final Widget shape = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _hover!.animation,
        _pressed!.animation,
      ]),
      builder: (BuildContext context, Widget? _) {
        final _Paint p = _paint(
          colors,
          widget.variant,
          enabled: _enabled,
          hover: _hover!.animation.value,
          pressed: _pressed!.animation.value,
        );
        return ConstrainedBox(
          key: AppButton.shapeKey,
          constraints: BoxConstraints(
            minHeight: AppButton.minVisualHeight(size, labelLine),
            minWidth: DesignTokens.touchMin,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.surface,
              border: p.border == null ? null : Border.all(color: p.border!),
              borderRadius: BorderRadius.circular(DesignTokens.radiusMd),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: AppButton._paddingH(size),
                vertical: AppButton._paddingV(size),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: labelStyle.copyWith(color: p.content),
                ),
              ),
            ),
          ),
        );
      },
    );

    // CM-04: the touch area is at least touch-min both ways; the shape keeps
    // its own height and sits in the middle.
    Widget target = ConstrainedBox(
      key: AppButton.targetKey,
      constraints: const BoxConstraints(
        minHeight: DesignTokens.touchMin,
        minWidth: DesignTokens.touchMin,
      ),
      child: widget.expand
          ? Center(heightFactor: 1, child: SizedBox(width: double.infinity, child: shape))
          : Center(widthFactor: 1, heightFactor: 1, child: shape),
    );

    // 7-2: hover is for the mouse only; a MouseRegion gets no enter/exit
    // from touch.
    target = MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => _setHover(true),
      onExit: (_) => _setHover(false),
      child: target,
    );

    target = FocusableActionDetector(
      enabled: _enabled,
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (ActivateIntent _) {
            _activate();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => _setPressed(true) : null,
        onTapUp: _enabled ? (_) => _setPressed(false) : null,
        onTapCancel: _enabled ? () => _setPressed(false) : null,
        onTap: _enabled ? _activate : null,
        child: target,
      ),
    );

    final String? reason = _enabled ? null : widget.disabledReason;
    target = Semantics(
      container: true,
      button: true,
      enabled: _enabled,
      label: widget.label,
      hint: reason,
      onTap: _enabled ? _activate : null,
      excludeSemantics: true,
      child: target,
    );

    if (reason == null) return target;
    // BU-06: one caption line in text-secondary above the button; not an
    // error, never `danger`.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: widget.expand
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.center,
      children: <Widget>[
        ExcludeSemantics(
          child: Text(
            reason,
            key: AppButton.reasonKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.text.caption.copyWith(color: colors.textSecondary),
          ),
        ),
        target,
      ],
    );
  }
}

/// The colours of one frame.
final class _Paint {
  const _Paint({this.surface, this.border, required this.content});

  final Color? surface;
  final Color? border;
  final Color content;
}

/// 7-2 variant and state tables. [hover] and [pressed] run 0…1 (MO-01).
_Paint _paint(
  TokenColors c,
  AppButtonVariant v, {
  required bool enabled,
  required double hover,
  required double pressed,
}) {
  if (!enabled) {
    final Color content =
        c.textPrimary.withValues(alpha: DesignTokens.stateDisabledContent);
    final bool bordered = v == AppButtonVariant.secondary ||
        v == AppButtonVariant.destructiveQuiet;
    return _Paint(
      surface:
          c.textPrimary.withValues(alpha: DesignTokens.stateDisabledSurface),
      border: bordered ? content : null,
      content: content,
    );
  }
  switch (v) {
    case AppButtonVariant.primary:
      return _Paint(
        surface: _fill(c.primary, c.primaryHover, c.primaryPressed,
            hover: hover, pressed: pressed),
        content: c.onFill,
      );
    case AppButtonVariant.destructive:
      return _Paint(
        surface: _fill(c.danger, c.dangerHover, c.dangerPressed,
            hover: hover, pressed: pressed),
        content: c.onFill,
      );
    case AppButtonVariant.secondary:
      return _Paint(
        surface: _layer(c, c.surface, hover: hover, pressed: pressed),
        border: c.borderStrong,
        content: c.textPrimary,
      );
    case AppButtonVariant.tertiary:
      return _Paint(
        surface: _layer(c, null, hover: hover, pressed: pressed),
        // 7-2 says `context.accent`; outside AccentScope that is `primary`,
        // and as text SE-13 replaces `primary` with `primary-text` (VTG-02).
        content: c.primaryText,
      );
    case AppButtonVariant.destructiveQuiet:
      return _Paint(
        surface: _layer(c, null, hover: hover, pressed: pressed),
        border: c.danger,
        content: c.danger,
      );
  }
}

/// `primary` and `destructive`: the `*-hover` and `*-pressed` tokens.
Color _fill(Color base, Color hoverC, Color pressedC,
    {required double hover, required double pressed}) {
  final Color h = Color.lerp(base, hoverC, hover)!;
  return Color.lerp(h, pressedC, pressed)!;
}

/// The other variants: a `text-primary` layer, 0.08 on hover and 0.12 when
/// pressed, over [base] (null = transparent). Null when no layer shows.
Color? _layer(TokenColors c, Color? base,
    {required double hover, required double pressed}) {
  final double h = DesignTokens.stateHoverLayer * hover;
  final double a = h + (DesignTokens.statePressedLayer - h) * pressed;
  if (a == 0) return base;
  final Color layer = c.textPrimary.withValues(alpha: a);
  return base == null ? layer : Color.alphaBlend(layer, base);
}
