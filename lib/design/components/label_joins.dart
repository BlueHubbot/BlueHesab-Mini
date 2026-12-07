// T-060: the two whole-pattern joins of a compound Semantics label (SC-09;
// table 9-4-c FMX-10, FMX-11; ADVISOR_REPLY-014 Decision B1; SE-21).
//
// Base components never read the catalog (KN-06) and never join texts with a
// literal separator (KN-03): the composition root builds one [LabelJoins]
// from the generated catalog (`labelJoinsFa()` in lib/app/) and the parent
// passes it as a prop.

/// FMX-10 «{قبلی}؛ {بعدی}».
typedef ListJoinPattern = String Function({
  required String previous,
  required String next,
});

/// FMX-11 «{عنوان}: {مقدار}».
typedef LabelledValuePattern = String Function({
  required String title,
  required String value,
});

/// The joins of one language (KN-05: other languages build a sibling).
class LabelJoins {
  const LabelJoins({required this.list, required this.labelled});

  /// FMX-10: joins the label built so far with the next part.
  final ListJoinPattern list;

  /// FMX-11: a part with its own label.
  final LabelledValuePattern labelled;

  /// Folds [parts] left with [list], in order (SC-09). One part is returned
  /// as is; no part gives an empty label.
  String join(List<String> parts) {
    if (parts.isEmpty) {
      return '';
    }
    String out = parts.first;
    for (int i = 1; i < parts.length; i++) {
      out = list(previous: out, next: parts[i]);
    }
    return out;
  }
}
