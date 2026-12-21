// T-078, T-081: sample texts of table 10-3-a that are neither fixture data
// (§10-2, `FixtureTextFa`) nor page texts (table 10-1-a, `sg_text.dart`),
// nor already in the copy catalog.
//
// SG-04: only this folder may hold Persian literals outside the copy catalog
// and `lib/fixtures/` (MC-17). Each value is the spec cell byte for byte;
// `test/style_guide/sg_page_header_test.dart` and
// `test/style_guide/sg_button_empty_state_test.dart` find it in table
// 10-3-a.

/// Table 10-3-a `PageHeader`, worst case: the long title (shown at text
/// scale 2.0; one line with «…», PH-08, PH-09 c).
const String sgPageHeaderWorstTitle =
    'موجودی و تراکنش‌های حساب مشترک خانوادگی';

/// Table 10-3-a `Button`, normal: the `primary` sample.
const String sgButtonSubmit = 'ثبت';

/// Table 10-3-a `Button`, normal: the `secondary` sample (STX-04 label).
const String sgButtonRetry = 'تلاش دوباره';

/// Table 10-3-a `Button`, worst case: AIX-04 at width 146 and scale 2.0.
const String sgButtonConfirmAndSubmit = 'تأیید و ثبت';

/// Table 10-3-a `Button`, worst case: the STX-05 button at width 146 and
/// scale 2.0.
const String sgButtonClearFilters = 'پاک کردن فیلترها';
