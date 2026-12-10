# ADVISOR_REPLY-017 — `ui.theme` stored shape and the `ui.digitMode` default

- Re: ESC-017 (lives on the head branch `agent/domain-T-067-settings-keys` of open PR #96, not yet on `main`) · Date: 2026-12-10 · By: Advisor · Class: D2

## Decision
**Q1: A**, with three precisions below. **Q2: A** (`auto`).

- `ui.theme` = `ivory|plum|clay|glow|auto|custom`, default `ivory`.
- `ui.themeSchedule` = JSON array of `{"from":"HH:mm","theme":"ivory|plum|clay|glow"}`; default the four ADR-UI-011 §2 slots (06:00 ivory, 11:00 clay, 17:00 plum, 21:00 glow). Entries sorted by `from`, unique, at least one; `auto` and `custom` are not allowed inside the schedule.
- `ui.customTheme` = JSON object of the four user-picked roles only (`bg`, `surface`, `text`, `accent`, each `#RRGGBB`); all other roles are derived at runtime (theme_derivation, SE-13). On read, a value that fails the contrast guard or does not parse is ignored and `ui.theme` behaves as `ivory`; the row is kept, never deleted (DATA_MODEL §6 "unknown keys are ignored, never deleted").
- `ui.digitMode` default `auto` (NM-01).

## Why
1. ADR-UI-011 is ACCEPTED and ranks above DATA_MODEL and MVP_SCOPE (AGENTS.md source order); §6's `light|dark|system` and F10's «روشن/تاریک/سیستم» are stale text, not a competing decision.
2. ADR-UI-011 §3 and T-013 ask for one «تم من»; a `custom_themes` table (B) adds a migration and a backup array for scope nobody asked for. Settings rows already travel in the backup `settings` array (DATA_MODEL §10, BACKUP_RESTORE), so "custom themes included in backups" is met with no format change.
3. `ivory` is the first theme in ADR-UI-011 §1 and the 06:00 slot; it is the conservative default (AG-08) and changes nothing the owner decided. Storing only the four picked colours keeps the stored value small and lets T-012's derivation stay the single source of the other roles.
4. NM-01 defines `auto` as "Persian → Persian digits, English → Latin"; it is the only value that needs no extra rule and already ships as the interim default in T-067.
5. Contract text sync to an accepted ADR, no money behaviour, no scope change → D2, not D3.

## Actions
- Architect / Product/Contracts hat (DATA_MODEL owner): in `docs/architecture/DATA_MODEL.md` §5 change the `settings.value` comment to "JSON-encoded scalar/array/object"; in §6 replace `ui.theme (light|dark|system)` with the three keys above (values, defaults, validation in one line each) and add "`ui.digitMode` default `auto`". Cite ADR-UI-011 §1–§3 and ESC-017.
- Same hat: `docs/product/MVP_SCOPE.md` F10: «تم (عاج/آلو/سفال/شب‌تاب، خودکار، تم من)» and add ADR-UI-011 to the rule column.
- Builder-Domain (T-067 / PR #96 or a follow-up packet after it merges): add `ui.theme`, `ui.themeSchedule`, `ui.customTheme` to `lib/core/settings/settings_keys.dart` with the validation above and tests (bad schedule order, `auto` inside the schedule, unparseable or low-contrast custom value → fallback `ivory`, row kept); keep `DigitMode.auto` and replace the "interim, no source states one" comment with a DATA_MODEL §6 / ADVISOR_REPLY-017 reference. The contrast check on read must call T-012's pure-Dart `contrast_guard.dart` through a domain interface, not re-implement it.
- Builder-UI (T-013): use these keys unchanged; the `auto` switch stays deferred while a sheet/form is open (ADR-UI-011 §2).
- Lead: set ESC-017 to `Status: CLOSED` (pointing to this reply) in the PR that edits DATA_MODEL §6; T-013 is unblocked on this point once that PR merges.

## Follow-ups
- BACKUP_RESTORE test: one round-trip test that a `ui.customTheme` object and a non-default `ui.themeSchedule` survive backup/restore byte-equal (T-013 acceptance item "custom theme survives backup and restore").
- If the owner later wants several saved custom themes, that is a new scope item (MVP_SCOPE, D3) and option B returns then; not now.
- Restore of a backup made before this change: an old `ui.theme` value `light|dark|system` is unknown → treated as `ivory`, row overwritten only when the user picks a theme.

NEEDS_OWNER: no
