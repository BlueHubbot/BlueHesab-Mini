# ADVISOR_REPLY-013 — who draws and speaks `statusText` for a `critical` amount (answer to ESC-013)
- Date: 2026-12-05 · By: Advisor · ESC location: PR #82 (branch `agent/contracts-T-057-currency-amount`, `docs/ops/escalations/ESC-013.md`, T-057) · Class: D2 (missing rule, AG-08, CB-6)

## Decision
**B** — `CurrencyAmount` draws and speaks `statusText` itself when `tone == critical`, mirroring PercentageChange (NC-08, NC-09). Three refinements: (1) `statusText` sits after the unit with `space-2`, `caption`, `danger`; if it does not fit it wraps to the next line aligned `start` (as NC-08), and it never triggers or joins the CA-02 role ladder (the ladder still shrinks the number only, so the "third part" is a wrap, not a new rung); (2) the spoken join «{spokenText}، {statusText}» is one whole-pattern catalog row with parameters, not a literal «، » in code (KN-03); (3) a parent that already shows the status in its own slot (SummaryCard `progress.statusText`, SC-06/SC-09) passes a `neutral` amount, so the status is never drawn or spoken twice.

## Why
- CM-11 and VI-20 require that a status is never colour-only; B makes this hold by construction inside the only money widget (CA-04 already forces `statusText` to exist), while A relies on every future parent remembering it.
- NC-08/NC-09 already define exactly this pattern for the sibling component; one pattern for both keeps tests and reviewers consistent.
- CM-05's first sentence (label includes the visible text, AQ-01) supports adding `statusText` to the label because it becomes visible text; CM-05's "no words for states" covers interactive states (`selected`, `enabled`…), not a drawn status.
- Double text (B's risk) is removed by refinement (3); SC-03 already limits `critical` to places the page's HI-01 map names, so the rule touches few parents.

## Actions
1. **Product/Contracts (Agent 1 hat, AG-16 "accepted")**: amend `docs/design/ui-spec/07-components/7-04-currency-amount.md` — CA-02 (structure with optional `space-2` + `statusText`, wrap rule, ladder unchanged), CA-04 (drawing of `statusText`: `caption`, `danger`), CA-05 (label «{spokenText}، {statusText}» when critical), CA-08 (widget test for critical layout/wrap and the Semantics label). Add one sentence to SC-06: a value whose status is shown by `progress.statusText` is passed `neutral`. Add a `docs/design/SPEC_ERRATA.md` row (SE-NN) citing ESC-013 / ADVISOR_REPLY-013.
2. Same owner: add the whole-pattern row for the spoken join in section 9 and `design/copy/copy_fa.json` (reuse the NC-09 row if one already exists; otherwise one row used by both NC-09 and CA-05), regenerate `lib/design/copy/copy_catalog.g.dart`.
3. **Builder-UI** (follow-on to T-057, after PR #82 merges or on it if the Lead keeps it open): implement in `lib/design/components/currency_amount.dart` and `test/design/components/currency_amount_test.dart`; update the D0 note in `docs/agents/tasks/T-057.md` that says `CurrencyAmount` does not draw `statusText`.
4. **Tester**: golden for one critical amount in the four direction × theme combinations; a test that SummaryCard with `fraction > 1` speaks «بیش از بودجه» exactly once.

## Follow-ups
- PR #82 can merge with the AG-16 default (A behaviour) as shipped; no page passes `critical` yet. The first packet that passes a `critical` amount (budget, M2) waits for Actions 1–3.
- ESC-013 gets "Status: CLOSED" with the merge PR and the SE number once Actions land.

NEEDS_OWNER: no
