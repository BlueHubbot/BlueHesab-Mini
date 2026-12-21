// T-089: the Home balance card from the domain's numbers (HM-03, SC-05 /
// IN-7, SC-03, HI-03; MN-01, MN-06; HMX-03).
//
// Pure mapping, no I/O: `GetHomeBalance` gives the totals, the central
// formatter gives every amount and digit, the catalog gives every text.
// - One currency: label HMX-03, hero = the total. The two month rows of
//   HM-03 need "this month" from the calendar layer (I-08; ADR-UI-004 is
//   still with the owner), so they are not built yet (T-089 D0).
// - Several currencies (SC-05): the by-currency label, hero = the first
//   currency, unlabelled rows for the second and third, «+N» fine print
//   beyond three; never month rows and never a cross-currency sum (MN-06).
// The hero of `homeBalance` is always neutral, even when negative (SC-03).

import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';

import 'home_vm.dart';

/// Currencies shown on the card: the hero and two rows (SC-05, HI-03).
const int balanceCardCurrencies = 3;

/// The ready balance card for [balance], or null when there is no active
/// account (the HMX-04 empty state is chosen by the caller).
BalanceCardVM? balanceCardVM(HomeBalance balance, MoneyFormatter format) {
  final List<Money> totals = balance.totals;
  if (totals.isEmpty) {
    return null;
  }
  final Money first = totals.first;
  final HeroValue hero = HeroValue.money(
    minor: first.minor,
    format: (BigInt minor) => format(Money(minor, first.currency)),
  );
  if (totals.length == 1) {
    return BalanceCardVM(label: CopyFa.hmx03Label, hero: hero);
  }
  final int more = totals.length - balanceCardCurrencies;
  return BalanceCardVM(
    label: CopyFa.hmx03LabelByCurrency,
    hero: hero,
    rows: <SummaryRowVM>[
      for (final Money m in totals.skip(1).take(balanceCardCurrencies - 1))
        SummaryRowVM.money(money: format(m)),
    ],
    finePrint: more > 0
        ? CopyFa.hmx03MoreCurrencies(
            n: localizeDigits(more.toString(), format.digits))
        : null,
  );
}
