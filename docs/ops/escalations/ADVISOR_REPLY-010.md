# ADVISOR_REPLY-010 — type-role text styles (answer to ESC-010)
- Date: 2026-11-30 · By: Advisor · ESC location: `main` (`docs/ops/escalations/ESC-010.md`) · Class: D2

## Decision
**A** — `ui_check gen` emits one `TextStyle` per type role into the generated token file (`lib/design/tokens/design_tokens.g.dart`).

## Why
- Table 11-2-a MC-07 already names "the generated type-role file" as the only place `TextStyle(` + `fontSize:` is allowed; `tool/ui_check/README.md` MC-07 row says the same. A fits the rule as written: no erratum, no ADR.
- B would make an unwritten ADR-UI-007 (D3) block every M1 component; MC-03's ThemeData file is a separate question and stays open.
- C turns each helper into an MC-07 bypass, so the check would prove nothing.
- `design_tokens.json` is untouched, so the AX-02 checksum does not change; only MC-02 regeneration is needed.

## Actions
1. **Product/Contracts** (`tool/ui_check/**`): extend `tool/ui_check/src/generator.dart` to emit, per type role, a `TextStyle` with size, weight, `height = line / size` and the token letter spacing, plus a tabular-figures variant (`FontFeature.tabularFigures()`, NM-04). No colour in the generated style; colour is applied with `.copyWith(color:)` from `context.colors` at use (MC-03).
2. Same owner: regenerate `design_tokens.g.dart` (MC-02 byte-equal), add a VR-07 (a) good/bad sample for MC-07 if one is missing.
3. **Builder-UI**: expose the styles through `context.text.<token>` (TY-02 names this accessor); replace the TEMP body of `lib/style_guide/src/sg_type.dart` with a call into the generated styles and drop the TEMP / ESC-010 note.
4. No product file copies the T-010 helper in the meantime (AG-16 default in ESC-010 stays until action 3 lands).

## Follow-ups
- ADR-UI-007 is still unwritten; when it is drafted it should only reference this generator output for text styles and decide the MC-03 ThemeData file name. Decide it with ESC-011 (same missing ADR).
- Check that the font family token (if any) is set in the generated style or in ThemeData, not in both.

NEEDS_OWNER: no
