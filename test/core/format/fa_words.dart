// T-055: the injection path of ADVISOR_REPLY-012 Action 3, as the
// composition root will do it: one FormatterWords built from the generated
// catalog CopyFa (KN-06). Tests only; lib/core never imports lib/design.

import 'package:bluehesab_mini/core/format/formatter_words.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';

FormatterWords faWords() => FormatterWords(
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
    );
