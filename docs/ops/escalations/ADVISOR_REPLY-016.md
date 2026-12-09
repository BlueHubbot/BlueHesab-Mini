# ADVISOR_REPLY-016 — Trailing zeros in two-decimal currencies

- Re: ESC-016 (on `main`; the same file is also on the head branch of open PR #93 `agent/ui-T-065-sg-multicurrency`, unchanged) · Date: 2026-12-09 · By: Advisor · Class: D2

## Decision
**A** — an exact non-IRR amount always shows exactly `minor_digits` fraction digits (USD `12.50` → «۱۲٫۵۰ دلار», `12.00` → «۱۲٫۰۰ دلار»). Keep the T-064 default as the rule.

## Why
1. W-03 (`10-style-guide-and-fixtures.md`) names the case «دلار با دو اعشار», and W-06 and TQ-13 («۱۶ رقم صحیح و دو اعشار») treat two fraction digits as the dollar format; A states that, no new behaviour.
2. MN-02 and MN-05 drop trailing zeros only for a *display unit* (toman = IRR ÷ 10) and for percent; neither is a currency's minor unit (DD-01), so they do not carry over.
3. A never hides a cent and keeps amounts aligned on «٫» in NumericCell columns; B/C make widths in a list vary.
4. The width cost of «٫۰۰» is already covered: AM-02 steps on character count, and W-03 (24 chars) is the widest fixture.
5. Display-format only: the stored `BigInt` value never changes, so this is not "behavior touching real money" (D3).

## Actions
- Product/Contracts hat (Agent 1, AG-12/AG-16 «پذیرفته»): add one sentence to MN-03 (`03-typography-rtl.md` §3-4): an exact amount in a currency with `minor_digits` > 0 always shows that many fraction digits, zeros kept; MN-02 (toman) and MN-05 (percent) are the only places a trailing zero is dropped.
- Same hat: add two byte-exact vector rows to §3-7: `USD 1250` → «۱۲٫۵۰ دلار» and `USD 1200` → «۱۲٫۰۰ دلار» (Persian digits, U+066B).
- Builder-Domain: no code change; in `test/core/format/number_formatter_test.dart` re-point the ESC-016 test names to MN-03 / §3-7 once the rows land, and add the two vectors verbatim.
- Lead: set ESC-016 to `Status: CLOSED` (pointing to this reply) in the PR that edits MN-03.

## Follow-ups
- AM-01 / TQ-13: while the user is typing in `NumberField`, the field echoes what was typed («۱۲٫۵»); rule A applies to the formatted display after save and everywhere `MoneyVM` is shown. If the T-065 PR (#93) or QuickAdd tests assume otherwise, note it in that PR, no new ESC needed.
- CA-05: `spokenText` is the same number text plus unit («۱۲۵٬۰۰۰ تومان» pattern), so it carries «۱۲٫۵۰ دلار» too; add one `MoneyVM` test for `USD 1200` checking `spokenText`, no spec change expected.

NEEDS_OWNER: no
