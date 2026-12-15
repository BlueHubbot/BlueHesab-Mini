// T-077: what the Home page receives (HM-01, HM-03; CM-01, CM-02).
//
// Every text and amount comes ready from the composition root or a use case:
// the title from the catalog (HMX-02), the date already formatted
// (`date-weekday`, DT-05), money only as `HeroValue`/`MoneyVM` built by the
// central formatter (CA-01, MN-01). The page has no domain logic.
//
// Not in this slice (T-077 non-goals): `DaySummaryVM` (HM-02, DM-01) and the
// module widgets (HM-04, HM-05) join `HomeVM` with their packets.

import 'package:bluehesab_mini/design/components/summary_card.dart';

/// The HM-03 balance card: the values of `SummaryCard.hero` with placement
/// `homeBalance`. Single currency: label HMX-03, hero = total, two labelled
/// rows (month income, month expense). Several currencies (IN-7): the
/// by-currency label, hero = first currency, unlabelled rows, fine print.
class BalanceCardVM {
  /// Creates the balance card values.
  const BalanceCardVM({
    required this.label,
    required this.hero,
    this.rows = const <SummaryRowVM>[],
    this.finePrint,
  });

  /// HMX-03 label.
  final String label;

  /// The main number (`display`, SC-03).
  final HeroValue hero;

  /// At most two rows (HI-03).
  final List<SummaryRowVM> rows;

  /// IN-7 «+N ارز دیگر», already formatted.
  final String? finePrint;
}

/// What the Home page shows (HM-01).
class HomeVM {
  /// Creates the Home values.
  const HomeVM({required this.title, this.dateText, this.balance});

  /// Page title (HMX-02).
  final String title;

  /// Today in `date-weekday` (HM-01); null until the calendar layer exists
  /// (ADR-UI-004).
  final String? dateText;

  /// The balance card (HM-03); null while there is no account data. The
  /// no-account `EmptyState` (HMX-04) arrives with its packet.
  final BalanceCardVM? balance;
}
