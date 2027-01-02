# tool/ui_check — machine checks of the UI constitution

**Owner:** Product/Contracts (Agent 1, AGR-01) · **Tasks:** T-003 (tokens), T-016 (rules), T-038 (VR-05 report), T-050 (copy catalog v0) · **Rules:** VR-01, VR-03, VR-05, VT-01…VT-06, MC-01…MC-17, MC-21 (partial), MC-23, MC-24, KN-01…KN-06, TN-12, TK-08, AX-02, ADR-UI-009.

## Commands (run from the repository root)
```
dart run tool/ui_check/ui_check.dart                        # all stages: tokens + rules (VR-01)
dart run tool/ui_check/ui_check.dart --report=<path>        # same; VR-05 report elsewhere (T-038)
dart run tool/ui_check/ui_check.dart rules                  # MC rows over lib/ (T-016)
dart run tool/ui_check/ui_check.dart tokens                 # MVP profile (default)
dart run tool/ui_check/ui_check.dart tokens --profile=full  # fails while the manifest exempts anything
dart run tool/ui_check/ui_check.dart gen                    # rewrite lib/design/tokens/design_tokens.g.dart
dart run tool/ui_check/ui_check.dart copy                   # copy catalog v0 (T-050)
dart run tool/ui_check/ui_check.dart copy-gen               # rewrite lib/design/copy/copy_catalog.g.dart
```
Exit codes: 0 pass, 1 findings, 64 usage error. Output is deterministic (VR-07 ث).

## VR-05 report (T-038)
The command without a stage argument (`all`) also writes one Markdown report, by default `build/ui_check/report.md` under the root (git-ignored; `--report=<path>` overrides). Sections, in order: **Rules** (every token-stage rule and every covered MC row GREEN or RED with its finding count, VT-04 EXEMPT, VT-05 NOT_COVERED, every uncovered row UNCOVERED with its reason, MC-23), **Contrast pairs per group** (VTG-01…VTG-10, pairs and minima per theme, the total over the four themes, VT-02/VT-03), **Goldens changed** (GM-06) and **Device profile** (PV-03) — both say they belong to the "test" and "device" stages of VR-02 and are filled by later tasks — and **Findings**. Built by `src/report.dart` as a pure function: no clock, no absolute path, byte-equal over the same tree (VR-07). `tokens`, `rules` and `gen` write no report; exit codes are unchanged and stdout gains one last line naming the report.

## What the `tokens` stage checks
| Rule | Check |
|---|---|
| AX-02 | UTF-8 without BOM, LF only, one final LF, keys in the order of block A-3 |
| VT-01 | every name of table A-2-a (AXT-01…AXT-13) present and nothing else; six-digit hex colours; alias targets exist; `meta.checksum` = sha256 of the file with `"checksum": ""` (prints the right value on mismatch) |
| MC-02 | `lib/design/tokens/design_tokens.g.dart` is byte-equal to a fresh generation |
| TK-08 | the `background` of a dark theme (surface luminance < 0.18) is not `#000000` |
| VT-02 | every pair of `contrast.groups` in both themes meets its group threshold; a failure carries the group ID (VTG-nn) |
| VT-03 | per-theme pair checks for VTG-01…VTG-09 (tokens 2.0: Ivory, Plum, Glow 107, Clay 87, 408 in all), each set's `count` and `min` per theme (two decimals) equal the computation; VTG-10 is reported apart |
| VT-04 | reported as the only exemption (`border` on surfaces) |
| VT-05 | not covered here: pixel contrast belongs to component widget tests |
| VT-06 | only groups VTG-01…VTG-10, only registered colour names |
| ADR-UI-009 | `design/mvp_manifest.json` is valid; `--profile=mvp` lists `NOT_IN_BUILD`; `--profile=full` fails on any exemption; ND-02 core destinations present |

Token checks are never reduced by the profile (ADR-UI-009 §2).

## What the `rules` stage checks (T-016)
Only `lib/**.dart` (MC-24). A small lexer (`src/dart_lexer.dart`) blanks comments and string bodies, so code patterns never match inside them; string rows look only inside literals; VR-03 looks only inside comments. One line per violation: `<ID> <path>:<line> <message>`.

