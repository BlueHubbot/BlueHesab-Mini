// T-078: sample texts of table 10-3-a that are neither fixture data
// (§10-2, `FixtureTextFa`) nor page texts (table 10-1-a, `sg_text.dart`).
//
// SG-04: only this folder may hold Persian literals outside the copy catalog
// and `lib/fixtures/` (MC-17). Each value is the spec cell byte for byte;
// `test/style_guide/sg_samples_fa_test.dart` finds it in table 10-3-a.

/// Table 10-3-a `PageHeader`, worst case: the long title (shown at text
/// scale 2.0; one line with «…», PH-08, PH-09 c).
const String sgPageHeaderWorstTitle =
    'موجودی و تراکنش‌های حساب مشترک خانوادگی';
