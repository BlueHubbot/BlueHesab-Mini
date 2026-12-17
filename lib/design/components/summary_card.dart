// T-059: SummaryCard, ready state (7-5; SC-01…SC-07, SC-09, SC-10 items 1,
// 2, 3, 5, 6; HI-03, HI-04, HI-05, HI-07, HI-09; CM-01, CM-02, CM-12).
//
// The card has no domain logic and no free slot: label, value and sentences
// come ready from the parent (CM-01, CM-02). Money is drawn only by
// `CurrencyAmount` from a `MoneyVM` built by the central formatter (CA-01).
//
// Not in this slice (T-059 non-goals): the SC-08 count-up (MO-14), the
// loading/error/empty states (7-12), the hover/focus/pressed layers and focus
// ring (2-6, MO-01; ESC-014 item C), the direction icon of a tappable hero
// (2-7, ADR-UI-005) and goldens.
//
// T-060 (ESC-014 → ADVISOR_REPLY-014, SE-21): SC-09 joins the label parts
// with FMX-10 and a labelled row with FMX-11, both passed in as [LabelJoins]
// by the parent (KN-03, KN-06); SC-01 padding is `space-4` on all sides at
// every window class, never `card-padding` (decision A1). The focus layer and
// ring wait for the token ADR (decision C, D3).
//
// T-083: the 7-5 card states, `empty` only (HM-03, HMX-04; SC-02, ST-05).
// In a non-ready state the CM-12 frame stays and `EmptyState` small sits
// inside the `space-4` padding; the label and the number are not built
// (7-5 states table). D0 (T-083): the 7-5 sketch keeps `label` and `hero`
// required in every state, which Dart cannot make conditional, so the
// non-ready hero card has its own constructor [SummaryCard.heroState].
// `loading` (Skeleton, MO-12) and `error` (ErrorState, ADR-UI-005) assert
// until their components exist.

import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/design/components/bidi_text.dart';
import 'package:bluehesab_mini/design/components/currency_amount.dart';
import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/components/label_joins.dart';
import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Where a hero card sits; the hero number's role comes from here (SC-03).
enum SummaryPlacement { homeBalance, moduleHero }

/// The state of a card (7-5, CM-03).
enum CardState { ready, loading, error, empty }

/// The main number of a card (7-5).
sealed class HeroValue {
  const HeroValue();

  /// Money: the card never formats; [format] is the central formatter
  /// (CA-01, SC-08).
  const factory HeroValue.money({
    required BigInt minor,
    required MoneyVM Function(BigInt minor) format,
  }) = MoneyHero;

  /// A counter such as «۳ کار»; never counted up (MO-14).
  const factory HeroValue.count({
    required String numberText,
    required String unitText,
    required String spokenText,
  }) = CountHero;
}

/// [HeroValue.money].
final class MoneyHero extends HeroValue {
  const MoneyHero({required this.minor, required this.format});

  final BigInt minor;
  final MoneyVM Function(BigInt minor) format;
}

/// [HeroValue.count].
final class CountHero extends HeroValue {
  const CountHero({
    required this.numberText,
    required this.unitText,
    required this.spokenText,
  });

  final String numberText;
  final String unitText;
  final String spokenText;
}

/// A support row of a hero card (SC-04, SC-05).
class SummaryRowVM {
  /// A money row; [label] is null only in the multi-currency card (SC-05).
  const SummaryRowVM.money({this.label, required MoneyVM this.money})
      : valueText = null,
        spokenText = null;

  /// A text row.
  const SummaryRowVM.text({
    required String this.label,
    required String this.valueText,
    required String this.spokenText,
  }) : money = null;

  final String? label;
  final MoneyVM? money;
  final String? valueText;
  final String? spokenText;

  /// What the row says inside the card's label (SC-09).
  String get spoken => money?.semanticsLabel ?? spokenText!;
}

/// The progress bar of a number card (SC-06).
class SummaryProgress {
  const SummaryProgress({
    required this.fraction,
    required this.semanticLabel,
    this.statusText,
  });

  /// 0 to 1; above 1 only with [statusText] (SC-06).
  final double fraction;

  /// e.g. «۶۰٪ از بودجه مصرف شده».
  final String semanticLabel;

  /// e.g. «بیش از بودجه».
  final String? statusText;
}

/// SC-02 word count: words are separated by U+0020 or U+00A0; a ZWNJ does
/// not split a word.
int summaryWordCount(String title) =>
    title.trim().split(RegExp('[  ]+')).length;