| Rule | Pattern (table 11-2-a) | Allowed in (as matched) |
|---|---|---|
| MC-01 | `Color(0x`, `Colors.`/`CupertinoColors.`, `Color.fromRGBO/ARGB`, 6/8-digit `0x` numbers, `#RRGGBB(AA)` in strings | `lib/design/tokens/design_tokens.g.dart`; plus `lib/design/tokens/theme_derivation.dart` and `contrast_guard.dart` (SE-14), which still fail on `Color(`, `Colors.`, `Color.from…` and any `package:flutter/` import |
| MC-03 | `.colorScheme`, `Theme.of(…).…Color` | nothing yet: the ThemeData file is named by ADR-UI-007 |
| MC-05 | `BoxShadow(`, `Shadow(`, `elevation:`, `BackdropFilter(`, `ImageFilter.blur`, `Linear/Radial/SweepGradient(` | the generated token file |
| MC-06 | a numeric literal other than zero (`0`, `0.0`, `0x0` pass) anywhere inside any argument of `EdgeInsets.<ctor>(`, `EdgeInsetsDirectional.<ctor>(`, `BorderRadius.circular(`, `Radius.circular(`, or inside the top-level `width:`/`height:` argument of `SizedBox(` (T-048; a named constant is not seen without static types) | nowhere (an intermediate value only with an ADR, TK-13) |
| MC-07 | `TextStyle(` with a top-level `fontSize:` | the generated token file (type roles) |
| MC-08 | `Duration(milliseconds:`, `Curves.`, `AnimationController(`, `AnimatedContainer/Size/Positioned(`, `TweenAnimationBuilder(`, `Hero(`, `Lottie…`, `Rive…`, `package:lottie/` and `package:rive/` imports | any path with a segment `app_motion/` (D0: location not chosen yet); plus the generated token file (SE-14) |
| MC-09 | `Platform.is…`, `Platform.operatingSystem`, `defaultTargetPlatform` | `platform_adapter*.dart` or a `platform_adapter/` folder |
| MC-10 | `PulseDot(` | `pulse_dot.dart`, `brand_mark.dart`, `quick_add_button.dart`, `assistant_page.dart`, `ai_action_card.dart` |
| MC-11 | `AppBadge(` | forbidden only in `chip`, `list_row`, `page_header`, `bottom_nav`, `summary_card` (`.dart`, optional `app_` prefix) |
| MC-13 | `EdgeInsets.only(left/right:`, `EdgeInsets.fromLTRB(`, `Positioned(left/right:`, `BorderRadius.only(topLeft…:`, `BorderRadius.horizontal(left/right:` (top-level arguments) | `numeric_cell.dart` |
| MC-14 | U+2066, U+2068, U+2069, U+200E, U+200F in strings, raw or as `\u` escapes | `bidi_text.dart`, `numeric_cell.dart`, `*formatter.dart` |
| MC-15 | `TextAlign.left/right`, `Alignment.centerLeft/Right` | same as MC-14 |
| MC-16 | `Bidi.detectRtlDirectionality`, `estimateDirectionOfText`, `isRtlLanguage`, `TextDirection.values.byName(` | nowhere |
| MC-17 | U+0600–U+06FF, U+FB50–U+FDFF, U+FE70–U+FEFF in strings, raw or as `\u` escapes; and (SE-15) an `import`/`export` whose URI reaches `lib/fixtures/` (`package:bluehesab_mini/fixtures/…` or a relative URI) in a file outside `lib/fixtures/` and `lib/style_guide/` | `style_guide/` folders, `copy_catalog.g.dart`, exactly `lib/fixtures/` (SE-15, anchored at `lib/`) |
| VR-03 | a comment `ui_check: ignore/disable/off/skip/allow/exempt …`, or `ignore/disable/nolint/noqa/exempt … MC-nn/VT-nn` | nowhere |

File names for files that do not exist yet are the narrowest reading of the column; each list is one constant in `src/rules_stage.dart`, changed only with Agent 1 approval (VR-03).

Not covered (printed as `UNCOVERED`; `--profile=full` fails, MC-23): MC-04, MC-12 (component files and golden review), MC-18, MC-19 (lint rows: need the static money type and `package:analyzer`, no audit row yet), MC-20 (no chart library, ADR-UI-006), MC-21 (copy catalog), MC-22 (Style Guide). MC-02 is in the `tokens` stage.

Known result on `main`: after SE-14 (ESC-003 → ADVISOR_REPLY-003) amended the MC-01 and MC-08 "allowed in" cells, `rules` is clean on `lib/` (the tool test asserts it, exit 0), so the stage can become a blocking CI step (VR-02; Builder-Platform, ADVISOR_REPLY-003 Action 4).

