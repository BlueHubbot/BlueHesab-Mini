// GENERATED FILE. Do not edit by hand: change design/copy/copy_fa.json
// and run `dart run tool/ui_check/ui_check.dart copy-gen` (T-050).
//
// Persian copy catalog v0 (section 9, tables 9-4; KN-01…KN-06).
// Every text equals a quoted text of its row in
// docs/design/ui-spec/09-tone-and-copy.md (TN-12).
// Destination titles (`nav.<id>.title`, `nav.<id>.short`) equal
// table 5-1 of docs/design/ui-spec/05-navigation-home-modules.md
// (KN-01, ND-03).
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

  /// FMX-01 · `fmx.01.farvardin`
  static const String fmx01Farvardin = 'فروردین';

  /// FMX-01 · `fmx.01.ordibehesht`
  static const String fmx01Ordibehesht = 'اردیبهشت';

  /// FMX-01 · `fmx.01.khordad`
  static const String fmx01Khordad = 'خرداد';

  /// FMX-01 · `fmx.01.tir`
  static const String fmx01Tir = 'تیر';

  /// FMX-01 · `fmx.01.mordad`
  static const String fmx01Mordad = 'مرداد';

  /// FMX-01 · `fmx.01.shahrivar`
  static const String fmx01Shahrivar = 'شهریور';

  /// FMX-01 · `fmx.01.mehr`
  static const String fmx01Mehr = 'مهر';

  /// FMX-01 · `fmx.01.aban`
  static const String fmx01Aban = 'آبان';

  /// FMX-01 · `fmx.01.azar`
  static const String fmx01Azar = 'آذر';

  /// FMX-01 · `fmx.01.dey`
  static const String fmx01Dey = 'دی';

  /// FMX-01 · `fmx.01.bahman`
  static const String fmx01Bahman = 'بهمن';

  /// FMX-01 · `fmx.01.esfand`
  static const String fmx01Esfand = 'اسفند';

  /// FMX-02 · `fmx.02.saturday`
  static const String fmx02Saturday = 'شنبه';

  /// FMX-02 · `fmx.02.sunday`
  static const String fmx02Sunday = 'یکشنبه';

  /// FMX-02 · `fmx.02.monday`
  static const String fmx02Monday = 'دوشنبه';

  /// FMX-02 · `fmx.02.tuesday`
  static const String fmx02Tuesday = 'سه‌شنبه';

  /// FMX-02 · `fmx.02.wednesday`
  static const String fmx02Wednesday = 'چهارشنبه';

  /// FMX-02 · `fmx.02.thursday`
  static const String fmx02Thursday = 'پنجشنبه';

  /// FMX-02 · `fmx.02.friday`
  static const String fmx02Friday = 'جمعه';

  /// FMX-03 · `fmx.03.january`
  static const String fmx03January = 'ژانویه';

  /// FMX-03 · `fmx.03.february`
  static const String fmx03February = 'فوریه';

  /// FMX-03 · `fmx.03.march`
  static const String fmx03March = 'مارس';

  /// FMX-03 · `fmx.03.april`
  static const String fmx03April = 'آوریل';

  /// FMX-03 · `fmx.03.may`
  static const String fmx03May = 'مه';

  /// FMX-03 · `fmx.03.june`
  static const String fmx03June = 'ژوئن';

  /// FMX-03 · `fmx.03.july`
  static const String fmx03July = 'ژوئیه';

  /// FMX-03 · `fmx.03.august`
  static const String fmx03August = 'اوت';

  /// FMX-03 · `fmx.03.september`
  static const String fmx03September = 'سپتامبر';

  /// FMX-03 · `fmx.03.october`
  static const String fmx03October = 'اکتبر';

  /// FMX-03 · `fmx.03.november`
  static const String fmx03November = 'نوامبر';

  /// FMX-03 · `fmx.03.december`
  static const String fmx03December = 'دسامبر';

  /// FMX-04 · `fmx.04.rial`
  static const String fmx04Rial = 'ریال';

  /// FMX-04 · `fmx.04.toman`
  static const String fmx04Toman = 'تومان';

  /// FMX-04 · `fmx.04.dollar`
  static const String fmx04Dollar = 'دلار';

  /// FMX-04 · `fmx.04.euro`
  static const String fmx04Euro = 'یورو';

  /// FMX-04 · `fmx.04.pound`
  static const String fmx04Pound = 'پوند';

  /// FMX-04 · `fmx.04.dirham`
  static const String fmx04Dirham = 'درهم';

  /// FMX-04 · `fmx.04.lira`
  static const String fmx04Lira = 'لیر';

  /// FMX-05 · `fmx.05.thousand`
  static const String fmx05Thousand = 'هزار';

  /// FMX-05 · `fmx.05.million`
  static const String fmx05Million = 'میلیون';

  /// FMX-05 · `fmx.05.billion`
  static const String fmx05Billion = 'میلیارد';

  /// FMX-06 · `fmx.06.today`
  static const String fmx06Today = 'امروز';

  /// FMX-06 · `fmx.06.yesterday`
  static const String fmx06Yesterday = 'دیروز';

  /// FMX-06 · `fmx.06.tomorrow`
  static const String fmx06Tomorrow = 'فردا';

  /// FMX-07 · `fmx.07`
  static String fmx07({required String date, required String time}) => '${date} ساعت ${time}';

  /// FMX-08 · `fmx.08`
  static String fmx08({required String amount}) => 'منفی ${amount}';

  /// FMX-09 · `fmx.09`
  static String fmx09({required String value, required String status}) => '${value}، ${status}';

  /// FMX-10 · `fmx.10`
  static String fmx10({required String previous, required String next}) => '${previous}؛ ${next}';

  /// FMX-11 · `fmx.11`
  static String fmx11({required String title, required String value}) => '${title}: ${value}';

  /// NVX-01 · `nvx.01`
  static const String nvx01 = 'بیشتر';

  /// NVX-02 · `nvx.02`
  static const String nvx02 = 'ناوبری اصلی';

  /// NVX-03 · `nvx.03`
  static String nvx03({required String n, required String m}) => '${n} از ${m}';

  /// 5-1 · `nav.home.title`
  static const String navHomeTitle = 'خانه';

  /// 5-1 · `nav.home.short`
  static const String navHomeShort = 'خانه';

  /// 5-1 · `nav.accounting.title`
  static const String navAccountingTitle = 'حسابداری';

  /// 5-1 · `nav.accounting.short`
  static const String navAccountingShort = 'حسابداری';

  /// 5-1 · `nav.budget.title`
  static const String navBudgetTitle = 'بودجه و اهداف مالی';

  /// 5-1 · `nav.budget.short`
  static const String navBudgetShort = 'بودجه';

  /// 5-1 · `nav.tasks.title`
  static const String navTasksTitle = 'کارها و تقویم';

  /// 5-1 · `nav.tasks.short`
  static const String navTasksShort = 'کارها';

  /// 5-1 · `nav.health.title`
  static const String navHealthTitle = 'عادت‌ها و سلامت';

  /// 5-1 · `nav.health.short`
  static const String navHealthShort = 'سلامت';

  /// 5-1 · `nav.car.title`
  static const String navCarTitle = 'خودرو';

  /// 5-1 · `nav.car.short`
  static const String navCarShort = 'خودرو';

  /// 5-1 · `nav.markets.title`
  static const String navMarketsTitle = 'دارایی‌ها و بازارها';

  /// 5-1 · `nav.markets.short`
  static const String navMarketsShort = 'بازارها';

  /// 5-1 · `nav.assistant.title`
  static const String navAssistantTitle = 'دستیار هوشمند';

  /// 5-1 · `nav.assistant.short`
  static const String navAssistantShort = 'دستیار';

  /// 5-1 · `nav.reports.title`
  static const String navReportsTitle = 'گزارش‌ها';

  /// 5-1 · `nav.reports.short`
  static const String navReportsShort = 'گزارش‌ها';

  /// 5-1 · `nav.settings.title`
  static const String navSettingsTitle = 'تنظیمات';

  /// 5-1 · `nav.settings.short`
  static const String navSettingsShort = 'تنظیمات';
}
