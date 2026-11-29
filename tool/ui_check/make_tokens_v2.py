#!/usr/bin/env python3
"""Write design/tokens/design_tokens.json v2.0 (T-012; ADVISOR_REPLY-002 Action 5).

Inputs (read only):
- design/tokens/design_tokens.json as committed before v2 (v1.1): every
  non-colour section (spacing, type, motion, ...) is carried over unchanged;
  the elevation geometry and opacities of its light/dark shadows are reused
  per theme mode.
- design/brand/themes-v3-candidate.json: the derived roles per theme, with
  the 28 owner values approved as proposed on 2026-11-16
  (docs/architecture/DECISIONS.md, ESC-002 Action 4).
- design/brand/themes-v2.json: on_bg_text / on_bg_text2 per theme
  (ADR-UI-011 "Consequences"; SE-13 Clay exception).

The file is written in the AX-02 layout (UTF-8, LF, two-space indent, scalar
arrays on one line, one final LF) with meta.checksum = sha256 of the file
with an empty checksum. Run once from the repo root against the v1.1 file;
afterwards the v2.0 file is the source and this script is the record of how
it was made:
    python3 tool/ui_check/make_tokens_v2.py <v1.1 token file>
"""
import hashlib
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "design/tokens/design_tokens.json"
CAND = json.loads((ROOT / "design/brand/themes-v3-candidate.json").read_text("utf-8"))
V2 = json.loads((ROOT / "design/brand/themes-v2.json").read_text("utf-8"))

THEMES = ["ivory", "plum", "clay", "glow"]
FILLS = ["primary", "accent-health", "accent-tasks", "accent-car",
         "success", "warning", "danger", "info"]
NEUTRALS = ["background", "surface", "surface-raised", "border", "border-strong",
            "text-primary", "text-secondary", "text-disabled", "primary-text",
            "on-background-text", "on-background-text-secondary", "on-fill",
            "ring-track", "focus-ring", "inverse-surface", "inverse-text", "scrim"]
NAMES = NEUTRALS + [n for f in FILLS for n in (f, f + "-hover", f + "-pressed")] \
    + [f + "-subtle" for f in FILLS]
DARK_LUM = 0.18
NO_BG_TEXT = {"clay"}


def lin(x):
    s = x / 255
    return s / 12.92 if s <= 0.04045 else ((s + 0.055) / 1.055) ** 2.4


def lum(h):
    v = int(h[1:], 16)
    return 0.2126 * lin(v >> 16 & 255) + 0.7152 * lin(v >> 8 & 255) + 0.0722 * lin(v & 255)