/// SC-04: whether a labelled support row keeps label and value on one line.
/// The value never breaks (CA-02) and the label breaks only between words
/// (CM-07), so the row is inline while the label's longest word, `space-2`
/// and the value's natural width fit. Otherwise (large text scale, long
/// amount) the label gets its own line and the value follows at `end`
/// (T-061 interim, ESC-015). An unbounded width is always inline.
bool summaryRowInline({
  required double labelWordWidth,
  required double valueWidth,
  required double maxWidth,
}) =>
    !maxWidth.isFinite ||
    labelWordWidth + DesignTokens.space2 + valueWidth <= maxWidth;

/// SC-03: the hero number's role from the placement and the window width
/// (HI-07): `homeBalance` → `display`; `moduleHero` → `title` in Compact and
/// Medium, `heading` in Expanded and Large.
TokenTextRole summaryHeroRole(SummaryPlacement placement, double windowWidth) =>
    switch (placement) {
      SummaryPlacement.homeBalance => DesignTokens.textDisplay,
      SummaryPlacement.moduleHero =>
        windowWidth >= DesignTokens.layoutExpanded.minWidth
            ? DesignTokens.textHeading
            : DesignTokens.textTitle,
    };

/// SC-06: the fill width of the progress bar: [fraction] clamped to 0…1 of
/// [width], and at least `space-2` when the fraction is above 0.
double progressFillWidth(double fraction, double width) {
  if (!(fraction > 0) || width <= 0) {
    return 0;
  }
  final double fill = (fraction >= 1 ? 1.0 : fraction) * width;
  if (fill >= DesignTokens.space2) {
    return fill;
  }
  return DesignTokens.space2 <= width ? DesignTokens.space2 : width;
}

/// The one-number card (7-5).
class SummaryCard extends StatelessWidget {
  /// Level-1 hero card (SC-04, SC-05).
  SummaryCard.hero({
    super.key,
    required SummaryPlacement this.placement,
    required String this.label,
    required HeroValue this.hero,
    required this.joins,
    this.rows = const <SummaryRowVM>[],
    this.finePrint,
    this.onTap,
  })  : title = null,
        comparisonText = null,
        progress = null,
        state = CardState.ready,
        stateContent = null,
        assert(rows.length <= 2, 'HI-03: at most two rows'),
        assert(
          rows.every((SummaryRowVM r) => r.label == null) ||
              rows.every((SummaryRowVM r) => r.label != null),
          'SC-02: an unlabelled row only when every row is unlabelled',
        ),
        assert(
          finePrint == null || rows.every((SummaryRowVM r) => r.label == null),
          'SC-02: finePrint only with unlabelled rows',
        );

  /// Level-2 number card (SC-06).
  SummaryCard.number({
    super.key,
    required String this.title,
    required HeroValue value,
    required this.joins,
    this.comparisonText,
    this.progress,
    this.onTap,
  })  : placement = null,
        label = null,
        hero = value,
        rows = const <SummaryRowVM>[],
        finePrint = null,
        state = CardState.ready,
        stateContent = null,
        assert(summaryWordCount(title) <= 3, 'HI-04: at most three words'),
        assert(_progressOk(progress),
            'SC-02: fraction above 1 needs a statusText');

  /// Level-1 hero card in a non-ready state (7-5 states table): the frame
  /// with [stateContent] as `EmptyState` small; no label, number or rows
  /// are built and the card itself is not tappable (only the state's own
  /// button works).
  SummaryCard.heroState({
    super.key,
    required SummaryPlacement this.placement,
    required this.state,
    required StateVM this.stateContent,
  })  : label = null,
        title = null,
        hero = null,
        joins = null,
        rows = const <SummaryRowVM>[],
        finePrint = null,
        comparisonText = null,
        progress = null,
        onTap = null,
        assert(state != CardState.ready, 'heroState is for a non-ready card'),
        assert(state == CardState.empty,
            'T-083: only empty; loading and error wait for Skeleton/ErrorState'),
        assert(stateContent.retry == null,
            'SC-02: the empty state takes StateVM.empty');

  static bool _progressOk(SummaryProgress? p) {
    if (p == null || p.fraction <= 1) {
      return true;
    }
    final String? status = p.statusText;
    return status != null && status.isNotEmpty;
  }

  final SummaryPlacement? placement;
  final String? label;
  final String? title;
  final HeroValue? hero;
  final List<SummaryRowVM> rows;
  final String? finePrint;
  final String? comparisonText;
  final SummaryProgress? progress;

  /// SC-09 label joins (FMX-10, FMX-11) from the composition root (KN-06).
  final LabelJoins? joins;

  /// The card state (7-5); [CardState.ready] for the ready constructors.
  final CardState state;

  /// What a non-ready card shows (7-12); null when [state] is ready.
  final StateVM? stateContent;

