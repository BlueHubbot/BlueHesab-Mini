# ADVISOR_REPLY-018 — Custom theme («تم من»): where its other colour roles come from
- Replies to: ESC-018 (lives on PR #101, branch `agent/ui-T-013-theme-engine`) · Date: 2026-12-12 · By: Advisor (scheduled run)
- Rule IDs read: ADR-UI-011 §1 and §3, SE-13 (`docs/design/SPEC_ERRATA.md` on the PR branch), ADVISOR_REPLY-002, `lib/design/tokens/theme_derivation.dart` (`ThemeSource`, `deriveThemeRoles`, `isDarkSurface`), `lib/core/settings/theme_settings.dart` (`CustomEffectiveTheme`, `fallback`), `docs/agents/tasks/T-013.md` (Split), AG-08, AG-16

## Decision
**A, with three precisions.**
1. **Base theme** = the named theme (any of the four) whose `surface` luminance is nearest to the custom `surface`. From it the custom theme takes the seven owner-approved fills unchanged. Owner fills are never shaded or mixed (they stay "A" values, ADVISOR_REPLY-002). If one of them fails its VTG group on the custom surfaces, try the next named theme's set, nearest luminance first. If no set passes, saving is blocked with the guard message (ADR-UI-011 §3: "Saving an unreadable theme is not possible").
2. **Mechanical roles** ("B" in SE-13): `ink` = the text pick, `accent` = the accent pick. `surface2`, `line` and `text2` are mixed from the picks by fixed shares. `onaccent` = whichever of the base `onaccent`, the text pick or the bg pick first reaches 4.5:1 on accent. `primary-text` = the guard's nearest passing shade (same rule as Clay). `on-background-text` = `text`, `on-background-text-secondary` = `text2` (3:1, large text only). Then run `deriveThemeRoles` and the full VTG set as usual. Only these derived roles may take a guard shade.
3. **No Clay exception for a custom theme:** `backgroundCarriesText` is always true, because ADR-UI-011 §3 and `ThemeSettings` already require text ≥ 4.5:1 on bg. This holds even when Clay is the base theme.

## Why
1. A reuses the SE-13 derivation rule and its guard, which are already accepted. It adds a rule, not a value, so AG-08 is met.
2. The owner-approved fills reach a custom theme only as approved values. Since no colour that carries money meaning is invented, no new owner pass is needed.
3. Mixing shares are fitted to the four named themes, not invented (see Actions 1). So a custom theme built from a named theme's picks reproduces that theme closely, which gives a natural test oracle.
4. B is a special case of A (two bases instead of four) and has the hue risk that the ESC names. C changes ADR-UI-011 §3 (D3) for no gain.
5. Hue clash between a custom accent and a status fill is accepted as a visual risk only. The guard covers contrast. T-071's editor preview shows the status fills so the user sees any clash.

## Actions
| # | File(s) | Owner hat |
|---|---|---|
| 1 | `docs/design/SPEC_ERRATA.md` SE-13: add a "Custom theme (ADVISOR_REPLY-018)" paragraph. `docs/agents/tasks/T-012.md` "Derivation rule": add the custom-theme rule. Write the shares for `surface2`, `line` and `text2` as numbers fitted (least squares, recorded) to the four named themes in `design/brand/themes-v2.json`, plus the base-selection order and the onaccent order above. | Product/Contracts |
| 2 | `lib/design/tokens/theme_derivation.dart`: add `customThemeSource(picks, named sources)` → `ThemeSource` (or a `StateError` / blocked result). Tests: (a) the picks of each named theme give roles within the fitted tolerance of that theme; (b) one `custom_palette` combination passes the full VTG set; (c) negative control: a palette whose fills fail on every base set blocks saving. | Builder-UI (T-071) |
| 3 | T-071 packet cites this reply and SE-13. `effectiveThemeColors` keeps painting a custom theme as Ivory until Action 2 lands (AG-16, T-013 default). | Lead |
| 4 | Set `Status: CLOSED` on ESC-018 after Action 1 is merged. | Lead |

## Follow-ups
- PR #101 (T-013) is not blocked by this reply and may be reviewed and merged on its own. Its Ivory default for a custom theme stays correct until T-071.
- T-071 still needs copy-catalog rows for the guard message and the editor, plus a page spec (Product/Contracts), as T-013's Split says.
- If the owner later wants per-theme custom fills or a hue rule for status colours, that is a new decision (D3, ADR-UI-011 amendment), not part of this reply.

NEEDS_OWNER: no
