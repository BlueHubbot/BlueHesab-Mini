// T-089: the central money formatter bound to the stored display settings
// (MN-01, CA-01; MN-02 `ui.displayUnit`; NM-01 `ui.digitMode`).
//
// `auto` follows the language (NM-01). Persian is the app's only language
// today, so `auto` means Persian digits; a language setting later changes
// only [digitSetFor].

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/core/format/money_vm.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/core/settings/settings.dart';
import 'package:bluehesab_mini/core/settings/settings_keys.dart';

/// The digit set for [mode] in the app's language (NM-01).
DigitSet digitSetFor(DigitMode mode) => switch (mode) {
      DigitMode.auto => DigitSet.persian,
      DigitMode.persian => DigitSet.persian,
      DigitMode.latin => DigitSet.latin,
    };

/// Reads `ui.displayUnit` and `ui.digitMode` from [settings] and returns the
/// formatter every amount on screen goes through (MN-01).
Future<MoneyFormatter> appMoneyFormatter(Settings settings) async {
  final RialDisplayUnit unit = await settings.read(SettingsKeys.displayUnit);
  final DigitMode mode = await settings.read(SettingsKeys.digitMode);
  return MoneyFormatter(
    unit: unit,
    digits: digitSetFor(mode),
    words: formatterWordsFa(),
  );
}
