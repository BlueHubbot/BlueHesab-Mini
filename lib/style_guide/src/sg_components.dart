// T-061: the Style Guide «کامپوننت‌ها» section (SG-05, SGX-09) with the
// table 10-3-a samples of the components built so far, in table 7-0 order:
// `CurrencyAmount` (7-4) and `SummaryCard` (7-5).
//
// Rules this file follows:
// - Real components and the real central formatter (`MoneyFormatter` with
//   `formatterWordsFa()`; CA-01, SC-08), never the page's temporary
//   `sgTomanNumber`. W-04 is shown in rial as table 10-2-t states it.
// - The section is wrapped in a `ThemeData` that carries only `AppColors` of
//   the selected theme, so the components read `context.colors` (TK-03).
//   The app's ThemeData file is ADR-UI-007's (not written); this is a local
//   carrier on a development page (SG-02).
// - Every sample has the key `sg.<Component>.<row>.<dataset>` (SG-06);
//   `worst` samples replace `normal` ones when SGX-06 is on (SG-03).
// - Spacing only from tokens (TK-13, MC-06); amounts only `BigInt` minor
//   units (MN-01).
// - T-065: W-03 (dollar) and the W-06 IN-7 cards use the multi-currency
//   formatter of T-064. The compact form stays IRR-only (T-064 non-goal), so
//   W-03 has no compact sample.
// - Group a) shows only the rows of each state table that exist: the ready
//   state (T-057…T-060). Loading, error, empty, the compact tooltip (CA-06,
//   7-16-6) and the focus ring (ESC-014 C) arrive with their packets.
// - T-078: `PageHeader` (7-15; table 10-3-a row `PageHeader`). Normal:
//   «امروز» (HMX-02) with «شنبه ۲ آبان» (`date-weekday` of the DS-01 day by
//   the central formatter) as the Compact bar, and the same subtitle as the
//   Expanded row (table 7-15-b rows «نوار با زیرعنوان» and «ردیف: فقط
//   زیرعنوان»). Worst: the long title at text scale 2.0 in the Compact
//   bar. Each sample sits in a `MediaQuery` of its DS-01 reference view
//   (no insets), because `PageHeader` takes its form from the window class
//   (PG-02). The inner page with back and three-dot menu and the two
//   actions of the worst row wait for `IconButton` (BU-08) and ADR-UI-005.
// - T-081: `AppButton` (7-2; table 10-3-a row `Button`, first in table 7-0)
//   and `EmptyState` (7-12; row `EmptyState`, between `SummaryCard` and
//   `PageHeader`). Button normal: «ثبت» `primary`, «تلاش دوباره»
//   `secondary` and «ثبت» disabled (the state rows v0 can draw: hover and
//   pressed are live on the page; focus, loading and `loadingLabel` wait
//   for ADR-UI-012 and BU-04). Button worst: «تأیید و ثبت» `primary` and
//   «پاک کردن فیلترها» `secondary` full width in 146 px at text scale 2.0
//   (the label wraps, CM-07). EmptyState: only `small` exists (T-080), so
//   normal = HMX-01 (message only) and HMX-04 (with «ساخت حساب»), worst =
//   HMX-01 at scale 2.0 in the DS-01 Compact card content width. The STX
//   rows are `regular`, `ErrorState` or `Skeleton` and wait for their
//   packets; `IconButton` «بستن» waits for BU-08 and ADR-UI-005.

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/app/label_joins_fa.dart';
import 'package:bluehesab_mini/core/format/date_formatter.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/components/currency_amount.dart';
import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/components/label_joins.dart';
import 'package:bluehesab_mini/design/components/page_header.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/fixtures/app_fixtures.dart';
import 'package:flutter/material.dart';

import 'sg_samples_fa.dart';
import 'sg_text.dart';

/// The CA-02 ladder steps, by name, used for the W-01…W-04 samples
/// (table 10-3-a: «در هر پله‌ی اندازه»).
const List<String> sgAmountSteps = <String>[
  'display',
  'heading',
  'title',
  'titleSm',
  'body',
  'bodySm',
];

/// The worst-case amounts of table 10-3-a `CurrencyAmount`, by row name.
///
/// W-03 (dollar) since T-065; its compact sample is left out because the
/// compact form is IRR-only (MN-04, T-064 non-goal; see [sgHasCompact]).
List<(String, FixtureAmount)> sgWorstAmounts() => <(String, FixtureAmount)>[
      ('w01', WorstSet.w01),
      ('w02', WorstSet.w02),
      ('w03', WorstSet.w03),
      ('w04', WorstSet.w04),
    ];

