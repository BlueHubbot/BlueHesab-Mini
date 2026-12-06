// T-056: the view model of an amount (7-4 `MoneyVM`, CA-01) and the money
// formatter bound to the user's display settings.
//
// `MoneyVM` is the only input of `CurrencyAmount` (CA-01). It is built here,
// by the central formatter layer, never by a widget: number text (NM-01…
// NM-03, MN-02), unit label as a separate text (MN-03), spoken text for
// Semantics (CA-05), tone and status (CA-04, VI-20). Plain Dart: no Flutter
// import, no Persian literal (words come from [FormatterWords], MC-17), and
// integer arithmetic only (MN-01).
import '../money/money.dart';
import 'amount_words.dart';
import 'formatter_words.dart';
import 'number_formatter.dart';

/// Colour intent of an amount (VI-20): neutral by default, `positive` only
/// for a positive change, `critical` only with a status text.
enum AmountTone { neutral, positive, critical }

/// What `CurrencyAmount` draws (7-4). The number and the unit are two texts;
/// the widget lays them out as «number island, `space-1`, unit» (MN-03).
final class MoneyVM {
  /// Use [MoneyFormatter] to build one; [statusText] and [semanticsLabel]
  /// are required when [tone] is [AmountTone.critical] (CA-04, CA-05);
  /// otherwise [semanticsLabel] defaults to [spokenText].
  MoneyVM({
    required this.numberText,
    required this.unitText,
    required this.spokenText,
    this.tone = AmountTone.neutral,
    this.statusText,
    String? semanticsLabel,
  })  : assert(
          tone != AmountTone.critical ||
              (statusText != null && statusText.isNotEmpty),
          'CA-04: a critical amount needs a statusText',
        ),
        assert(
          tone != AmountTone.critical || semanticsLabel != null,
          'CA-05: a critical amount needs its FMX-09 semanticsLabel',
        ),
        semanticsLabel = semanticsLabel ?? spokenText;

  /// Sign (U+200E then U+2212 or «+»), digits and separators (CA-01).
  final String numberText;

  /// The MN-03 unit label, drawn as its own text next to the number.
  final String unitText;

  /// The Semantics label (CA-05), e.g. «منفی ۱۲۵٬۰۰۰ تومان».
  final String spokenText;

  /// VI-20 / CA-04.
  final AmountTone tone;

  /// Required when [tone] is [AmountTone.critical] (CA-04); drawn by
  /// `CurrencyAmount` after the unit (CA-02, ADVISOR_REPLY-013).
  final String? statusText;

  /// The whole Semantics label (CA-05): [spokenText], or for a critical
  /// amount the FMX-09 pattern filled with [spokenText] and [statusText]
  /// («{spokenText}، {statusText}», KN-03).
  final String semanticsLabel;
}

/// The compact form of an amount (MN-04, CA-06): [money] carries the compact
/// number text with the exact [MoneyVM.spokenText] (Semantics reads the exact
/// value), and [exactText] is the exact number text for the tooltip; the
/// unit stays the separate [MoneyVM.unitText].
final class CompactMoneyVM {
  CompactMoneyVM({required this.money, required this.exactText});

  final MoneyVM money;
  final String exactText;
}

/// The central money formatter bound once to the display settings: the IRR
/// display unit (MN-02), the digit set (NM-01) and the words (FMX).
///
/// Component signatures such as `MoneyVM Function(BigInt minor)` (7-5,
/// 7-16-9) are closures over [call] or [compact].
final class MoneyFormatter {
  const MoneyFormatter({
    required this.unit,
    required this.digits,
    required this.words,
  });

  final RialDisplayUnit unit;
  final DigitSet digits;
  final FormatterWords words;

  /// The exact form of [money] (CA-01, CA-04, CA-05).
  ///
  /// [AmountTone.positive] adds U+200E «+» (NM-02) and needs an amount above
  /// zero (VI-20: a positive change); [AmountTone.critical] needs
  /// [statusText] (CA-04) and gets the FMX-09 [MoneyVM.semanticsLabel]
  /// (CA-05).
  MoneyVM call(
    Money money, {
    AmountTone tone = AmountTone.neutral,
    String? statusText,
  }) {
    _checkTone(money, tone, statusText);
    final String number = formatAmountNumber(money, unit: unit, digits: digits);
    final String spoken =
        formatSpokenAmount(money, unit: unit, digits: digits, words: words);
    return MoneyVM(
      numberText: tone == AmountTone.positive ? '${_plusSign()}$number' : number,
      unitText: unitLabel(money.currency, unit: unit, words: words),
      spokenText: spoken,
      tone: tone,
      statusText: statusText,
      semanticsLabel: tone == AmountTone.critical
          ? words.statusSpoken(value: spoken, status: statusText!)
          : spoken,
    );
  }

  /// The compact form of [money] (MN-04, CA-06): neutral tone only, as the
  /// places that allow it (chart axis, ring legend) are neutral.
  CompactMoneyVM compact(Money money) {
    final MoneyVM exact = call(money);
    return CompactMoneyVM(
      money: MoneyVM(
        numberText: formatCompactNumber(money,
            unit: unit, digits: digits, words: words),
        unitText: exact.unitText,
        spokenText: exact.spokenText,
      ),
      exactText: exact.numberText,
    );
  }

  static void _checkTone(Money money, AmountTone tone, String? statusText) {
    if (tone == AmountTone.positive && money.minor.sign <= 0) {
      throw ArgumentError.value(money.minor, 'money',
          'AmountTone.positive needs an amount above zero (VI-20, CA-04)');
    }
    if (tone == AmountTone.critical &&
        (statusText == null || statusText.isEmpty)) {
      throw ArgumentError.value(statusText, 'statusText',
          'AmountTone.critical needs a status text (CA-04)');
    }
  }
}

/// Left-to-right mark (U+200E) put before the plus sign (NM-02).
const int _lrm = 0x200E;

/// Plus sign «+» (U+002B), for both digit sets (NM-02).
const int _plus = 0x002B;

/// U+200E then «+» (NM-02, both digit sets).
String _plusSign() => String.fromCharCodes(const <int>[_lrm, _plus]);