Fixtures (MC-23): `fixtures/<id>.bad.dart.txt` and `<id>.good.dart.txt` per covered row; the first line `// fixture-path: lib/…` is the path the rule sees (`.txt`, so `flutter analyze` skips them).

## What the `copy` stage checks (T-050)
Source `design/copy/copy_fa.json` (one KN-01 key per «…» text, KN-02 Latin parameter names, `meta.families` = families covered; v0: `HMX`, `FMX` (T-054, SE-19), `NVX` (T-112, SE-25); KN-02 `date` ← `{تاریخ}`). Generated `lib/design/copy/copy_catalog.g.dart`: class `CopyFa`, a `static const String` per key or a `static String` function with `required String` KN-02 parameters; identifier = lowerCamelCase of the key by `camel()` of `src/generator.dart` (KN-01 mapping, `docs/design/SPEC_ERRATA.md` SE-18; ADVISOR_REPLY-011).

| Rule | Check |
|---|---|
| KN-01 | key `<family>.<NN>[.<suffix>]`; family listed; a key without suffix only for a one-text row; every key (checked before the format) gives a valid lowerCamelCase Dart identifier, not a reserved word, and no two keys give the same one (SE-18) |
| KN-02 | every `{p}` is one of `title, name, amount, from, to, time, month, n, m` |
| TN-12 الف | the text, parameters mapped to their Persian names, is one «…» text of the last cell of its row in `09-tone-and-copy.md` |
| TN-12 ب (subset) | no «!», «...», Arabic ي/ك, Latin or Arabic-Indic digits, space before ، ؛ ؟ . !, emoji, WR-01 sample words without ZWNJ |
| MC-21 (partial) | every «…» text of a listed family's row has a key; the generated file equals a fresh generation |
| ND-03 (T-107) | destination titles `nav.<id>.title` / `nav.<id>.short` (KN-01): `<id>` is a row of table 5-1, read only under `### ۵-۱` of `05-navigation-home-modules.md` (not the SB-02 group table); the text equals that row's «عنوان کامل» / «عنوان کوتاه» cell; a short title has at most 9 characters, ZWNJ not counted; no parameter; TN-12 ب applies; every 5-1 row has both keys (reported as MC-21) |

Not yet: key and row consumers (MC-21 rest; first consumer is the Home page), TN-12 پ/ت/ج/چ, other languages (KN-05). The stage runs through `test/tool/ui_check_copy_test.dart` in `flutter test`; the `all` command and the VR-05 report do not include it, so MC-21 stays `UNCOVERED` there.

## Files
- `ui_check.dart` — command line.
- `src/tokens_stage.dart` — the stage as a pure function over bytes (tests feed broken fixtures).
- `src/token_registry.dart` — table A-2-a and the contrast groups; `test/tool/ui_check_spec_sync_test.dart` keeps it equal to the spec.
- `src/generator.dart` — the generator of `design_tokens.g.dart`.
- `src/manifest.dart` — manifest and catalogues (table 7-0, table 5-1, QT-01).
- `src/copy_stage.dart` — the `copy` stage and the generator of `copy_catalog.g.dart` (T-050).
- `src/contrast.dart`, `src/sha256.dart` — WCAG ratio and SHA-256 (no dependency, CB-9).
- `src/rules_stage.dart`, `src/dart_lexer.dart` — the `rules` stage and its lexer (T-016).
- `src/report.dart` — the VR-05 report (T-038).
- `fixtures/` — broken and sound sample per covered MC row (MC-23).

## Tests (VR-07)
`flutter test test/tool/` — broken fixtures are made in the test from the real token file, one change each, and must fail with their rule ID; the sound file must pass. `test/tool/ui_check_rules_test.dart` does the same for every file in `fixtures/` and tests the lexer.

## Not yet here
The uncovered MC rows above, goldens, module matrix and the golden/device sections of the VR-05 report arrive with later tasks.

Tokens 2.0 (T-012, ADR-UI-011): `design/tokens/design_tokens.json` holds four themes (`color.ivory`, `color.plum`, `color.clay`, `color.glow`). `make_tokens_v2.py` is the record of how the v1.1 file became v2.0 (approved values from `design/brand/themes-v3-candidate.json`, on-background roles from `design/brand/themes-v2.json`); it refuses any input that is not v1.1. After v2.0, a token change is an ADR edit of the JSON followed by `dart run tool/ui_check/ui_check.dart gen`.
