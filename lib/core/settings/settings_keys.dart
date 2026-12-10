// T-067: the catalogue of typed settings (DATA_MODEL §6).
//
// Only keys whose values and default are stated by a source are here.
// Not yet: `ui.theme` (DATA_MODEL §6 vs ADR-UI-011, ESC-017), `ui.homeLayout`
// (HM-05), `nav.pins` (BN-02), `modules.enabled` (MODULE_CONTRACT),
// `app.timezone` (timezone layer), `app.schemaVersion` (migrations).

import '../format/date_formatter.dart';
import '../format/number_formatter.dart';
import '../money/money.dart';
import 'setting_key.dart';

/// Digit mode (NM-01): `auto` follows the language (Persian → Persian digits,
/// English → Latin digits); `persian` and `latin` force one set.
enum DigitMode { auto, persian, latin }

/// First day of the week (DATA_MODEL §6 `ui.weekStart`; DT-03: Saturday).
enum WeekStart { sat, sun, mon }

/// The typed settings of v0.1 (DATA_MODEL §6).
abstract final class SettingsKeys {
  /// `ui.digitMode` (NM-01). Default `auto`: interim, no source states one
  /// (ESC-017 question 2).
  static const EnumSettingKey<DigitMode> digitMode =
      EnumSettingKey<DigitMode>('ui.digitMode', DigitMode.auto, DigitMode.values);

  /// `ui.displayUnit` (MN-02): `rial` or `toman`, default toman.
  static const EnumSettingKey<RialDisplayUnit> displayUnit =
      EnumSettingKey<RialDisplayUnit>(
          'ui.displayUnit', RialDisplayUnit.toman, RialDisplayUnit.values);

  /// `ui.calendar` (DT-02): `jalali` (default in Persian) or `gregorian`.
  static const EnumSettingKey<DisplayCalendar> calendar =
      EnumSettingKey<DisplayCalendar>(
          'ui.calendar', DisplayCalendar.jalali, DisplayCalendar.values);

  /// `ui.weekStart` (DT-03): the week starts on Saturday.
  static const EnumSettingKey<WeekStart> weekStart =
      EnumSettingKey<WeekStart>('ui.weekStart', WeekStart.sat, WeekStart.values);

  /// `app.defaultCurrency` (DATA_MODEL §6, default IRR; DD-01 table).
  static const CurrencySettingKey defaultCurrency =
      CurrencySettingKey('app.defaultCurrency', Currency.irr);

  /// `app.firstRunDone`: false until the first-run flow finishes.
  static const BoolSettingKey firstRunDone =
      BoolSettingKey('app.firstRunDone', false);

  /// Every key above, for tests and for the backup `settings` array.
  static const List<SettingKey<Object>> all = <SettingKey<Object>>[
    digitMode,
    displayUnit,
    calendar,
    weekStart,
    defaultCurrency,
    firstRunDone,
  ];
}
