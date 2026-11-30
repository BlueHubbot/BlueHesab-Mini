# ADVISOR_REPLY-011 — copy key → code identifier mapping (answer to ESC-011)
- Date: 2026-11-30 · By: Advisor · ESC location: PR #72 (branch `agent/contracts-T-050-copy-catalog-v0`, T-050) · Class: D2

## Decision
**A** — the generated identifier is the lowerCamelCase of the KN-01 key, using the existing `camel()` of `tool/ui_check/src/generator.dart` (`hmx.03.moreCurrencies` → `CopyFa.hmx03MoreCurrencies`).

## Why
- KN-01 only requires that the mapping is "defined once"; one shared `camel()` for tokens and copy satisfies that, and `copy_stage.dart` on PR #72 already imports it.
- It keeps a machine link key ↔ spec row ↔ identifier; C would add a second naming scheme with no such link.
- Renumbering risk is low: KN-04 forbids changing a published ID and reusing a deleted one.
- B would block the Home page on an unwritten ADR-UI-007 (D3) for a reversible, regenerable choice.

## Actions
1. **Product/Contracts** on PR #72: add a `docs/design/SPEC_ERRATA.md` row for KN-01 ("mapping = lowerCamelCase via `camel()` in `tool/ui_check/src/generator.dart`; interim until ADR-UI-007, ESC-011 / ADVISOR_REPLY-011").
2. Same owner: keep the generated-file header note but point it to the erratum instead of "interim"; add a test that two distinct keys never map to the same identifier (collision fails the copy stage) and that the result is a valid Dart identifier.
3. **Builder-UI**: consumers read only the typed accessor (KN-06), never the key string.

## Follow-ups
- When ADR-UI-007 is drafted, it records this rule and the ESC-010 decision (ADVISOR_REPLY-010) together; the erratum closes then.
- PR #72 still needs a reviewer other than the author before merge (DoD).

NEEDS_OWNER: no
