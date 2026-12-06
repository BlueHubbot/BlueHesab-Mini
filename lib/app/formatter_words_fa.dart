// T-056: the composition root builds the central formatters' words once from
// the generated catalog (ADVISOR_REPLY-012 refinement 1, Action 3; KN-06).
// `lib/core/` never imports `lib/design/`; this file is the one bridge.
// The list order is table 9-4-c (FMX-01…FMX-09), checked by
// `FormatterWords` and by test/app/formatter_words_fa_test.dart.

import '../core/format/formatter_words.dart';
import '../design/copy/copy_catalog.g.dart';

/// The Persian [FormatterWords] (KN-05: other languages add a sibling).
FormatterWords formatterWordsFa() => FormatterWords(
      jalaliMonths: const <String>[
        CopyFa.fmx01Farvardin,
        CopyFa.fmx01Ordibehesht,
        CopyFa.fmx01Khordad,
        CopyFa.fmx01Tir,
        CopyFa.fmx01Mordad,
        CopyFa.fmx01Shahrivar,
        CopyFa.fmx01Mehr,
        CopyFa.fmx01Aban,
        CopyFa.fmx01Azar,
        CopyFa.fmx01Dey,
        CopyFa.fmx01Bahman,
        CopyFa.fmx01Esfand,
      ],
      weekdaysFromSaturday: const <String>[
        CopyFa.fmx02Saturday,
        CopyFa.fmx02Sunday,
        CopyFa.fmx02Monday,
        CopyFa.fmx02Tuesday,
        CopyFa.fmx02Wednesday,
        CopyFa.fmx02Thursday,
        CopyFa.fmx02Friday,
      ],
      gregorianMonths: const <String>[
        CopyFa.fmx03January,
        CopyFa.fmx03February,
        CopyFa.fmx03March,
        CopyFa.fmx03April,
        CopyFa.fmx03May,
        CopyFa.fmx03June,
        CopyFa.fmx03July,
        CopyFa.fmx03August,
        CopyFa.fmx03September,
        CopyFa.fmx03October,
        CopyFa.fmx03November,
        CopyFa.fmx03December,
      ],
      rial: CopyFa.fmx04Rial,
      toman: CopyFa.fmx04Toman,
      dollar: CopyFa.fmx04Dollar,
      euro: CopyFa.fmx04Euro,
      pound: CopyFa.fmx04Pound,
      dirham: CopyFa.fmx04Dirham,
      lira: CopyFa.fmx04Lira,
      thousand: CopyFa.fmx05Thousand,
      million: CopyFa.fmx05Million,
      billion: CopyFa.fmx05Billion,
      today: CopyFa.fmx06Today,
      yesterday: CopyFa.fmx06Yesterday,
      tomorrow: CopyFa.fmx06Tomorrow,
      dateTime: CopyFa.fmx07,
      negativeSpoken: CopyFa.fmx08,
      statusSpoken: CopyFa.fmx09,
    );