/// Whether the worst row [a] has a compact sample (IRR only for now).
bool sgHasCompact(FixtureAmount a) => a.currency == Currency.irr.code;

/// IN-7: at most three currencies are drawn in the W-06 cards of table
/// 10-3-a (hero + two unlabelled rows); the rest become fine print.
const int sgIn7MaxShown = 3;

/// Every SG-06 key of the components section for [worst] (tests use it).
List<String> sgComponentKeys({required bool worst}) {
  final String set = worst ? 'worst' : 'normal';
  if (!worst) {
    return <String>[
      'sg.AppButton.primary.$set',
      'sg.AppButton.secondary.$set',
      'sg.AppButton.disabled.$set',
      'sg.CurrencyAmount.display.$set',
      'sg.CurrencyAmount.body.$set',
      'sg.CurrencyAmount.zero.$set',
      'sg.SummaryCard.ready.$set',
      'sg.EmptyState.smallMessage.$set',
      'sg.EmptyState.smallAction.$set',
      'sg.PageHeader.barSubtitle.$set',
      'sg.PageHeader.rowSubtitle.$set',
    ];
  }
  return <String>[
    'sg.AppButton.confirmW146Scale2.$set',
    'sg.AppButton.clearFiltersW146Scale2.$set',
    for (final (String row, FixtureAmount a) in sgWorstAmounts()) ...<String>[
      for (final String step in sgAmountSteps)
        'sg.CurrencyAmount.$row.$step.$set',
      if (sgHasCompact(a)) 'sg.CurrencyAmount.$row.compact.$set',
    ],
    'sg.SummaryCard.w06Three.$set',
    'sg.SummaryCard.w06Five.$set',
    'sg.SummaryCard.w01Scale2.$set',
    'sg.EmptyState.smallScale2.$set',
    'sg.PageHeader.longTitleScale2.$set',
  ];
}

/// DS-01: the fixed day is a Saturday (`weekdayFromSaturday` 0, DT-03).
const int sgTodayWeekdayFromSaturday = 0;

/// The DS-01 day as the date layer would hand it to the formatter (the
/// fixture already carries its Jalali fields; no calendar arithmetic here).
CalendarDate sgToday() => CalendarDate(
      calendar: DisplayCalendar.jalali,
      year: FixtureEnvironment.today.jalaliYear,
      month: FixtureEnvironment.today.jalaliMonth,
      day: FixtureEnvironment.today.jalaliDay,
      weekdayFromSaturday: sgTodayWeekdayFromSaturday,
    );

/// The DS-01 reference view named [name] (compact, medium, expanded, large).
FixtureViewport sgViewport(String name) =>
    FixtureEnvironment.viewports.firstWhere((FixtureViewport v) => v.name == name);

/// The Style Guide components section.
class SgComponents extends StatelessWidget {
  /// [theme] is a token theme id; [latinDigits] is SGX-05; [worst] SGX-06.
  const SgComponents({
    super.key,
    required this.theme,
    required this.latinDigits,
    required this.worst,
    required this.layout,
  });

  final String theme;
  final bool latinDigits;
  final bool worst;
  final TokenLayout layout;

  MoneyFormatter _formatter(RialDisplayUnit unit) => MoneyFormatter(
        unit: unit,
        digits: latinDigits ? DigitSet.latin : DigitSet.persian,
        words: formatterWordsFa(),
      );

  static Money _money(FixtureAmount a) =>
      Money(a.minor, Currency.fromCode(a.currency)!);

  /// W-04 is the rial ceiling and is shown in rial (table 10-2-t); every
  /// other IRR sample uses the DS-01 unit, toman.
  MoneyVM _vm(String row, FixtureAmount a) =>
      _formatter(row == 'w04' ? RialDisplayUnit.rial : RialDisplayUnit.toman)(
          _money(a));

