# ADVISOR_REPLY-012 — where the central formatters' Persian words live (answer to ESC-012)
- Date: 2026-12-03 · By: Advisor · ESC location: `main` (`docs/ops/escalations/ESC-012.md`, T-052; not on an open PR branch) · Class: D2

## Decision
**A** — a new table 9-4 family `FMX` (no existing use of that ID in the spec) holds every formatter word; keys go in `design/copy/copy_fa.json` and are generated into `CopyFa` like every other row. Two refinements: (1) the formatter in `lib/core/format/` does not import `lib/design/copy/`; it receives a typed words object built once from `CopyFa` at the composition root (KN-06 still holds: the text comes from the generated accessor, and core keeps no dependency on the design layer); (2) the two sentence-like joins are whole-pattern rows with parameters, not loose words (KN-03). B stays rejected even as interim: AG-16 default (numbers only) is already safe.

## Why
- CM-10 and the section 9 header (`09-tone-and-copy.md:7`) make section 9 the only source of fixed app text; A keeps one source and one check (TN-12, `copy_stage`) and gives KN-05 languages a place. B adds a second home for Persian text that no catalog test sees.
- MC-14/MC-15 exempt the "formatter مرکزی" only for bidi marks and alignment, not for Persian text; widening MC-17 (B) is a larger contract change than adding rows.
- C pushes word lookup into every consumer and conflicts with KN-03 ("date parameter is a ready formatter string") and HM-01's single `date-weekday` subtitle.
- `copy_stage.dart` already supports a row with several «…» texts and semantic suffixes (KN-01), so word lists fit without tool changes beyond `meta.families`.

## Actions
1. **Product/Contracts (Agent 1 hat, KN-04)**: add table 9-4 family `FMX` in `docs/design/ui-spec/09-tone-and-copy.md` with suffixed rows: Jalali months (12) and weekdays from Saturday (7) and Gregorian months (12) exactly as the DT-05 table; unit labels of MN-03 (ریال، تومان، دلار، یورو، پوند، درهم، لیر); MN-04 compact words (هزار، میلیون، میلیارد); DT-05 relative words (امروز، دیروز، فردا; reuse is allowed as a separate key, the PKX-10/HMX-02 rows keep their IDs). Add a `docs/design/SPEC_ERRATA.md` row (SE-NN) citing ESC-012 / ADVISOR_REPLY-012.
2. Same owner: whole-pattern rows instead of joined fragments — `datetime` as «{تاریخ} ساعت {زمان}» and CA-05 negative `spokenText` as «منفی {مبلغ}»; add `{تاریخ}` ← `date` to the KN-02 list and to `paramNamesFa` in `tool/ui_check/src/copy_stage.dart`. Then add the keys to `design/copy/copy_fa.json` (`meta.families` += `fmx`) and regenerate `lib/design/copy/copy_catalog.g.dart`.
3. **Builder-Domain** (follow-on to T-052): a `FormatterWords` value type in `lib/core/format/` with no Persian literal; the formatter takes it as a parameter. Builder-UI builds it from `CopyFa` at app start. Keep MN-03: the unit label is still a separate widget in the `CurrencyAmount` `Row`, not part of the number string.
4. **Tester**: a test that binds the FMX rows to the DT-05 table and MN-03/MN-04 lists (same order, same strings) and runs the DT-05 format vectors (`date-weekday` = «شنبه ۲ آبان», `datetime` = «۲ آبان ۱۴۰۵ ساعت ۱۹:۲۵») through the injected words.

## Follow-ups
- Until Actions 1–3 merge, AG-16 default holds: T-052 ships numbers only, no Persian literal in `lib/core/`; the static Home page waits only for its date subtitle and unit label.
- ESC-012 gets "Status: CLOSED" with the merge PR and the SE number once Actions land.
- Do not use `intl` `fa` locale data as a source: it does not cover the Jalali calendar and its Gregorian forms may differ from DT-05; DT-05 stays the authority.

NEEDS_OWNER: no