def cr(a, b):
    la, lb = lum(a), lum(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def r2(x):  # Dart (x * 100).round() / 100 for x >= 0
    return math.floor(x * 100 + 0.5) / 100


def text_fg(f):
    return "primary-text" if f == "primary" else f


TS = "text-surfaces"
SEM = FILLS[4:]
ACC = FILLS[:4]
# (group id, threshold, [(mode, fg, bg, set threshold or None, row-2-8)])
GROUPS = [
    ("VTG-01", 4.5, [("product", ["text-primary"], TS, None, True),
                     ("product", ["text-secondary"], TS, None, True),
                     ("product", ["on-background-text"], ["background"], None, False),
                     ("product", ["on-background-text-secondary"], ["background"], 3, False)]),
    ("VTG-02", 4.5, [("product", [text_fg(f) for f in FILLS], TS, None, True)]),
    ("VTG-03", 4.5, [("product", ["on-fill"], [f + s for f in FILLS for s in ("", "-hover", "-pressed")], None, True)]),
    ("VTG-04", 4.5, [("zip", [text_fg(f) for f in FILLS], [f + "-subtle" for f in FILLS], None, True),
                     ("product", ["text-primary"], [f + "-subtle" for f in FILLS], None, False)]),
    ("VTG-05", 4.5, [("product", ["inverse-text"], ["inverse-surface"], None, False)]),
    ("VTG-06", 3, [("product", ["border-strong"], TS, None, True)]),
    ("VTG-07", 3, [("product", ACC, ["ring-track"], None, True)]),
    ("VTG-08", 3, [("product", FILLS, TS, None, True)]),
    ("VTG-09", 3, [("product", ["focus-ring"], TS, None, True)]),
    ("VTG-10", 3.3, [("product", ["primary", "text-secondary", "border-strong"], ["surface"], None, False)]),
]


def surfaces(t):
    return ["surface", "surface-raised"] if t in NO_BG_TEXT else ["background", "surface", "surface-raised"]


def pairs(mode, fg, bg, t):
    b = surfaces(t) if bg == TS else bg
    return [(x, y) for x in fg for y in b] if mode == "product" else list(zip(fg, b))


def fmt(v, ind=0):
    pad = "  " * ind
    if isinstance(v, dict):
        if not v:
            return "{}"
        items = [f'{pad}  {json.dumps(k, ensure_ascii=False)}: {fmt(x, ind + 1)}' for k, x in v.items()]
        return "{\n" + ",\n".join(items) + "\n" + pad + "}"
    if isinstance(v, list):
        if any(isinstance(x, (dict, list)) for x in v):
            return "[\n" + ",\n".join(pad + "  " + fmt(x, ind + 1) for x in v) + "\n" + pad + "]"
        return "[" + ", ".join(fmt(x) for x in v) + "]"
    return json.dumps(v, ensure_ascii=False)


def dump(doc):
    return fmt(doc) + "\n"


def with_checksum(doc):
    doc["meta"]["checksum"] = ""
    blank = dump(doc)
    doc["meta"]["checksum"] = hashlib.sha256(blank.encode("utf-8")).hexdigest()
    return dump(doc)


def build(v1):
    color = {}
    for t in THEMES:
        d = dict(CAND["themes"][t]["derived"])
        d["on-background-text"] = V2["themes"][t]["on_bg_text"]
        d["on-background-text-secondary"] = V2["themes"][t]["on_bg_text2"]
        assert set(d) == set(NAMES), (t, set(d) ^ set(NAMES))
        color[t] = {n: d[n] for n in NAMES}
    dark = {t: lum(color[t]["surface"]) < DARK_LUM for t in THEMES}
    for t in THEMES:
        assert dark[t] == (CAND["themes"][t]["mode"] == "dark"), t
    elevation = {}
    for k, lv in v1["elevation"].items():
        if lv is None:
            elevation[k] = None
            continue
        elevation[k] = {}
        for t in THEMES:
            s = dict(lv["dark" if dark[t] else "light"])
            s["color"] = "#000000" if dark[t] else color[t]["text-primary"]
            elevation[k][t] = s
    groups = []
    totals = {t: 0 for t in THEMES}
    for gid, th, sets in GROUPS:
        out = []
        for mode, fg, bg, sth, row in sets:
            s = {"mode": mode, "fg": fg, "bg": bg}
            if sth is not None:
                s["threshold"] = sth
            cnt, mn = {}, {}
            for t in THEMES:
                ps = pairs(mode, fg, bg, t)
                rs = [cr(color[t][a], color[t][b]) for a, b in ps]
                lim = sth if sth is not None else th
                bad = [f"{a}/{b}" for (a, b), x in zip(ps, rs) if x < lim]
                assert not bad, (gid, t, bad)
                cnt[t], mn[t] = len(ps), r2(min(rs))
                if gid != "VTG-10":
                    totals[t] += len(ps)
            s["count"], s["min"], s["row-2-8"] = cnt, mn, row
            out.append(s)
        groups.append({"id": gid, "threshold": th, "sets": out})
    doc = {}
    for k, v in v1.items():
        if k == "meta":
            doc[k] = {"name": v["name"], "tokens-version": "2.0", "format-version": 2, "checksum": ""}
        elif k == "color":
            doc[k] = color
        elif k == "elevation":
            doc[k] = elevation
        elif k == "contrast":
            doc[k] = {"surfaces": {t: surfaces(t) for t in THEMES}, "groups": groups}
        else:
            doc[k] = v
    return doc, totals


def main():
    src = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    raw = src.read_text("utf-8")
    v1 = json.loads(raw)
    # The writer reproduces the v1.1 file byte for byte before it is trusted.
    assert dump(json.loads(raw)) == raw, "formatter does not reproduce the input file"
    assert v1["meta"]["tokens-version"] == "1.1", "input must be the v1.1 token file"
    doc, totals = build(v1)
    text = with_checksum(doc)
    OUT.write_text(text, "utf-8", newline="\n")
    print(f"tokens 2.0 checksum {doc['meta']['checksum']}")
    for t in THEMES:
        print(f"{t}: VTG-01..09 {totals[t]} pairs, 0 failing")


if __name__ == "__main__":
    main()
