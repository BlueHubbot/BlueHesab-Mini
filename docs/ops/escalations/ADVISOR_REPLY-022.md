# ADVISOR_REPLY-022 — Bottom bar: «بیشتر» texts, icon and accent, bar surface, height at text scale 2.0
- Replies to: ESC-022 (lives on PR #144, branch `agent/ui-T-110-bottom-nav-bar`, not yet on main) · Date: 2027-01-01 · By: Advisor

## Decision
**A**, with one clarification to A3: the bar takes the surface, border and shadow of the «کارت و پنل» row of table 2-4 (`surface`, 1px `border`, `elev-0`) but **not** its radius; a full-width edge bar has radius 0, and the 1px border is on the top edge only.

## Why
- Verified on the PR branch: BN-01, BN-03, BN-04, BN-06 need «بیشتر», «ناوبری اصلی» and «{n} از {m}», and none is a KN-01 key; MC-17/KN-03 forbid literals, so catalog rows are the only lawful path (same route as SE-19).
- ADRX-05 lists `nav-<id>` for the ten ND-02 destinations only; «بیشتر» is not a destination, so it needs its own name. `settings` already uses `primary` (table 5-1), so `primary`/`primary-subtle` adds no new accent and keeps ND-05 (one accent per screen).
- B breaks TY-05 (scale 2.0 must not clip); C breaks BN-03 (label always visible) and BN-06. A keeps every BN rule.
- `bottom-nav-height` 64 stays the minimum token; a growing height mirrors table 7-15-b (PageHeader) and needs no new token.
- This is a D2 spec gap (AG-02, AG-08); no ADR acceptance, gate, scope or spend is involved.

## Actions
1. **Product/Contracts hat** — one spec PR (AG-02), touching only:
   - `docs/design/ui-spec/09-tone-and-copy.md`: new 9-4 family for navigation texts with three rows: «بیشتر» (short and full title), «ناوبری اصلی» (BN-06, SB-04), «{n} از {m}» (numbers via the formatter, KN-03). Family prefix and keys chosen by Product/Contracts per KN-01.
   - `docs/design/ui-spec/05-navigation-home-modules.md`: BN-03 height = minimum `bottom-nav-height` + bottom safe area, grows with the label line (72 + safe area at scale 2.0), label never clipped; BN-03/BN-04 bar surface = `surface`, 1px top `border`, `elev-0`, radius 0 (TK-10, TK-11); BN-04 «بیشتر» active pill = `primary-subtle`, icon `primary`.
   - ADRX-05 row: add `nav-more` (not mirrored).
   - `docs/design/SPEC_ERRATA.md`: register the gap as SE-NN and close it in the same PR, citing ESC-022 → ADVISOR_REPLY-022.
2. **Builder-UI hat (T-110, PR #144)**: keep texts, icon and accent as props, as the ESC's fallback says; after the spec PR merges, add `nav-more` to `lib/design/icons/app_icon.dart` and its registry test.
3. **Builder-UI / Tester hat**: add the three keys to the `copy` stage (TN-12 الف) and an overflow test of the bar at text scale 1.0 and 2.0 (TY-05).

## Follow-ups
- The shell wiring and `MorePage` packets stay blocked until the spec PR merges; T-110 itself is not blocked.
- Lead merges this reply only after PR #144 (or a PR carrying ESC-022) lands on main, so the ESC and its reply are on main together.

NEEDS_OWNER: no
