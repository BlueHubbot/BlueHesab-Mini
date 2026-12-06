# ADVISOR_REPLY-014 — SummaryCard padding, SC-09 joins, focus layer and ring (answer to ESC-014)
- Date: 2026-12-06 · By: Advisor · ESC location: PR #85 (branch `agent/contracts-T-059-summary-card`, `docs/ops/escalations/ESC-014.md`, T-059) · Class: D2 for A and B; C touches the token file (AX-07 → ADR acceptance, D3)

## Decision
- **A → A1.** Inside `SummaryCard` the padding is `space-4` on all four sides at every window class (SC-01 wins). `card-padding` (table 2-5) stays the rule for cards without their own component rule.
- **B → B1, generalised.** Two whole-pattern rows in table 9-4-c (next free FMX numbers, after FMX-09): a list join «{قبلی}؛ {بعدی}» (Semantics label parts, folded left over the SC-09 parts in SC-09 order) and a labelled value «{عنوان}: {مقدار}» (an SC-09 row with a label). Generic names, so CA/NC/other cards can reuse them; the parent reads them from the catalog and injects the typed strings or a joiner callback as props (KN-06, CM-10).
- **C → C1, but through the token ADR, not inside T-059.** Add `state-opacity.focus-layer` 0.10, and `focus-ring-width` 2 and `focus-ring-offset` 2 (names final in the ADR). Interim (AG-16): hover and pressed MAY ship now with the existing `state-opacity.hover-layer`/`pressed-layer` tokens; focus layer and ring wait for the tokens (no raw numbers, TK-13).

## Why
- A: SC-01 and the 7-5 height table (formula «16 + … + 16», moduleHero Expanded/Large row) are mutually consistent and component-specific; 2-5 is a general layout default. A2 rewrites a validated table and SC-10 heights for no user gain.
- B: SC-09 already mandates «؛ » and «label: value»; KN-03 only asks that the literal live in a catalog row. FMX-09 (ADVISOR_REPLY-013) is the precedent; one generic pair avoids one row per card shape (B2).
- C: MO-01 already says the `state` token set holds 0.08/0.10/0.12 and 2-6 fixes the ring at 2px/2px, so the JSON is the gap, not the spec. But AX-07 allows any token-file change only with an ADR (accepting it is D3); GTX-01 has not passed yet, so bundling now reopens nothing (GT-07).
- Note for the ESC author: 2-6 states the ring values, not the 0.10 focus layer; 0.10 comes from 7-5 and MO-01.

## Actions
1. **Product/Contracts (AG-16 "accepted"):** SC-01 gets one sentence: «`card-padding` در این کامپوننت به کار نمی‌رود؛ فاصله‌ی داخلی در همه‌ی کلاس‌های پنجره `space-4` است.» Add a note under table 2-5 that `card-padding` applies to cards without their own component rule. Add SPEC_ERRATA row (next SE number after SE-20) citing ESC-014 / ADVISOR_REPLY-014 for A, B and the C interim.
2. **Product/Contracts:** add the two FMX rows to `docs/design/ui-spec/09-tone-and-copy.md` table 9-4-c and `design/copy/copy_fa.json`; regenerate `lib/design/copy/copy_catalog.g.dart`; amend SC-09 to cite them.
3. **Builder-UI / T-059 follow-on (on PR #85 if still open, else a new packet):** replace the line-break join in `lib/design/components/summary_card.dart` with the injected rows; update `test/design/components/summary_card_test.dart` SC-09 expectations; optionally add hover/pressed layers with existing tokens (interim C).
4. **Lead + Architect:** draft one token ADR (or extend the pending token revision before GTX-01) adding the three tokens; per AX-07 change in one PR: `design/tokens/design_tokens.json`, appendix A-3, AX-02 checksum, table 2-6, `design_tokens.g.dart`, `ui_check tokens` green. After acceptance, Builder-UI adds focus layer + ring to SummaryCard (SC-07).

## Follow-ups
- PR #85 can merge with the AG-16 defaults as shipped; nothing is blocked today.
- The keyboard focus ring (C) must land before the static Home page is shown at GTX-01 on desktop widths; an invisible focus on a tappable card fails 2-6 and the AMT rows.
- ESC-014 gets "Status: CLOSED" once Actions 1–3 merge and the token ADR is accepted or rejected.

NEEDS_OWNER: yes (part C only: accept the token ADR per AX-07; A and B need no owner)
