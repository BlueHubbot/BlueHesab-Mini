// GENERATED FILE. Do not edit by hand: change design/copy/copy_fa.json
// and run `dart run tool/ui_check/ui_check.dart copy-gen` (T-050).
//
// Persian copy catalog v0 (section 9, tables 9-4; KN-01…KN-06).
// Every text equals a quoted text of its row in
// docs/design/ui-spec/09-tone-and-copy.md (TN-12).
// Identifiers are the lowerCamelCase of the KN-01 key by `camel()`
// of tool/ui_check/src/generator.dart (KN-01 mapping:
// docs/design/SPEC_ERRATA.md SE-18).

/// Texts of the Persian catalog, one member per KN-01 key (CM-10).
abstract final class CopyFa {
  /// HMX-01 · `hmx.01.budget`
  static const String hmx01Budget = 'برای دیدن وضعیت امروز، یک بودجه اضافه کنید.';

  /// HMX-02 · `hmx.02.title`
  static const String hmx02Title = 'امروز';

  /// HMX-02 · `hmx.02.customize`
  static const String hmx02Customize = 'سفارشی‌سازی خانه';

  /// HMX-03 · `hmx.03.label`
  static const String hmx03Label = 'موجودی کل';

  /// HMX-03 · `hmx.03.labelByCurrency`
  static const String hmx03LabelByCurrency = 'موجودی کل به تفکیک ارز';

  /// HMX-03 · `hmx.03.monthIncome`
  static const String hmx03MonthIncome = 'درآمد این ماه';

  /// HMX-03 · `hmx.03.monthExpense`
  static const String hmx03MonthExpense = 'هزینه‌ی این ماه';

  /// HMX-03 · `hmx.03.moreCurrencies`
  static String hmx03MoreCurrencies({required String n}) => '+${n} ارز دیگر';

  /// HMX-04 · `hmx.04.empty`
  static const String hmx04Empty = 'برای دیدن موجودی، اولین حساب خود را بسازید.';

  /// HMX-04 · `hmx.04.createAccount`
  static const String hmx04CreateAccount = 'ساخت حساب';

  /// HMX-05 · `hmx.05`
  static String hmx05({required String time}) => 'آخرین قیمت: ${time}';

  /// HMX-06 · `hmx.06.upcomingTitle`
  static const String hmx06UpcomingTitle = 'رویدادهای نزدیک';

  /// HMX-06 · `hmx.06.monthSpendingTitle`
  static const String hmx06MonthSpendingTitle = 'هزینه‌ی این ماه';

  /// HMX-06 · `hmx.06.habitsTodayTitle`
  static const String hmx06HabitsTodayTitle = 'عادت‌های امروز';

  /// HMX-06 · `hmx.06.marketWatchTitle`
  static const String hmx06MarketWatchTitle = 'بازارها';

  /// HMX-06 · `hmx.06.carRemindersTitle`
  static const String hmx06CarRemindersTitle = 'یادآورهای خودرو';

  /// HMX-06 · `hmx.06.upcomingEmpty`
  static const String hmx06UpcomingEmpty = 'رویداد نزدیکی ندارید.';

  /// HMX-06 · `hmx.06.monthSpendingEmpty`
  static const String hmx06MonthSpendingEmpty = 'هنوز هزینه‌ای ثبت نکرده‌اید.';

  /// HMX-06 · `hmx.06.habitsTodayEmpty`
  static const String hmx06HabitsTodayEmpty = 'هنوز عادتی ندارید.';

  /// HMX-06 · `hmx.06.marketWatchEmpty`
  static const String hmx06MarketWatchEmpty = 'موردی را پیگیری نمی‌کنید.';

  /// HMX-06 · `hmx.06.carRemindersEmpty`
  static const String hmx06CarRemindersEmpty = 'یادآوری برای خودرو ندارید.';

  /// HMX-07 · `hmx.07`
  static const String hmx07 = 'یادآور فعالی ندارید.';

  /// HMX-08 · `hmx.08.less`
  static String hmx08Less({required String n, required String month}) => '${n}٪ کمتر از ${month}';

  /// HMX-08 · `hmx.08.more`
  static String hmx08More({required String n, required String month}) => '${n}٪ بیشتر از ${month}';
}
