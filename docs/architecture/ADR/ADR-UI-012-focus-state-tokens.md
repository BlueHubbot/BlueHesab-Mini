# ADR-UI-012: Focus-state tokens — focus layer, focus-ring width and focus-ring offset
- **Status:** PROPOSED (drafted 2026-12-08 in T-063; the product owner accepts or rejects, AX-07 and AUTONOMY_AND_ESCALATION §4)
- **Date:** 2026-12-08
- **Owner:** Architect with the Lead (ADVISOR_REPLY-014 Action 4), for Product/Contracts (Agent 1), who owns the token file
- **Approver:** Product owner

## Context and problem
Keyboard focus must be visible on every tappable control (table 2-6, AMT rows). The spec already gives the numbers: MO-01 says the `state` token set holds the opacities 0.08 / 0.10 / 0.12 for hover / focus / pressed; table 2-6 says the focus ring is 2px with `focus-ring`, drawn 2px outside the edge with radius = control radius + 2; the 7-5 state table uses a 0.10 focus layer on `SummaryCard`. The token file (`design/tokens/design_tokens.json`, tokens 2.0) has `state-opacity.hover-layer` 0.08 and `pressed-layer` 0.12, and the colour `focus-ring` per theme, but **no focus-layer opacity and no ring width or offset**. Code may not use raw numbers (TK-13) and agents may not invent tokens (TK-09, AG-05), so focus cannot be drawn today. ESC-014 C raised this; ADVISOR_REPLY-014 decided C1 through an ADR because AX-07 allows any token-file change only with an ADR, and accepting an ADR is D3.

## Decision drivers
Spec values already exist (no new design choice); one token change per AX-07 PR; GTX-01 has not passed, so adding tokens now reopens no gate (GT-07); focus must be visible before the static Home page is shown at GTX-01 on desktop widths (ADVISOR_REPLY-014 follow-up).

## Options considered
1. **Three tokens in existing groups (chosen):** `state-opacity.focus-layer` = 0.10; `size.focus-ring-width` = 2; `size.focus-ring-offset` = 2. Cost: one AX-07 PR. Risk: low; values are copied from MO-01 and 2-6.
2. **Hard-code 0.10 / 2 / 2 in the components.** Rejected: breaks TK-13 and fails `ui_check` raw-number rules.
3. **Ship without a focus layer and ring** (hover and pressed only, the AG-16 interim). Rejected as a final state: an invisible focus on a tappable card fails table 2-6 and the AMT rows; acceptable only until this ADR is decided.
4. **A new `focus` group** holding all three. Rejected: adds a group to A-2 and the generator for no gain; `ring-stroke` / `ring-gap` already set the precedent for ring sizes in `size`.

## Decision criteria
Fidelity to existing spec values (MO-01, 2-6, 7-5); smallest change to the token schema (AX-03: three names, no new group); no raw numbers in widgets (TK-13); `ui_check tokens` (VT-01…VT-06) stays green.

## Decision
Proposed: Option 1.

| Token | Group | Value | Source rule |
|---|---|---|---|
| `focus-layer` | `state-opacity` | 0.10 | MO-01; 7-5 state table |
| `focus-ring-width` | `size` | 2 | table 2-6 |
| `focus-ring-offset` | `size` | 2 | table 2-6 |

The ring colour stays the existing per-theme `focus-ring` colour (and its contrast group); the ring radius stays "control radius + `focus-ring-offset`" as 2-6 says, so no radius token is added. The layer colour is `text-primary` as for hover and pressed (MO-01). Motion is unchanged (MO-01: `micro` and `standard`).

## Reasons
The values are not new design: they are already normative in MO-01 and 2-6, only missing from the file (ADVISOR_REPLY-014 "Why", C). Keeping them in existing groups follows the `ring-stroke` precedent and keeps the AX-03 name list change to three rows.

## Consequences and trade-offs
After acceptance, one Product/Contracts PR changes together, per AX-07:
1. `design/tokens/design_tokens.json`: the three keys; `meta.tokens-version` 2.0 → 2.1 (additive, no value changed); `meta.checksum` recomputed (AX-02 recipe).
2. Appendix A: A-2 name list (AXT-05 count 6 → 7; the `size` row count + 2), A-3 reference block, AX-02 reference checksum, AX-04 note on what is new.
3. Table 2-6 cites the two ring tokens; MO-01 / 7-5 cite `state-opacity.focus-layer`.
4. Regenerated `lib/design/tokens/design_tokens.g.dart`; `theme_derivation.dart` gets `focusLayer` beside `hoverLayer` / `pressedLayer`.
5. `dart run tool/ui_check/ui_check.dart tokens` green; goldens regenerated where they exist (VR-04, GM-06).
Then a Builder-UI packet draws the focus layer and ring on `SummaryCard` (SC-07) and ESC-014 closes. SE-21 (C part) closes with the token PR.
Trade-off: one more token-version bump before GTX-01; no visible change for users who do not use a keyboard.

## Acceptance test
- `ui_check tokens` (VT-01…VT-06) green on the changed file, and the file equals A-3 with the AX-02 checksum (AX-08 a–b).
- `design_tokens.g.dart` exposes the three tokens; a `ui_check` raw-number scan finds no 0.10 / 2.0 literal for focus in `lib/`.
- Widget test (follow-on packet): a tappable `SummaryCard` with keyboard focus paints a `text-primary` layer at `focus-layer` opacity and a ring of `focus-ring-width` at `focus-ring-offset` outside the card edge, in all four themes; a non-tappable card takes no focus.

## Security, privacy, licensing and operational implications
None. No dependency, no data, no network. Design values only.

## Evidence and links
- ESC-014 C; ADVISOR_REPLY-014 Decision C1, Action 4, follow-ups (`docs/ops/escalations/`).
- Spec: MO-01 (`docs/design/ui-spec/04-motion.md`), table 2-6 (`docs/design/ui-spec/02-tokens.md`), 7-5 state table and SC-07 (`docs/design/ui-spec/07-components/7-05-summary-card.md`), AX-02/AX-03/AX-07/AXT-05 (`docs/design/ui-spec/A-appendix-tokens.md`), TK-09, TK-13, AGX-04, AD-01, AD-05, GT-07.
- Token file today: `state-opacity` = {hover-layer 0.08, pressed-layer 0.12, disabled-content 0.38, disabled-surface 0.12}; `size.ring-stroke` / `ring-gap` exist; no focus entries.
- SE-21 (`docs/design/SPEC_ERRATA.md`).

## Revisit triggers
A contrast or visibility finding at GTX-01 for the ring on any theme; a platform focus convention that conflicts (for example a system focus ring on macOS that doubles ours).

## Related requirements, ADRs and PRs
ADR-UI-011 (themes and tokens 2.0); T-059 (PR #85), T-060 (PR #87); T-063 (this draft).
