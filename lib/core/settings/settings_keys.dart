// T-067: the catalogue of typed settings (DATA_MODEL §6). T-069: the three
// theme keys (DATA_MODEL §6 "Theme keys", ADR-UI-011, ADVISOR_REPLY-017).
//
// Only keys whose values and default are stated by a source are here.
// Not yet: `ui.homeLayout` (HM-05), `nav.pins` (BN-02), `app.timezone`
// (timezone layer), `app.schemaVersion` (migrations). `modules.enabled`
// lives with the registry, whose descriptors give its default
// (`core/modules/module_enablement.dart`, T-103).

import '../format/date_formatter.dart';
import '../format/number_formatter.dart';
import '../money/money.dart';
import 'setting_key.dart';
import 'theme_setting_types.dart';

/// Digit mode (NM-01): `auto` follows the language (Persian → Persian digits,
/// English → Latin digits); `persian` and `latin` force one set.
enum DigitMode { auto, persian, latin }

/// First day of the week (DATA_MODEL §6 `ui.weekStart`; DT-03: Saturday).
enum WeekStart { sat, sun, mon }

/// The typed settings of v0.1 (DATA_MODEL §6).
abstract final class SettingsKeys {
  /// `ui.digitMode` (NM-01). Default `auto` (DATA_MODEL §6;
  /// ADVISOR_REPLY-017 Q2).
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

  /// `ui.theme` (ADR-UI-011 §1–§3): default `ivory`. An old backup value
  /// `light|dark|system` is unknown and reads as `ivory` (DATA_MODEL §6).
  static const EnumSettingKey<ThemeChoice> theme =
      EnumSettingKey<ThemeChoice>('ui.theme', ThemeChoice.ivory, ThemeChoice.values);

  /// `ui.themeSchedule` (ADR-UI-011 §2): default 06:00 ivory, 11:00 clay,
  /// 17:00 plum, 21:00 glow; an invalid value reads as the default.
  static final ThemeScheduleSettingKey themeSchedule =
      ThemeScheduleSettingKey('ui.themeSchedule');

  /// `ui.customTheme` (ADR-UI-011 §3): the four picked colours, or none.
  static const CustomThemeSettingKey customTheme =
      CustomThemeSettingKey('ui.customTheme');

  /// Every key above, for tests and for the backup `settings` array.
  static final List<SettingKey<Object>> all = <SettingKey<Object>>[
    digitMode,
    displayUnit,
    calendar,
    weekStart,
    defaultCurrency,
    firstRunDone,
    theme,
    themeSchedule,
    customTheme,
  ];
}
