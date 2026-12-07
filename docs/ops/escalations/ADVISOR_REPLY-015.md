# ADVISOR_REPLY-015 — SummaryCard support row when label and value do not fit (answer to ESC-015)
- Date: 2026-12-07 · By: Advisor · ESC location: PR #88 (branch `agent/ui-T-061-sg-components`, `docs/ops/escalations/ESC-015.md`, T-061) · Class: D2 (missing rule, AG-08, CB-6)

## Decision
**A** — stack. When the label's longest word + `space-2` + the value's natural width (number + `space-1` + unit, CA-02) do not fit in the row, the label takes its own line(s) at `start` (up to two lines, CM-07) and the value follows directly on the next line at `end`, with the full row width so the CA-02 ladder can act. Refinements: (1) no new gap and no new token: the stacked value sits right under the label (the row's `minHeight` 24 stays a minimum, CM-07); (2) when it fits, the layout is exactly today's SC-04 row, so SC-10 item 2 heights at scale 1.0 do not change; (3) an unlabeled row (value at `start`) is unaffected; (4) the decision is width-driven only, never by text scale value, so it is testable as a pure function (`summaryRowInline`).

## Why
- CM-07 forbids overflow and truncation up to scale 2.0; CA-02 needs a bounded width, which only a full-width line gives the value.
- A keeps every word and digit visible (C hides label text against CM-07) and adds no ratio/number (B would need a new token, TK-13, AG-05).
- Same "wrap to the next line" pattern as NC-08 and ADVISOR_REPLY-013 refinement 1, so reviewers and tests see one pattern.
- CA-02's ladder stays a fallback: stacking first means the value shrinks only if it does not fit even alone on a line.

## Actions
1. **Product/Contracts (Agent 1 hat, AG-16 "accepted")**: add one sentence to SC-04 in `docs/design/ui-spec/07-components/7-05-summary-card.md` stating the stack rule above (alignment `start`/`end`, no extra gap, CA-02 then applies). Add to SC-10 a widget test: at 360 width, scale 2.0, the HM-03 row «درآمد این ماه / ۱۲٬۰۰۰٬۰۰۰ تومان» stacks with no overflow; at scale 1.0 it stays inline. Add a `docs/design/SPEC_ERRATA.md` row (SE-NN) citing ESC-015 / ADVISOR_REPLY-015.
2. **Builder-UI** (T-061, on PR #88): keep the AG-16 default already shipped in `lib/design/components/summary_card.dart` (`summaryRowInline`, stacked branch of `_row`); make sure it matches refinements (1)–(4) and that the unit tests of `summaryRowInline` cover the fit/no-fit boundary.
3. **Tester**: the scale-2.0 "worst case" golden of SC-10 / HI-09 (Compact, table 10-3-a) includes a stacked support row, in the four direction × theme combinations.

## Follow-ups
- PR #88 can merge with the shipped default; the spec sentence (Action 1) must land before the static Home page is offered at GTX-01.
- ESC-015 gets "Status: CLOSED" with the merge PR and the SE number once Action 1 lands.

NEEDS_OWNER: no
