// T-055 test helper, since T-056 a delegate: the words are built at the
// composition root (lib/app/formatter_words_fa.dart, ADVISOR_REPLY-012
// Action 3), so tests and the app share one mapping.

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/core/format/formatter_words.dart';

FormatterWords faWords() => formatterWordsFa();
