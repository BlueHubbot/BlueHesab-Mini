// T-057: CurrencyAmount, the only way to show money (7-4; CA-01…CA-05).
//
// It draws a ready `MoneyVM` (CA-01) and never formats, rounds or converts.
// Structure: a logical Row [number island, `space-1`, unit] (MN-03, RT-07);
// the number is a `BidiText` with `ltr` (table 7-16-7-b) in the parent's role
// with tabular figures (HI-07, NM-04); the unit is `caption` in
// `text-secondary` on the same baseline (CA-03, VI-17). Colours come only
// from `context.colors` (TK-03). `CurrencyAmount.compact` (CA-06) waits for
// the shared Tooltip (7-16-6).

import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/design/components/bidi_text.dart';
import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

/// The CA-02 fit of one amount: [step] is the index into the role ladder
/// (0 = the parent's role), [unitBelow] puts the unit on a second line at
/// `end`, [scroll] lets the number scroll horizontally (only after the last
/// step).
typedef AmountFit = ({int step, bool unitBelow, bool scroll});

/// The CA-02 ladder as a pure function of measured widths.
///
/// [numberWidths] holds the number's width in each ladder role, largest
/// first; [unitWidth] the unit's width; [gap] is `space-1`. First the unit
/// moves to a second line, then the role steps down until the number fits;
/// only when the last role does not fit either does the number scroll.
AmountFit resolveAmountFit({
  required List<double> numberWidths,
  required double unitWidth,
  required double gap,
  required double maxWidth,
}) {
  assert(numberWidths.isNotEmpty, 'CA-02: the ladder has at least one role');
  if (!maxWidth.isFinite ||
      numberWidths.first + gap + unitWidth <= maxWidth) {
    return (step: 0, unitBelow: false, scroll: false);
  }
  for (int i = 0; i < numberWidths.length; i++) {
    if (numberWidths[i] <= maxWidth) {
      return (step: i, unitBelow: true, scroll: false);
    }
  }
  return (step: numberWidths.length - 1, unitBelow: true, scroll: true);
}

/// An amount of money (7-4).
class CurrencyAmount extends StatelessWidget {
  /// [role] is the number's type role from HI-07, e.g.
  /// `context.text.display` for the Home balance (CA-03).
  const CurrencyAmount({super.key, required this.money, required this.role});

  final MoneyVM money;
  final TextStyle role;

  /// The CA-02 ladder below and including [role], each with tabular figures
  /// (NM-04).
  List<TextStyle> _ladder(BuildContext context) {
    final AppText tabular = context.text.tabular;
    final double size = role.fontSize ?? tabular.body.fontSize!;
    final TextStyle first = role.copyWith(fontFeatures: tabular.body.fontFeatures);
    return <TextStyle>[
      first,
      for (final TextStyle s in <TextStyle>[
        tabular.display,
        tabular.heading,
        tabular.title,
        tabular.titleSm,
        tabular.body,
        tabular.bodySm,
      ])
        if (s.fontSize! < size) s,
    ];
  }

  Color _toneColor(TokenColors c) => switch (money.tone) {
        AmountTone.neutral => c.textPrimary,
        AmountTone.positive => c.success,
        AmountTone.critical => c.danger,
      };

  static double _width(
      String text, TextStyle style, TextDirection dir, TextScaler scaler) {
    final TextPainter p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: dir,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final double w = p.width;
    p.dispose();
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final TokenColors colors = context.colors;
    final TextStyle base = DefaultTextStyle.of(context).style;
    final Color numberColor = _toneColor(colors);
    final List<TextStyle> ladder = <TextStyle>[
      for (final TextStyle s in _ladder(context))
        base.merge(s).copyWith(color: numberColor),
    ];
    final TextStyle unitStyle =
        base.merge(context.text.caption).copyWith(color: colors.textSecondary);
    final TextDirection dir = Directionality.of(context);
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final String island =
        BidiText.isolate(money.numberText, mode: BidiMode.ltr);

    return Semantics(
      container: true,
      label: money.spokenText,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final AmountFit fit = resolveAmountFit(
            numberWidths: <double>[
              for (final TextStyle s in ladder) _width(island, s, dir, scaler),
            ],
            unitWidth: _width(money.unitText, unitStyle, dir, scaler),
            gap: DesignTokens.space1,
            maxWidth: constraints.maxWidth,
          );
          Widget number = DefaultTextStyle(
            style: ladder[fit.step],
            softWrap: false,
            maxLines: 1,
            overflow: TextOverflow.visible,
            child: BidiText(money.numberText, mode: BidiMode.ltr),
          );
          if (fit.scroll) {
            number = SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: number,
            );
          }
          final Widget unit = Text(money.unitText, style: unitStyle);
          if (fit.unitBelow) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[number, unit],
            );
          }
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              number,
              const SizedBox(width: DesignTokens.space1),
              unit,
            ],
          );
        },
      ),
    );
  }
}
