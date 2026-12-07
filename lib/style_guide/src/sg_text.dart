// Texts of the Style Guide page (T-010).
//
// SG-04: this page is a development page and only this folder may hold
// Persian literals outside the copy catalog (MC-17). Strings are exactly
// table 10-1-a (SGX-01…SGX-06, SGX-09), the theme names of ADR-UI-011 §1 and
// the toman unit of MN-03. Nothing else in Persian.

/// SGX-01: page title.
const String sgxTitle = 'راهنمای سبک';

/// SGX-03: direction switch (on = RTL).
const String sgxRtl = 'راست‌به‌چپ';

/// SGX-04: text scale select.
const String sgxTextScale = 'مقیاس متن';

/// SGX-05: Latin digits switch.
const String sgxLatinDigits = 'ارقام لاتین';

/// SGX-06: worst-case data switch.
const String sgxWorst = 'بدترین حالت';

/// SGX-09: section title «توکن‌ها» (the motion section arrives later).
const String sgxTokens = 'توکن‌ها';

/// SGX-09: section title «کامپوننت‌ها» (T-061).
const String sgxComponents = 'کامپوننت‌ها';

/// ADR-UI-011 §1: theme names, keyed by token theme id. The theme selector
/// replaces SGX-02 («تم تاریک») since tokens 2.0 have four themes (T-010
/// packet, update 2026-11-01).
const Map<String, String> sgThemeNames = <String, String>{
  'ivory': 'عاج',
  'plum': 'آلو',
  'clay': 'سفال',
  'glow': 'شب‌تاب',
};

/// MN-03: unit label of the display unit toman (MN-02, DS-01).
const String sgUnitToman = 'تومان';
