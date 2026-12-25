# ADVISOR_REPLY-021 — Module migrations: `module_schema` DDL (MG-05)
- Replying to: ESC-021 (lives on PR #131, branch `agent/domain-T-098-budget-limits`, "T-098: budget limits in the domain") · Date: 2026-12-25 · Class: D2

## Decision
**A** — `module_schema(module_id, version, applied_at, checksum, PRIMARY KEY (module_id, version))`, created by core step v5; module steps run after core steps in the same transaction; `PRAGMA user_version` stays the core version only.

## Why
- MODULE_CONTRACT §5 requires module migrations after core migrations "in the same transaction batch" with full rollback; A is exactly that.
- MG-01 gives core steps history + checksum; B would drop that protection for module steps, so an edited released module step would go unnoticed.
- MG-05 names `module_schema(module_id, version)` as the minimum key, not the full column list; A is a superset, so it refines MG-05 rather than contradicting it. C contradicts MG-05 and MODULE_CONTRACT §5 outright.
- MDC-T7 holds because the module step lists come from `app/module_list.dart` via the registry, never from core code.

## Actions
1. **Architect** — `docs/architecture/DATA_MODEL.md`: add the `CREATE TABLE module_schema …` DDL of option A to §5; extend MG-05 with: "history per (module_id, version) with checksum as in MG-01; current module version = MAX(version) for that module_id; `user_version` is core-only". Mirror one line in MODULE_CONTRACT §5. Extend `check_data_model_ddl.py` to cover `module_schema`.
2. **Builder-Domain** — `lib/core/persistence/app_schema.dart` (core step v5 creating `module_schema`) and `lib/core/persistence/app_database.dart` (accept module migration lists from the registry; run pending module steps after core steps inside the same `transaction`; verify module checksums on every open like `schema_migrations`). The MG-02 recovery copy is also taken when only module steps are pending.
3. **Builder-Domain** — `m_budget_limits` as `budget` module step 1 (not a core step), in a follow-up task after T-098; T-098 itself may ship with the in-memory adapter as the ESC states.
4. **Tester** — MG-04 tests for module steps (empty DB and previous fixture → same schema), a test that an edited module step is refused, rollback-of-everything on a failing module step, and MDC-T7 still passing with `budget` removed.

## Follow-ups
- Rules to write down with the DATA_MODEL edit (decided here, interim until the Architect records them):
  - Module steps run for every module compiled into the build, whether `modules.enabled` is true or false (disabling never deletes data, MG-05; re-enabling must not need a migration).
  - A `module_schema` row for a module that is absent from this build is left untouched and not checked (MDC-T7 / I-10 spirit: no silent data loss).
  - A module whose recorded version is higher than this build knows → refuse to open, same as MG-03.
- Lead: register this as an erratum row in `docs/design/SPEC_ERRATA.md` until the DATA_MODEL edit is merged, then close ESC-021.

NEEDS_OWNER: no