  @override
  Widget build(BuildContext context) {
    final TokenColors c = DesignTokens.colorsByTheme[theme]!;
    return Theme(
      data: ThemeData(extensions: <ThemeExtension<dynamic>>[AppColors(c)]),
      child: Builder(
        builder: (BuildContext context) => Column(
          key: const ValueKey<String>('sg.section.components'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(sgxComponents,
                key: const ValueKey<String>('sg.section.components.title'),
                style: context.text.titleSm.copyWith(color: c.textPrimary)),
            SizedBox(height: layout.cardGap),
            _subsection(context, c, 'AppButton', _appButton(context)),
            SizedBox(height: layout.cardGap),
            _subsection(context, c, 'CurrencyAmount', _currencyAmount(context)),
            SizedBox(height: layout.cardGap),
            _subsection(context, c, 'SummaryCard', _summaryCard(context)),
            SizedBox(height: layout.cardGap),
            _subsection(context, c, 'EmptyState', _emptyState(context)),
            SizedBox(height: layout.cardGap),
            _subsection(context, c, 'PageHeader', _pageHeader(context)),
          ],
        ),
      ),
    );
  }

  /// One subsection per component; its title is the class name in an LTR
  /// island (SG-04, SG-05, WR-09).
  Widget _subsection(
      BuildContext context, TokenColors c, String name, List<Widget> samples) {
    return DecoratedBox(
      key: ValueKey<String>('sg.component.$name'),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
      ),
      child: Padding(
        padding: EdgeInsets.all(layout.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(name,
                  style: context.text.titleSm.copyWith(color: c.textPrimary)),
            ),
            for (final Widget s in samples) ...<Widget>[
              const SizedBox(height: DesignTokens.space3),
              s,
            ],
          ],
        ),
      ),
    );
  }

  /// A sample with its SG-06 key; the key is also shown as a caption in an
  /// LTR island so the owner can name what he sees.
  /// Amounts keep their own width ([stretch] false); cards take the
  /// subsection's width.
  Widget _sample(BuildContext context, String key, Widget child,
      {bool stretch = false}) {
    final Widget keyed = KeyedSubtree(key: ValueKey<String>(key), child: child);
    final TokenColors c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(key,
              style: context.text.caption.copyWith(color: c.textSecondary)),
        ),
        const SizedBox(height: DesignTokens.space1),
        if (stretch)
          keyed
        else
          Align(alignment: AlignmentDirectional.centerStart, child: keyed),
      ],
    );
  }

  TextStyle _step(BuildContext context, String step) => switch (step) {
        'display' => context.text.display,
        'heading' => context.text.heading,
        'title' => context.text.title,
        'titleSm' => context.text.titleSm,
        'body' => context.text.body,
        _ => context.text.bodySm,
      };

  /// [child] at text scale 2.0 (table 10-3-a worst rows).
  Widget _scale2(BuildContext context, Widget child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler:
                const TextScaler.linear(sgTextScaleMax / sgTextScaleOne)),
        child: child,
      );

  // ---- AppButton (7-2; table 10-3-a row `Button`) -------------------------

  /// The Style Guide has no action to run; a tap does nothing (SG-02).
  static void _noop() {}

  List<Widget> _appButton(BuildContext context) {
    if (!worst) {
      return <Widget>[
        _sample(context, 'sg.AppButton.primary.normal',
            const AppButton(label: sgButtonSubmit, onPressed: _noop)),
        _sample(
            context,
            'sg.AppButton.secondary.normal',
            const AppButton(
                label: sgButtonRetry,
                onPressed: _noop,
                variant: AppButtonVariant.secondary)),
        // 7-2 state table, disabled: `onPressed` null (BU-06; no reason
        // line, which only `primary` `lg` may carry).
        _sample(context, 'sg.AppButton.disabled.normal',
            const AppButton(label: sgButtonSubmit, onPressed: null)),
      ];
    }
    Widget narrow(String label, AppButtonVariant variant) => _scale2(
          context,
          SizedBox(
            width: sgButtonWorstWidth,
            child: AppButton(
                label: label, onPressed: _noop, variant: variant, expand: true),
          ),
        );
    return <Widget>[
      _sample(context, 'sg.AppButton.confirmW146Scale2.worst',
          narrow(sgButtonConfirmAndSubmit, AppButtonVariant.primary)),
      _sample(context, 'sg.AppButton.clearFiltersW146Scale2.worst',
          narrow(sgButtonClearFilters, AppButtonVariant.secondary)),
    ];
  }

  // ---- CurrencyAmount (7-4; table 10-3-a row 3) ---------------------------

  List<Widget> _currencyAmount(BuildContext context) {
    if (!worst) {
      final FixtureStatedTotals t = normalSet.statedTotals!;
      final FixtureAmount lunch = normalSet.transactions.first.amount;
      return <Widget>[
        _sample(
            context,
            'sg.CurrencyAmount.display.normal',
            CurrencyAmount(
                money: _vm('total', t.totalBalance),
                role: context.text.display)),
        _sample(
            context,
            'sg.CurrencyAmount.body.normal',
            CurrencyAmount(
                money: _vm('lunch', lunch), role: context.text.body)),
        _sample(
            context,
            'sg.CurrencyAmount.zero.normal',
            CurrencyAmount(
                money: _vm('zero', FixtureAmount.toman('0')),
                role: context.text.body)),
      ];
    }
    return <Widget>[
      for (final (String row, FixtureAmount a) in sgWorstAmounts()) ...<Widget>[
        for (final String step in sgAmountSteps)
          _sample(
              context,
              'sg.CurrencyAmount.$row.$step.worst',
              CurrencyAmount(money: _vm(row, a), role: _step(context, step))),
        // MN-04, CA-06: the compact number with the exact spoken text; the
        // tooltip with the exact number arrives with 7-16-6. IRR only.
        if (sgHasCompact(a))
          _sample(
              context,
              'sg.CurrencyAmount.$row.compact.worst',
              CurrencyAmount(
                  money: _formatter(row == 'w04'
                          ? RialDisplayUnit.rial
                          : RialDisplayUnit.toman)
                      .compact(_money(a))
                      .money,
                  role: context.text.body)),
      ],
    ];
  }

  // ---- SummaryCard (7-5; table 10-3-a row 4; HM-03, IN-7) -----------------

  List<Widget> _summaryCard(BuildContext context) {
    final LabelJoins joins = labelJoinsFa();
    final MoneyFormatter toman = _formatter(RialDisplayUnit.toman);
    MoneyVM format(BigInt minor) => toman(Money.rial(minor));

    if (!worst) {
      final FixtureStatedTotals t = normalSet.statedTotals!;
      return <Widget>[
        _sample(
          context,
          'sg.SummaryCard.ready.normal',
          SummaryCard.hero(
            joins: joins,
            placement: SummaryPlacement.homeBalance,
            label: CopyFa.hmx03Label,
            hero: HeroValue.money(minor: t.totalBalance.minor, format: format),
            rows: <SummaryRowVM>[
              SummaryRowVM.money(
                  label: CopyFa.hmx03MonthIncome,
                  money: toman(_money(t.monthIncome))),
              SummaryRowVM.money(
                  label: CopyFa.hmx03MonthExpense,
                  money: toman(_money(t.monthExpense))),
            ],
          ),
          stretch: true,
        ),
      ];
    }

    return <Widget>[
      _sample(context, 'sg.SummaryCard.w06Three.worst',
          _in7Card(WorstSet.w06ThreeCurrencies, joins, format),
          stretch: true),
      _sample(context, 'sg.SummaryCard.w06Five.worst',
          _in7Card(WorstSet.w06FiveCurrencies, joins, format),
          stretch: true),
      _sample(
        context,
        'sg.SummaryCard.w01Scale2.worst',
        MediaQuery(
          data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(sgTextScaleMax / sgTextScaleOne)),
          child: SummaryCard.hero(
            joins: joins,
            placement: SummaryPlacement.homeBalance,
            label: CopyFa.hmx03Label,
            hero: HeroValue.money(minor: WorstSet.w01.minor, format: format),
          ),
        ),
        stretch: true,
      ),
    ];
  }

  // ---- EmptyState (7-12; table 10-3-a row `EmptyState`; ST-05) -----------

  /// ST-05: `small` sits in a card whose padding the parent gives; the
  /// sample is as wide as the DS-01 Compact card content (view minus two
  /// page paddings and two card paddings, `space-4` each; SC-01).
  Widget _inCompactCard(Widget child) {
    final double width = sgViewport('compact').width.toDouble() -
        2 * DesignTokens.layoutCompact.pagePadding -
        2 * DesignTokens.space4;
    return SizedBox(width: width, child: child);
  }

  List<Widget> _emptyState(BuildContext context) {
    final EmptyState hmx01 = EmptyState(
        size: StateSize.small,
        vm: const StateVM.empty(title: CopyFa.hmx01Budget));
    if (!worst) {
      return <Widget>[
        _sample(context, 'sg.EmptyState.smallMessage.normal',
            _inCompactCard(hmx01)),
        _sample(
          context,
          'sg.EmptyState.smallAction.normal',
          _inCompactCard(EmptyState(
            size: StateSize.small,
            vm: const StateVM.empty(
              title: CopyFa.hmx04Empty,
              action: StateAction(
                  label: CopyFa.hmx04CreateAccount, onPressed: _noop),
            ),
          )),
        ),
      ];
    }
    return <Widget>[
      _sample(context, 'sg.EmptyState.smallScale2.worst',
          _scale2(context, _inCompactCard(hmx01))),
    ];
  }

  // ---- PageHeader (7-15; table 10-3-a row `PageHeader`; HM-01) -----------

  /// [child] laid out as in the DS-01 reference view [view]: its size, no
  /// insets (PH-09 b), and [textScale] when given. A Compact sample is at
  /// most the view's width wide.
  Widget _inView(BuildContext context, FixtureViewport view, Widget child,
      {TextScaler? textScale}) {
    final MediaQueryData mq = MediaQuery.of(context);
    final Widget sized = view.name == 'compact'
        ? Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: view.width.toDouble()),
              child: child,
            ),
          )
        : child;
    return MediaQuery(
      data: mq.copyWith(
        size: Size(view.width.toDouble(), view.height.toDouble()),
        padding: EdgeInsets.zero,
        viewPadding: EdgeInsets.zero,
        viewInsets: EdgeInsets.zero,
        textScaler: textScale ?? mq.textScaler,
      ),
      child: sized,
    );
  }

  List<Widget> _pageHeader(BuildContext context) {
    final FixtureViewport compact = sgViewport('compact');
    if (!worst) {
      final PageHeaderVM home = PageHeaderVM(
        title: CopyFa.hmx02Title,
        subtitle: formatDateWeekday(
          sgToday(),
          digits: latinDigits ? DigitSet.latin : DigitSet.persian,
          words: formatterWordsFa(),
        ),
      );
      return <Widget>[
        _sample(context, 'sg.PageHeader.barSubtitle.normal',
            _inView(context, compact, PageHeader(vm: home)),
            stretch: true),
        _sample(context, 'sg.PageHeader.rowSubtitle.normal',
            _inView(context, sgViewport('expanded'), PageHeader(vm: home)),
            stretch: true),
      ];
    }
    return <Widget>[
      _sample(
        context,
        'sg.PageHeader.longTitleScale2.worst',
        _inView(
          context,
          compact,
          const PageHeader(vm: PageHeaderVM(title: sgPageHeaderWorstTitle)),
          textScale:
              const TextScaler.linear(sgTextScaleMax / sgTextScaleOne),
        ),
        stretch: true,
      ),
    ];
  }

  /// HM-03 multi-currency card (IN-7, SC-05, HMX-03): label «موجودی کل به
  /// تفکیک ارز», hero = [amounts] first (IRR, toman), the next two as
  /// unlabelled rows, «+N ارز دیگر» for the rest. No income/expense rows and
  /// no sum across currencies (MN-06).
  Widget _in7Card(List<FixtureAmount> amounts, LabelJoins joins,
      MoneyVM Function(BigInt) heroFormat) {
    final MoneyFormatter f = _formatter(RialDisplayUnit.toman);
    final int more = amounts.length - sgIn7MaxShown;
    return SummaryCard.hero(
      joins: joins,
      placement: SummaryPlacement.homeBalance,
      label: CopyFa.hmx03LabelByCurrency,
      hero: HeroValue.money(minor: amounts.first.minor, format: heroFormat),
      rows: <SummaryRowVM>[
        for (final FixtureAmount a in amounts.skip(1).take(sgIn7MaxShown - 1))
          SummaryRowVM.money(money: f(_money(a))),
      ],
      finePrint: more > 0
          ? CopyFa.hmx03MoreCurrencies(
              n: localizeDigits('$more',
                  latinDigits ? DigitSet.latin : DigitSet.persian))
          : null,
    );
  }
}

/// Table 10-3-a row `Button`, worst case: the parent width of the two long
/// labels.
const double sgButtonWorstWidth = 146;

/// Text scale 2.0 of table 10-3-a, in the percent units of SG-03.
const int sgTextScaleMax = 200;

/// Text scale 1.0 in percent.
const int sgTextScaleOne = 100;