  /// Non-null only when the card has a detail page (SC-07, HI-05).
  final VoidCallback? onTap;

  bool get _isHero => placement != null;

  MoneyVM? _money() => switch (hero!) {
        final MoneyHero h => h.format(h.minor),
        CountHero() => null,
      };

  String _heroSpoken(MoneyVM? money) => switch (hero!) {
        MoneyHero() => money!.semanticsLabel,
        CountHero(:final String spokenText) => spokenText,
      };

  /// SC-09: label or title; the main number's spoken value; each row (FMX-11
  /// when labelled); the comparison; the progress label and status; the fine
  /// print; folded left with FMX-10.
  String _semanticsLabel(MoneyVM? money) => joins!.join(<String>[
        (_isHero ? label : title)!,
        _heroSpoken(money),
        for (final SummaryRowVM r in rows)
          r.label == null
              ? r.spoken
              : joins!.labelled(title: r.label!, value: r.spoken),
        if (comparisonText != null) comparisonText!,
        if (progress != null) progress!.semanticLabel,
        if (progress?.statusText != null) progress!.statusText!,
        if (finePrint != null) finePrint!,
      ]);

  Widget _heroNumber(BuildContext context, MoneyVM? money, TextStyle role) {
    const Key key = ValueKey<String>('summary-hero-number');
    if (money != null) {
      return CurrencyAmount(key: key, money: money, role: role);
    }
    final CountHero count = hero as CountHero;
    final TokenColors colors = context.colors;
    return Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        DefaultTextStyle(
          style: role
              .copyWith(fontFeatures: context.text.tabular.body.fontFeatures)
              .copyWith(color: colors.textPrimary),
          softWrap: false,
          maxLines: 1,
          child: BidiText(count.numberText, mode: BidiMode.ltr),
        ),
        const SizedBox(width: DesignTokens.space1),
        Text(
          count.unitText,
          style: context.text.caption.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, SummaryRowVM r) {
    final TokenColors colors = context.colors;
    final Widget value = r.money != null
        ? CurrencyAmount(money: r.money!, role: context.text.bodySm)
        : Text(
            r.valueText!,
            style: context.text.bodySm.copyWith(color: colors.textPrimary),
            softWrap: false,
            maxLines: 1,
          );
    // SC-04: a support row is at least one body-sm line (24) high.
    final BoxConstraints minLine =
        BoxConstraints(minHeight: DesignTokens.textBodySm.line);
    if (r.label == null) {
      return ConstrainedBox(
        constraints: minLine,
        child: Align(alignment: AlignmentDirectional.centerStart, child: value),
      );
    }
    final Widget label = Text(
      r.label!,
      maxLines: 2,
      style: context.text.bodySm.copyWith(color: colors.textSecondary),
    );
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final bool inline = summaryRowInline(
          labelWordWidth: _longestWordWidth(context, r.label!),
          valueWidth: _valueWidth(context, r),
          maxWidth: box.maxWidth,
        );
        if (inline) {
          return ConstrainedBox(
            constraints: minLine,
            child: Row(
              children: <Widget>[
                Expanded(child: label),
                const SizedBox(width: DesignTokens.space2),
                value,
              ],
            ),
          );
        }
        // T-061 interim (ESC-015, AG-16): the value does not fit beside the
        // label's longest word, so the label takes its own line(s) and the
        // value follows at `end` with a bounded width, where CurrencyAmount
        // applies its CA-02 ladder (unit below, then a smaller role).
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            ConstrainedBox(
              constraints: minLine,
              child: Align(
                  alignment: AlignmentDirectional.centerStart, child: label),
            ),
            Align(alignment: AlignmentDirectional.centerEnd, child: value),
          ],
        );
      },
    );
  }

  /// Width of the longest word of [label] in `body-sm` (CM-07: a label
  /// breaks between words, never inside one).
  static double _longestWordWidth(BuildContext context, String label) {
    final TextStyle style =
        DefaultTextStyle.of(context).style.merge(context.text.bodySm);
    double widest = 0;
    for (final String w in label.trim().split(RegExp('[  ]+'))) {
      final double width = _textWidth(context, w, style);
      if (width > widest) {
        widest = width;
      }
    }
    return widest;
  }

  /// Natural one-line width of the row's value: for money the first CA-02
  /// step (number in tabular `body-sm`, `space-1`, unit in `caption`).
  static double _valueWidth(BuildContext context, SummaryRowVM r) {
    final TextStyle base = DefaultTextStyle.of(context).style;
    final MoneyVM? m = r.money;
    if (m == null) {
      return _textWidth(
          context, r.valueText!, base.merge(context.text.bodySm));
    }
    return _textWidth(
            context,
            BidiText.isolate(m.numberText, mode: BidiMode.ltr),
            base.merge(context.text.tabular.bodySm)) +
        DesignTokens.space1 +
        _textWidth(context, m.unitText, base.merge(context.text.caption));
  }

  static double _textWidth(
      BuildContext context, String text, TextStyle style) {
    final TextPainter p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final double w = p.width;
    p.dispose();
    return w;
  }

  List<Widget> _heroChildren(BuildContext context, MoneyVM? money) {
    final TokenColors colors = context.colors;
    final double windowWidth = MediaQuery.maybeSizeOf(context)?.width ?? 0;
    final TextStyle role = summaryHeroRole(placement!, windowWidth).style;
    return <Widget>[
      Text(label!, style: context.text.label.copyWith(color: colors.textSecondary)),
      const SizedBox(height: DesignTokens.space1),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: _heroNumber(context, money, role),
      ),
      if (rows.isNotEmpty) const SizedBox(height: DesignTokens.space2),
      for (final SummaryRowVM r in rows) _row(context, r),
      if (finePrint != null) ...<Widget>[
        const SizedBox(height: DesignTokens.space1),
        Text(
          finePrint!,
          style: context.text.caption.copyWith(color: colors.textSecondary),
        ),
      ],
    ];
  }

  List<Widget> _numberChildren(BuildContext context, MoneyVM? money) {
    final TokenColors colors = context.colors;
    final SummaryProgress? p = progress;
    return <Widget>[
      Text(
        title!,
        maxLines: 2,
        style: context.text.titleSm.copyWith(color: colors.textSecondary),
      ),
      const SizedBox(height: DesignTokens.space1),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: _heroNumber(context, money, context.text.titleSm),
      ),
      if (comparisonText != null) ...<Widget>[
        const SizedBox(height: DesignTokens.space1),
        Text(
          comparisonText!,
          style: context.text.bodySm.copyWith(color: colors.textSecondary),
        ),
      ],
      if (p != null) ...<Widget>[
        const SizedBox(height: DesignTokens.space2),
        SummaryProgressBar(fraction: p.fraction),
        if (p.statusText != null) ...<Widget>[
          const SizedBox(height: DesignTokens.space1),
          Text(
            p.statusText!,
            style: context.text.bodySm.copyWith(color: colors.danger),
          ),
        ],
      ],
    ];
  }

  /// CM-12: surface, 1px border, radius-lg, no shadow; `space-4` padding.
  static Widget _frame(TokenColors colors, Widget child) => DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DesignTokens.space4),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final TokenColors colors = context.colors;
    final StateVM? content = stateContent;
    if (state != CardState.ready && content != null) {
      // 7-5 states table, ST-05, ST-11: the EmptyState block keeps its own
      // semantics node (message) and its button's node; the frame adds none.
      return _frame(
        colors,
        EmptyState(vm: content, size: StateSize.small),
      );
    }
    final MoneyVM? money = _money();
    assert(
      placement != SummaryPlacement.homeBalance ||
          money == null ||
          money.tone == AmountTone.neutral,
      'SC-03, VI-20: the homeBalance number is always neutral',
    );
    final Widget frame = _frame(
      colors,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _isHero
            ? _heroChildren(context, money)
            : _numberChildren(context, money),
      ),
    );
    Widget card = Semantics(
      container: true,
      button: onTap != null,
      label: _semanticsLabel(money),
      excludeSemantics: true,
      child: frame,
    );
    final VoidCallback? tap = onTap;
    if (tap != null) {
      // SC-07: the whole card is the target; Enter and Space activate; no
      // ripple. A card without onTap takes no focus.
      card = FocusableActionDetector(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (ActivateIntent _) {
              tap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: card,
        ),
      );
    }
    return card;
  }
}

/// SC-06: an 8px (`space-2`) bar, `radius-full`, track `ring-track`, fill
/// `context.accent` (outside an AccentScope this is `primary`, 7-2); no
/// motion.
class SummaryProgressBar extends StatelessWidget {
  const SummaryProgressBar({super.key, required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    final TokenColors colors = context.colors;
    final BorderRadius radius = BorderRadius.circular(DesignTokens.radiusFull);
    return SizedBox(
      height: DesignTokens.space2,
      child: DecoratedBox(
        key: const ValueKey<String>('summary-progress-track'),
        decoration: BoxDecoration(color: colors.ringTrack, borderRadius: radius),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) => Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              key: const ValueKey<String>('summary-progress-fill'),
              width: progressFillWidth(fraction, constraints.maxWidth),
              height: DesignTokens.space2,
              child: DecoratedBox(
                decoration:
                    BoxDecoration(color: colors.primary, borderRadius: radius),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
