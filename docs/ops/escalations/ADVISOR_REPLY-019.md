# ADVISOR_REPLY-019 — Archived categories in QuickAdd defaults and saves
- Replies to: ESC-019 (on `main`, from T-091, commit `818f847`) · Date: 2026-12-22 · By: Advisor (scheduled run)
- Rule IDs read: SD-01, SD-04, CP-01, PK-01, PK-03 (`docs/design/ui-spec/06-quickadd-and-three-tier.md`, `07-components/7-16-03.md`), TQ-08, DD-08 (`docs/architecture/DATA_MODEL.md`), IDP-01, AG-08, CB-6; code: `lib/core/quickadd/quick_add_defaults.dart`, `lib/core/quickadd/quick_add.dart` (`_save`, `QuickAddFailure`)

## Decision
**B, with two precisions.**
1. **Suggestions:** an archived category is never suggested. It is skipped in the SD-04 ranking, both for the default `categoryId` and for `frequentCategoryIds` (max 5), and the next active category moves up. If no active category is left in the window, the default is `null` («بدون دسته»). The same use-case also leaves archived categories out of the "all categories" list it hands to the picker (PK-01: removing invalid options is use-case work; PK-03 only lays the list out).
2. **Saves:** `SaveQuickAdd` does not check category status. A draft that already holds a category archived in the meantime is saved as typed (DD-08: transactions keep `category_id`). No new `QuickAddFailure` value and no new copy row. A category id that does not exist at all stays a shape/invalid-draft error as today.

## Why
1. B extends SD-01's account rule to categories for suggestions, which is the evident intent of archiving; it adds a filter, not a number (AG-08).
2. DD-08 explicitly allows transactions to reference archived categories, so accepting the save breaks no invariant; categories, unlike accounts, carry no balance (so the asymmetry with `accountMissing` is safe).
3. A would need a new failure reason plus a copy-catalog row (CM-10) and still loses typed input; the race it guards against is narrow.
4. C defeats archiving for up to 30 days.
5. Not D3: no ADR, gate, scope, money or legal change. One erratum row records the rule until the spec is amended.

## Actions
| # | File(s) | Owner hat |
|---|---|---|
| 1 | `docs/design/SPEC_ERRATA.md`: new row (next free SE number) "SD-01/SD-04 ↔ DD-08: archived categories", interim rule = Decision 1 and 2 above, status OPEN until 06 · SD-01 names categories. | Product/Contracts |
| 2 | `lib/core/quickadd/quick_add_defaults.dart`, `quick_add_history.dart`, `sqlite_quick_add_history.dart`: exclude archived categories from the SD-04 ranking (memory and SQLite adapters behave the same). Category list for the picker: active only. | Builder-Domain |
| 3 | Tests: add TQ-08-style vectors — (a) the top category archived → the second becomes default and frequent shrinks by one; (b) all categories in window archived → `null`; (c) save with an archived category succeeds and the row keeps `category_id`; (d) memory and SQLite give equal output. | Builder-Domain / Tester |
| 4 | F05 page packet (M2, archive-category page) cites this reply and the new SE row. | Lead |
| 5 | Set `Status: CLOSED` on ESC-019 once Actions 1–3 are merged. | Lead |

## Follow-ups
- No open PR is blocked (PR #123 T-092 and PR #111 are unrelated to this rule).
- When the spec is next amended, SD-01 should say "accounts and categories" for archived items; then close the SE row.
- Reports and lists still show archived categories on old transactions (DD-08); that is not changed here.

NEEDS_OWNER: no
