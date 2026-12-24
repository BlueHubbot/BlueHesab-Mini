# ADVISOR_REPLY-020 — Budget limits: `superseded_at` against a period (DD-09)
- Replies to: ESC-020 (lives on the head branch of PR #128, `agent/domain-T-096-month-spending`, "T-096: Home monthSpending numbers in the domain") · Date: 2026-12-24 · Advisor (scheduled run)
- Sources read on that branch: ESC-020; `docs/architecture/DATA_MODEL.md` §5 `m_budget_limits`, DT-A, DT-B, DD-09; `docs/architecture/MODULE_CONTRACT.md` `budget` module table; `docs/design/SPEC_ERRATA.md` (no row for this gap).

## Decision
**A**, with two precisions:
1. `superseded_at` is an **instant in the DT-A format** (ISO-8601 UTC with milliseconds, like `created_at`), set to the moment of the change; `valid_from` stays a DT-B date (`yyyy-MM-dd`, first day of the period in the row's `calendar`).
2. Effective row of a period (same scope, category, currency): candidates are rows with `valid_from ≤ period_start` whose `superseded_at` is null or, converted to a local date by the date layer and the row's `calendar`, is **on or after** `period_start`; pick the latest `valid_from`; ties by latest `created_at`, then by `id` (deterministic even for equal stamps).

## Why
- DD-09 already says "not superseded before it", which only makes sense if the stamp is compared with the period start; DT-A is the only instant format in the contract, so no new format is invented (AG-05, AG-08).
- Applying a change to the current period matches what the user sees on Home/budget (HM-04) and keeps "past months keep their original limits": earlier periods start before the new `valid_from`, and the old row was not superseded before them.
- B looks like a bug to the user; C contradicts "versioned instead of overwritten" (DATA_MODEL §5 comment).
- The only open case was a tie on `valid_from` (two edits in one month); the `created_at` + `id` tie-break closes it. This is a wording clarification of DD-09, not a schema change.

## Actions
- Architect (Product/Contracts hat): in `docs/architecture/DATA_MODEL.md` §5 add the comment `-- DT-A instant of the change; null = active` on `superseded_at`, and extend DD-09 with precision 2 above plus the rule "a change to the current period creates a new row with `valid_from` = first day of the current period and stamps `superseded_at` on the previous row". Cite ESC-020 / ADVISOR_REPLY-020. No SQL change, so `check_data_model_ddl.py` stays green (run it).
- Builder-Domain (budget limits packet, when the Lead writes it): implement `SetBudgetLimit` / `SupersedeBudgetLimit` / `GetBudgetPeriod` per this rule; unit vectors at least: (a) change on day 10 of the current month → current month shows the new limit, previous month the old one; (b) two edits in the same month → last edit wins; (c) equal `created_at` → `id` decides; (d) Jalali month boundary with a stamp near local midnight (date-layer conversion, Asia/Tehran).
- Lead: unblock the budget limits packet once the DATA_MODEL edit is merged; record ESC-020 as answered in STATUS. Nothing here touches PR #128's scope (T-096 does not depend on it).

## Follow-ups
- Not covered by the ESC, Lead decides (D1) in the packet: what "remove a limit" (supersede without a new row) does to the current period. Under this rule the current month keeps the old limit until the period ends; if the budget page should drop it immediately, the packet must say so and add a vector, or open a new ESC if it needs a contract change.
- No SPEC_ERRATA row is needed (DD-09 is a contract in `docs/architecture/`, not the UI spec); the DATA_MODEL edit is the fix.

NEEDS_OWNER: no
