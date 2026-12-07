// T-060: the composition root builds the Semantics label joins once from the
// generated catalog (ADVISOR_REPLY-014 Action 2; KN-06; table 9-4-c FMX-10,
// FMX-11; SE-21). Components receive the result as a prop.

import '../design/components/label_joins.dart';
import '../design/copy/copy_catalog.g.dart';

/// The Persian [LabelJoins] (KN-05: other languages add a sibling).
LabelJoins labelJoinsFa() =>
    const LabelJoins(list: CopyFa.fmx10, labelled: CopyFa.fmx11);
