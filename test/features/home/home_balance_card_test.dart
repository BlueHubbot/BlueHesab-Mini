// T-089: the Home balance card from HomeBalance (HM-03, SC-05 / IN-7,
// SC-03, HI-03; MN-01, MN-06; HMX-03). Expected amounts come from the same
// central formatter, so the test checks the mapping, not the formatter.

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/core/balance/home_balance.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/money/money.dart';
import 'package:bluehesab_mini/design/components/summary_card.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/features/home/home_balance_card.dart';
import 'package:bluehesab_mini/features/home/home_vm.dart';
import 'package:flutter_test/flutter_test.dart';

final MoneyFormatter toman = MoneyFormatter(
    unit: RialDisplayUnit.toman,
    digits: DigitSet.persian,
    words: formatterWordsFa());

final MoneyFormatter latinRial = MoneyFormatter(
    unit: RialDisplayUnit.rial, digits: DigitSet.latin, words: formatterWordsFa());

Money irr(int rial) => Money.rial(BigInt.from(rial));
Money usd(int cents) => Money(BigInt.from(cents), Currency.usd);
Money eur(int cents) => Money(BigInt.from(cents), Currency.eur);
Money aed(int fils) => Money(BigInt.from(fils), Currency.aed);

/// The text the hero shows at rest (after the SC-08 count-up).
MoneyVM heroText(BalanceCardVM vm) {
  final MoneyHero h = vm.hero as MoneyHero;
  return h.format(h.minor);
}

void expectSameMoney(MoneyVM? a, MoneyVM b) {
  expect(a, isNotNull);
  expect(a!.numberText, b.numberText);
  expect(a.unitText, b.unitText);
  expect(a.spokenText, b.spokenText);
  expect(a.tone, AmountTone.neutral);
}

void main() {
  test('no active account ⇒ null (HMX-04 is chosen by the caller)', () {
    expect(balanceCardVM(const HomeBalance(), toman), isNull);
  });

  group('one currency (HM-03)', () {
    test('label HMX-03, hero = total, no rows, no fine print', () {
      final BalanceCardVM vm = balanceCardVM(
          HomeBalance(totals: <Money>[irr(1000000)]), toman)!;
      expect(vm.label, CopyFa.hmx03Label);
      expect((vm.hero as MoneyHero).minor, BigInt.from(1000000));
      expectSameMoney(heroText(vm), toman(irr(1000000)));
      expect(vm.rows, isEmpty);
      expect(vm.finePrint, isNull);
    });

    test('month figures present: still no rows until the calendar layer '
        '(T-089 D0, I-08)', () {
      final BalanceCardVM vm = balanceCardVM(
          HomeBalance(
              totals: <Money>[irr(1000000)],
              monthIncome: irr(500000),
              monthExpense: irr(250000)),
          toman)!;
      expect(vm.rows, isEmpty);
    });

    test('a negative total stays neutral (SC-03, VI-20)', () {
      final BalanceCardVM vm =
          balanceCardVM(HomeBalance(totals: <Money>[irr(-30000)]), toman)!;
      expectSameMoney(heroText(vm), toman(irr(-30000)));
    });

    test('the formatter decides unit and digits (MN-02, NM-01)', () {
      final BalanceCardVM vm = balanceCardVM(
          HomeBalance(totals: <Money>[irr(1250000)]), latinRial)!;
      expect(heroText(vm).numberText, '1,250,000');
    });

    test('a non-IRR single currency uses the plain HMX-03 label', () {
      final BalanceCardVM vm =
          balanceCardVM(HomeBalance(totals: <Money>[usd(1500)]), toman)!;
      expect(vm.label, CopyFa.hmx03Label);
      expectSameMoney(heroText(vm), toman(usd(1500)));
    });
  });

  group('several currencies (SC-05, IN-7, MN-06)', () {
    test('two: by-currency label, hero = first, one unlabelled row', () {
      final BalanceCardVM vm = balanceCardVM(
          HomeBalance(totals: <Money>[usd(1500), irr(500000)]), toman)!;
      expect(vm.label, CopyFa.hmx03LabelByCurrency);
      expectSameMoney(heroText(vm), toman(usd(1500)));
      expect(vm.rows, hasLength(1));
      expect(vm.rows.single.label, isNull);
      expectSameMoney(vm.rows.single.money, toman(irr(500000)));
      expect(vm.finePrint, isNull);
    });

    test('three: two unlabelled rows in order, no fine print', () {
      final BalanceCardVM vm = balanceCardVM(
          HomeBalance(totals: <Money>[irr(10), usd(20), eur(30)]), toman)!;
      expect(vm.rows, hasLength(2));
      expectSameMoney(vm.rows[0].money, toman(usd(20)));
      expectSameMoney(vm.rows[1].money, toman(eur(30)));
      expect(vm.rows.every((SummaryRowVM r) => r.label == null), isTrue);
      expect(vm.finePrint, isNull);
    });

    test('four: two rows and «+N» with N = 1 in the formatter digits', () {
      final BalanceCardVM vm = balanceCardVM(
          HomeBalance(
              totals: <Money>[irr(10), usd(20), eur(30), aed(40)]),
          toman)!;
      expect(vm.rows, hasLength(2));
      expect(vm.finePrint,
          CopyFa.hmx03MoreCurrencies(n: localizeDigits('1', DigitSet.persian)));
      final BalanceCardVM latin = balanceCardVM(
          HomeBalance(
              totals: <Money>[irr(10), usd(20), eur(30), aed(40)]),
          latinRial)!;
      expect(latin.finePrint, CopyFa.hmx03MoreCurrencies(n: '1'));
    });

    test('month figures are never shown with several currencies', () {
      final BalanceCardVM vm = balanceCardVM(
          HomeBalance(totals: <Money>[irr(10), usd(20)]), toman)!;
      expect(
          vm.rows.any((SummaryRowVM r) =>
              r.label == CopyFa.hmx03MonthIncome ||
              r.label == CopyFa.hmx03MonthExpense),
          isFalse);
    });
  });
}
