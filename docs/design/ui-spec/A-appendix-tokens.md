<!-- split from UI spec · lines 4428-4971 -->

## پیوست الف. design\_tokens.json (متن کامل و sha256)

**وضعیت:** پیشنهاد (Proposed) و ذیل `ADR-UI-001`. مالک این پیوست Agent 1 است؛ Agent 2 تا 5 مقدارها را فقط از `design_tokens.g.dart` می‌خوانند (TK-01). پیوست مقدار تازه‌ای نمی‌سازد: همه‌ی مقدارها از جدول‌های ۲-۲ تا ۲-۵، ۳-۱ و ۴-۲ برداشته شده‌اند، جز `tooltip-delay` = ۵۰۰ که TP-04 ثبت کرده است.

این پیوست شامل الف-۱ قواعد پیوست، الف-۲ فهرست نام توکن‌ها، الف-۳ متن کامل فایل، الف-۴ جفت‌های کنتراست و الف-۵ آزمون است. شناسه‌های AX برای قواعد و AXT برای ردیف‌های فهرست نام‌هاست.

### الف-۱ قواعد پیوست

- **AX-01 (منبع و برابری):** متن کامل فایل در الف-۳ است و همان `design_tokens.json` مخزن است؛ مخزن و پیوست باید بایت‌به‌بایت برابر باشند. اختلاف خطای VT-01 است و هر دو در یک درخواست ادغام تغییر می‌کنند.
- **AX-02 (قالب مرجع و checksum):** قالب فایل: UTF-8 بدون BOM، پایان خط LF، تورفتگی دو فاصله، کلیدها به ترتیب الف-۳، آرایه‌ی عددها یا رشته‌ها در یک خط و یک LF در پایان فایل (بلوک الف-۳ بدون این LF پایانی نمایش داده می‌شود). `meta.checksum` برابر sha256 بایت‌های فایل است وقتی مقدار `checksum` رشته‌ی تهی `""` باشد (VT-01 گام ۳). مقدار مرجع: `a32170710def5fb1a4c676167b1d022520f1167b3eb6c5982efe0aef243c1556`. این همان «sha256» ۲-۱ است؛ sha256 فایلِ دارای `checksum` پرشده مرجع نیست.
- **AX-03 (نام‌ها):** الف-۲ نام همه‌ی توکن‌ها را فهرست می‌کند و VT-01 گام ۱ نام‌های فایل را با آن می‌سنجد؛ نام بی‌ثبت و نام ثبت‌شده‌ی غایب هر دو خطاست. نام یا مقدار تازه فقط با TK-09 و AGX-04 اضافه می‌شود.
- **AX-04 (آنچه تازه است):** تنها مقدار تازه `motion.timing.tooltip-delay` = ۵۰۰ است (TP-04). این نام‌ها برای مقدارهای موجود در ۲-۲ تا ۲-۶ و ۴-۲ تازه‌اند و مقدار تازه نیستند (نام تازه؛ تأیید Agent 1): `sidebar-width-collapsed` (۷۲) و `sidebar-width-open` (۲۶۴)، کلیدهای `state-opacity` و `scrim-opacity`، کلیدهای `layout` برای مقدارهای جدول چیدمان ۲-۵، `alias.accent-finance*` و ساختار `contrast` (AX-05). `font-family-fa` و `font-family-latin` تا پذیرش ADR-UI-003 همان `system` می‌مانند (AD-07 ت).
- **AX-05 (ساختار contrast):** `contrast.surfaces` سطح‌های متن هر تم را می‌دهد (`background`، `surface`، `surface-raised`؛ در سفال فقط `surface` و `surface-raised`، SE-13) و `contrast.groups` گروه‌های VTG-01 تا VTG-10 را می‌آورد. هر مجموعه (`sets`) این کلیدها را دارد: `mode` برابر `product` (هر عضو `fg` با هر عضو `bg`) یا `zip` (عضو n‌ام `fg` با عضو n‌ام `bg`)، `bg` به‌صورت فهرست نام یا رشته‌ی `text-surfaces` (سطح‌های متن همان تم؛ فقط با `product`)، `threshold` اختیاری (فقط پایین‌تر از آستانه‌ی گروه، برای متن درشت)، `count` و `min` برای هر تم (گرد تا دو رقم) و `row-2-8` که می‌گوید مجموعه ردیفی از ۲-۸ است. VT-02 جفت‌ها را از همین‌جا می‌سازد و VT-03 `count` و `min` را با محاسبه‌ی خودش می‌سنجد (نسخه‌ی ۲٫۰، ADR-UI-011، T-012).
- **AX-07 (تغییر):** هر تغییر فایل فقط با ADR، TK-09 و AGX-04 یا AGX-05 است. در همان درخواست ادغام فایل مخزن، الف-۳، مقدار checksum در AX-02، جدول‌های ۲-۲ تا ۲-۸، ۳-۱ و ۴-۲ و `design_tokens.g.dart` با هم عوض می‌شوند؛ سپس golden‌ها بازتولید می‌شوند (VR-04، GM-06) و GTX-01 باز می‌شود (GT-07).

### الف-۲ فهرست نام توکن‌ها

جدول الف-۲-الف: نام‌های ثبت‌شده در `design_tokens.json` (VT-01 گام ۱)

| شناسه | بخش فایل | نام‌ها | شمار |
| --- | --- | --- | --- |
| AXT-01 | `meta` | `name`، `tokens-version`، `format-version`، `checksum` | ۴ |
| AXT-02 | `color.ivory`، `color.plum`، `color.clay` و `color.glow` (خنثی و متن؛ چهار تم ADR-UI-011) | `background`، `surface`، `surface-raised`، `border`، `border-strong`، `text-primary`، `text-secondary`، `text-disabled`، `primary-text`، `on-background-text`، `on-background-text-secondary`، `on-fill`، `ring-track`، `focus-ring`، `inverse-surface`، `inverse-text`، `scrim` | ۱۷ در هر تم |
| AXT-03 | `color.<تم>` (پرکننده) | `primary`، `accent-health`، `accent-tasks`، `accent-car`، `success`، `warning`، `danger`، `info`؛ برای هر کدام خود نام و پسوندهای `-hover`، `-pressed` و `-subtle` | ۳۲ در هر تم |
| AXT-04 | `alias` | `accent-finance`، `accent-finance-hover`، `accent-finance-pressed`، `accent-finance-subtle` | ۴ |
| AXT-05 | `scrim-opacity` و `state-opacity` | `light`، `dark`؛ `hover-layer`، `pressed-layer`، `disabled-content`، `disabled-surface` | ۶ |
| AXT-06 | `elevation` | `elev-0`، `elev-1`، `elev-2` | ۳ |
| AXT-07 | `typography` | `font-family-fa`، `font-family-latin`، `weights`، `letter-spacing`، و در `scale`: `caption`، `body-sm`، `body`، `label`، `title-sm`، `title`، `heading`، `display` | ۱۲ |
| AXT-08 | `space` | `space-1`، `space-2`، `space-3`، `space-4`، `space-6`، `space-8`، `space-12` | ۷ |
| AXT-09 | `radius` | `radius-sm`، `radius-md`، `radius-lg`، `radius-xl`، `radius-full` | ۵ |
| AXT-10 | `size` | `touch-min`، `control-sm`، `control-md`، `control-lg`، `icon-sm`، `icon-md`، `icon-lg`، `dot-sm`، `dot-md`، `dot-lg`، `avatar-sm`، `avatar-md`، `fab`، `bottom-nav-height`، `topbar-height`، `side-panel-width`، `reading-max-width`، `ring-diameter`، `ring-stroke`، `ring-gap`، `state-icon`، `content-max`، `sidebar-width-collapsed`، `sidebar-width-open` | ۲۴ |
| AXT-11 | `layout` | `compact`، `medium`، `expanded`، `large`؛ در هر کدام `min-width`، `max-width`، `page-padding`، `card-padding`، `card-gap`، `section-gap` | ۴ کلاس × ۶ کلید |
| AXT-12 | `motion` | `duration`: `instant`، `micro`، `exit`، `base`، `enter`، `max`، `ring-stagger`، `spinner-loop`، `skeleton-loop`، `breathe-loop`؛ `timing`: `skeleton-delay`، `toast-visible`، `toast-undo-visible`، `tooltip-delay`؛ `curve`: `standard`، `decelerate`، `accelerate` | ۱۷ |
| AXT-13 | `contrast` | `surfaces` و `groups` با شناسه‌های VTG-01 تا VTG-10 | ۱۰ گروه |

### الف-۳ متن کامل فایل

```json
{
  "meta": {
    "name": "BlueHesab Mini design tokens",
    "tokens-version": "2.0",
    "format-version": 2,
    "checksum": "a32170710def5fb1a4c676167b1d022520f1167b3eb6c5982efe0aef243c1556"
  },
  "color": {
    "ivory": {
      "background": "#F3EBD6",
      "surface": "#FBF6EA",
      "surface-raised": "#ECE2CA",
      "border": "#DCD1B6",
      "border-strong": "#888170",
      "text-primary": "#0E0B05",
      "text-secondary": "#5A5547",
      "text-disabled": "#9A9588",
      "primary-text": "#0E0B05",
      "on-background-text": "#0E0B05",
      "on-background-text-secondary": "#5A5547",
      "on-fill": "#FBF6EA",
      "ring-track": "#DCD1B6",
      "focus-ring": "#0E0B05",
      "inverse-surface": "#0E0B05",
      "inverse-text": "#FBF6EA",
      "scrim": "#0E0B05",
      "primary": "#0E0B05",
      "primary-hover": "#211E17",
      "primary-pressed": "#2A2720",
      "accent-health": "#00716D",
      "accent-health-hover": "#016965",
      "accent-health-pressed": "#026561",
      "accent-tasks": "#6E53B6",
      "accent-tasks-hover": "#664DA8",
      "accent-tasks-pressed": "#624AA1",
      "accent-car": "#9B418B",
      "accent-car-hover": "#903D80",
      "accent-car-pressed": "#8A3B7B",
      "success": "#137437",
      "success-hover": "#136C33",
      "success-pressed": "#126731",
      "warning": "#A44C08",
      "warning-hover": "#984708",
      "warning-pressed": "#924408",
      "danger": "#B91C1C",
      "danger-hover": "#AB1B1A",
      "danger-pressed": "#A41A19",
      "info": "#0369A1",
      "info-hover": "#046195",
      "info-pressed": "#045E8E",
      "primary-subtle": "#E8E3D8",
      "accent-health-subtle": "#E7EBE0",
      "accent-tasks-subtle": "#F0E9E6",
      "accent-car-subtle": "#F3E8E2",
      "success-subtle": "#E8ECDC",
      "warning-subtle": "#F4E8D8",
      "danger-subtle": "#F6E5DA",
      "info-subtle": "#E7EBE4"
    },
    "plum": {
      "background": "#140512",
      "surface": "#21101C",
      "surface-raised": "#2E1826",
      "border": "#3C2433",
      "border-strong": "#7F6A6C",
      "text-primary": "#F3E2D5",
      "text-secondary": "#C2AFA4",
      "text-disabled": "#826F6E",
      "primary-text": "#D08A62",
      "on-background-text": "#F3E2D5",
      "on-background-text-secondary": "#C2AFA4",
      "on-fill": "#140512",
      "ring-track": "#3C2433",
      "focus-ring": "#D08A62",
      "inverse-surface": "#F3E2D5",
      "inverse-text": "#21101C",
      "scrim": "#000000",
      "primary": "#D08A62",
      "primary-hover": "#D3916B",
      "primary-pressed": "#D49570",
      "accent-health": "#0DCBC3",
      "accent-health-hover": "#1FCDC4",
      "accent-health-pressed": "#29CEC5",
      "accent-tasks": "#B4A1FC",
      "accent-tasks-hover": "#B9A6F9",
      "accent-tasks-pressed": "#BCA9F7",
      "accent-car": "#E490D2",
      "accent-car-hover": "#E597D2",
      "accent-car-pressed": "#E69AD2",
      "success": "#4ADE80",
      "success-hover": "#58DE87",
      "success-pressed": "#5EDE8A",
      "warning": "#FBBF24",
      "warning-hover": "#FAC232",
      "warning-pressed": "#FAC339",
      "danger": "#F87171",
      "danger-hover": "#F87A79",
      "danger-pressed": "#F77F7D",
      "info": "#38BDF8",
      "info-hover": "#47C0F5",
      "info-pressed": "#4EC1F4",
      "primary-subtle": "#3D2427",
      "accent-health-subtle": "#1E2E37",
      "accent-tasks-subtle": "#392740",
      "accent-car-subtle": "#402439",
      "success-subtle": "#28312C",
      "warning-subtle": "#442C1D",
      "danger-subtle": "#43202A",
      "info-subtle": "#252C3F"
    },
    "clay": {
      "background": "#93594F",
      "surface": "#F6E8DD",
      "surface-raised": "#EBD3C4",
      "border": "#DEC0B0",
      "border-strong": "#937268",
      "text-primary": "#2A1511",
      "text-secondary": "#74463D",
      "text-disabled": "#A8877D",
      "primary-text": "#9F4029",
      "on-background-text": "#FFF1E8",
      "on-background-text-secondary": "#F3D3C6",
      "on-fill": "#FFF4EC",
      "ring-track": "#DEC0B0",
      "focus-ring": "#B4492F",
      "inverse-surface": "#2A1511",
      "inverse-text": "#F6E8DD",
      "scrim": "#2A1511",
      "primary": "#B4492F",
      "primary-hover": "#A9452D",
      "primary-pressed": "#A3432B",
      "accent-health": "#006A66",
      "accent-health-hover": "#03635F",
      "accent-health-pressed": "#05605C",
      "accent-tasks": "#674EAB",
      "accent-tasks-hover": "#62499F",
      "accent-tasks-pressed": "#604799",
      "accent-car": "#923D83",
      "accent-car-hover": "#8A3A7A",
      "accent-car-pressed": "#863875",
      "success": "#126C34",
      "success-hover": "#146531",
      "success-pressed": "#156230",
      "warning": "#984608",
      "warning-hover": "#8F4209",
      "warning-pressed": "#8B4009",
      "danger": "#B91C1C",
      "danger-hover": "#AE1B1B",
      "danger-pressed": "#A81B1B",
      "info": "#036398",
      "info-hover": "#065D8D",
      "info-pressed": "#085A88",
      "primary-subtle": "#F1DBCF",
      "accent-health-subtle": "#E2DED3",
      "accent-tasks-subtle": "#EBDCD9",
      "accent-car-subtle": "#EEDAD6",
      "success-subtle": "#E4DECF",
      "warning-subtle": "#EEDBCC",
      "danger-subtle": "#F1D8CE",
      "info-subtle": "#E3DDD7"
    },
    "glow": {
      "background": "#02080B",
      "surface": "#071A20",
      "surface-raised": "#0B2830",
      "border": "#123840",
      "border-strong": "#50787F",
      "text-primary": "#E4F7F6",
      "text-secondary": "#8DB8BD",
      "text-disabled": "#57797E",
      "primary-text": "#46D2D7",
      "on-background-text": "#E4F7F6",
      "on-background-text-secondary": "#8DB8BD",
      "on-fill": "#02080B",
      "ring-track": "#123840",
      "focus-ring": "#46D2D7",
      "inverse-surface": "#E4F7F6",
      "inverse-text": "#071A20",
      "scrim": "#000000",
      "primary": "#46D2D7",
      "primary-hover": "#53D5D9",
      "primary-pressed": "#59D6DB",
      "accent-health": "#0DCBC3",
      "accent-health-hover": "#1ECFC7",
      "accent-health-pressed": "#27D0C9",
      "accent-tasks": "#B4A1FC",
      "accent-tasks-hover": "#B8A8FC",
      "accent-tasks-pressed": "#BAABFB",
      "accent-car": "#E490D2",
      "accent-car-hover": "#E498D5",
      "accent-car-pressed": "#E49CD6",
      "success": "#4ADE80",
      "success-hover": "#56E089",
      "success-pressed": "#5CE18E",
      "warning": "#FBBF24",
      "warning-hover": "#F9C335",
      "warning-pressed": "#F8C63D",
      "danger": "#F87171",
      "danger-hover": "#F67C7C",
      "danger-pressed": "#F68181",
      "info": "#38BDF8",
      "info-hover": "#46C2F8",
      "info-pressed": "#4DC4F8",
      "primary-subtle": "#11373D",
      "accent-health-subtle": "#08363A",
      "accent-tasks-subtle": "#233043",
      "accent-car-subtle": "#2A2D3C",
      "success-subtle": "#12392F",
      "warning-subtle": "#2E3421",
      "danger-subtle": "#2E282D",
      "info-subtle": "#0F3443"
    }
  },
  "alias": {
    "accent-finance": "primary",
    "accent-finance-hover": "primary-hover",
    "accent-finance-pressed": "primary-pressed",
    "accent-finance-subtle": "primary-subtle"
  },
  "scrim-opacity": {
    "light": 0.4,
    "dark": 0.6
  },
  "state-opacity": {
    "hover-layer": 0.08,
    "pressed-layer": 0.12,
    "disabled-content": 0.38,
    "disabled-surface": 0.12
  },
  "elevation": {
    "elev-0": null,
    "elev-1": {
      "ivory": {
        "x": 0,
        "y": 4,
        "blur": 16,
        "color": "#0E0B05",
        "opacity": 0.08
      },
      "plum": {
        "x": 0,
        "y": 4,
        "blur": 16,
        "color": "#000000",
        "opacity": 0.4
      },
      "clay": {
        "x": 0,
        "y": 4,
        "blur": 16,
        "color": "#2A1511",
        "opacity": 0.08
      },
      "glow": {
        "x": 0,
        "y": 4,
        "blur": 16,
        "color": "#000000",
        "opacity": 0.4
      }
    },
    "elev-2": {
      "ivory": {
        "x": 0,
        "y": 8,
        "blur": 24,
        "color": "#0E0B05",
        "opacity": 0.12
      },
      "plum": {
        "x": 0,
        "y": 8,
        "blur": 24,
        "color": "#000000",
        "opacity": 0.5
      },
      "clay": {
        "x": 0,
        "y": 8,
        "blur": 24,
        "color": "#2A1511",
        "opacity": 0.12
      },
      "glow": {
        "x": 0,
        "y": 8,
        "blur": 24,
        "color": "#000000",
        "opacity": 0.5
      }
    }
  },
  "typography": {
    "font-family-fa": "system",
    "font-family-latin": "system",
    "weights": [400, 500, 600, 700],
    "letter-spacing": 0,
    "scale": {
      "caption": {
        "size": 12,
        "weight": 400,
        "line": 20
      },
      "body-sm": {
        "size": 14,
        "weight": 400,
        "line": 24
      },
      "body": {
        "size": 16,
        "weight": 400,
        "line": 28
      },
      "label": {
        "size": 14,
        "weight": 500,
        "line": 22
      },
      "title-sm": {
        "size": 20,
        "weight": 600,
        "line": 30
      },
      "title": {
        "size": 24,
        "weight": 600,
        "line": 34
      },
      "heading": {
        "size": 32,
        "weight": 700,
        "line": 44
      },
      "display": {
        "size": 44,
        "weight": 700,
        "line": 58
      }
    }
  },
  "space": {
    "space-1": 4,
    "space-2": 8,
    "space-3": 12,
    "space-4": 16,
    "space-6": 24,
    "space-8": 32,
    "space-12": 48
  },
  "radius": {
    "radius-sm": 6,
    "radius-md": 8,
    "radius-lg": 12,
    "radius-xl": 16,
    "radius-full": 9999
  },
  "size": {
    "touch-min": 44,
    "control-sm": 36,
    "control-md": 44,
    "control-lg": 48,
    "icon-sm": 16,
    "icon-md": 20,
    "icon-lg": 24,
    "dot-sm": 6,
    "dot-md": 8,
    "dot-lg": 12,
    "avatar-sm": 32,
    "avatar-md": 40,
    "fab": 56,
    "bottom-nav-height": 64,
    "topbar-height": 64,
    "side-panel-width": 420,
    "reading-max-width": 720,
    "ring-diameter": 184,
    "ring-stroke": 10,
    "ring-gap": 4,
    "state-icon": 48,
    "content-max": 1120,
    "sidebar-width-collapsed": 72,
    "sidebar-width-open": 264
  },
  "layout": {
    "compact": {
      "min-width": 0,
      "max-width": 599,
      "page-padding": 16,
      "card-padding": 16,
      "card-gap": 16,
      "section-gap": 24
    },
    "medium": {
      "min-width": 600,
      "max-width": 839,
      "page-padding": 24,
      "card-padding": 16,
      "card-gap": 16,
      "section-gap": 24
    },
    "expanded": {
      "min-width": 840,
      "max-width": 1199,
      "page-padding": 32,
      "card-padding": 24,
      "card-gap": 24,
      "section-gap": 32
    },
    "large": {
      "min-width": 1200,
      "max-width": null,
      "page-padding": 32,
      "card-padding": 24,
      "card-gap": 24,
      "section-gap": 32
    }
  },
  "motion": {
    "duration": {
      "instant": 0,
      "micro": 120,
      "exit": 200,
      "base": 240,
      "enter": 320,
      "max": 350,
      "ring-stagger": 60,
      "spinner-loop": 800,
      "skeleton-loop": 1200,
      "breathe-loop": 1600
    },
    "timing": {
      "skeleton-delay": 400,
      "toast-visible": 4000,
      "toast-undo-visible": 6000,
      "tooltip-delay": 500
    },
    "curve": {
      "standard": [0.2, 0, 0, 1],
      "decelerate": [0, 0, 0, 1],
      "accelerate": [0.3, 0, 1, 1]
    }
  },
  "contrast": {
    "surfaces": {
      "ivory": ["background", "surface", "surface-raised"],
      "plum": ["background", "surface", "surface-raised"],
      "clay": ["surface", "surface-raised"],
      "glow": ["background", "surface", "surface-raised"]
    },
    "groups": [
      {
        "id": "VTG-01",
        "threshold": 4.5,
        "sets": [
          {
            "mode": "product",
            "fg": ["text-primary"],
            "bg": "text-surfaces",
            "count": {
              "ivory": 3,
              "plum": 3,
              "clay": 2,
              "glow": 3
            },
            "min": {
              "ivory": 15.25,
              "plum": 13.06,
              "clay": 12.07,
              "glow": 13.92
            },
            "row-2-8": true
          },
          {
            "mode": "product",
            "fg": ["text-secondary"],
            "bg": "text-surfaces",
            "count": {
              "ivory": 3,
              "plum": 3,
              "clay": 2,
              "glow": 3
            },
            "min": {
              "ivory": 5.77,
              "plum": 7.81,
              "clay": 5.45,
              "glow": 7.15
            },
            "row-2-8": true
          },
          {
            "mode": "product",
            "fg": ["on-background-text"],
            "bg": ["background"],
            "count": {
              "ivory": 1,
              "plum": 1,
              "clay": 1,
              "glow": 1
            },
            "min": {
              "ivory": 16.53,
              "plum": 15.71,
              "clay": 5.02,
              "glow": 18.17
            },
            "row-2-8": false
          },
          {
            "mode": "product",
            "fg": ["on-background-text-secondary"],
            "bg": ["background"],
            "threshold": 3,
            "count": {
              "ivory": 1,
              "plum": 1,
              "clay": 1,
              "glow": 1
            },
            "min": {
              "ivory": 6.25,
              "plum": 9.4,
              "clay": 3.95,
              "glow": 9.33
            },
            "row-2-8": false
          }
        ]
      },
      {
        "id": "VTG-02",
        "threshold": 4.5,
        "sets": [
          {
            "mode": "product",
            "fg": ["primary-text", "accent-health", "accent-tasks", "accent-car", "success", "warning", "danger", "info"],
            "bg": "text-surfaces",
            "count": {
              "ivory": 24,
              "plum": 24,
              "clay": 16,
              "glow": 24
            },
            "min": {
              "ivory": 4.51,
              "plum": 5.88,
              "clay": 4.5,
              "glow": 5.58
            },
            "row-2-8": true
          }
        ]
      },
      {
        "id": "VTG-03",
        "threshold": 4.5,
        "sets": [
          {
            "mode": "product",
            "fg": ["on-fill"],
            "bg": ["primary", "primary-hover", "primary-pressed", "accent-health", "accent-health-hover", "accent-health-pressed", "accent-tasks", "accent-tasks-hover", "accent-tasks-pressed", "accent-car", "accent-car-hover", "accent-car-pressed", "success", "success-hover", "success-pressed", "warning", "warning-hover", "warning-pressed", "danger", "danger-hover", "danger-pressed", "info", "info-hover", "info-pressed"],
            "count": {
              "ivory": 24,
              "plum": 24,
              "clay": 24,
              "glow": 24
            },
            "min": {
              "ivory": 5.39,
              "plum": 7.07,
              "clay": 4.93,
              "glow": 7.28
            },
            "row-2-8": true
          }
        ]
      },
      {
        "id": "VTG-04",
        "threshold": 4.5,
        "sets": [
          {
            "mode": "zip",
            "fg": ["primary-text", "accent-health", "accent-tasks", "accent-car", "success", "warning", "danger", "info"],
            "bg": ["primary-subtle", "accent-health-subtle", "accent-tasks-subtle", "accent-car-subtle", "success-subtle", "warning-subtle", "danger-subtle", "info-subtle"],
            "count": {
              "ivory": 8,
              "plum": 8,
              "clay": 8,
              "glow": 8
            },
            "min": {
              "ivory": 4.81,
              "plum": 5.06,
              "clay": 4.76,
              "glow": 5.21
            },
            "row-2-8": true
          },
          {
            "mode": "product",
            "fg": ["text-primary"],
            "bg": ["primary-subtle", "accent-health-subtle", "accent-tasks-subtle", "accent-car-subtle", "success-subtle", "warning-subtle", "danger-subtle", "info-subtle"],
            "count": {
              "ivory": 8,
              "plum": 8,
              "clay": 8,
              "glow": 8
            },
            "min": {
              "ivory": 15.35,
              "plum": 10.25,
              "clay": 12.73,
              "glow": 11.46
            },
            "row-2-8": false
          }
        ]
      },
      {
        "id": "VTG-05",
        "threshold": 4.5,
        "sets": [
          {
            "mode": "product",
            "fg": ["inverse-text"],
            "bg": ["inverse-surface"],
            "count": {
              "ivory": 1,
              "plum": 1,
              "clay": 1,
              "glow": 1
            },
            "min": {
              "ivory": 18.22,
              "plum": 14.41,
              "clay": 14.42,
              "glow": 16.08
            },
            "row-2-8": false
          }
        ]
      },
      {
        "id": "VTG-06",
        "threshold": 3,
        "sets": [
          {
            "mode": "product",
            "fg": ["border-strong"],
            "bg": "text-surfaces",
            "count": {
              "ivory": 3,
              "plum": 3,
              "clay": 2,
              "glow": 3
            },
            "min": {
              "ivory": 3.01,
              "plum": 3.28,
              "clay": 3.02,
              "glow": 3.19
            },
            "row-2-8": true
          }
        ]
      },
      {
        "id": "VTG-07",
        "threshold": 3,
        "sets": [
          {
            "mode": "product",
            "fg": ["primary", "accent-health", "accent-tasks", "accent-car"],
            "bg": ["ring-track"],
            "count": {
              "ivory": 4,
              "plum": 4,
              "clay": 4,
              "glow": 4
            },
            "min": {
              "ivory": 3.86,
              "plum": 5.02,
              "clay": 3.12,
              "glow": 5.54
            },
            "row-2-8": true
          }
        ]
      },
      {
        "id": "VTG-08",
        "threshold": 3,
        "sets": [
          {
            "mode": "product",
            "fg": ["primary", "accent-health", "accent-tasks", "accent-car", "success", "warning", "danger", "info"],
            "bg": "text-surfaces",
            "count": {
              "ivory": 24,
              "plum": 24,
              "clay": 16,
              "glow": 24
            },
            "min": {
              "ivory": 4.51,
              "plum": 5.88,
              "clay": 3.72,
              "glow": 5.58
            },
            "row-2-8": true
          }
        ]
      },
      {
        "id": "VTG-09",
        "threshold": 3,
        "sets": [
          {
            "mode": "product",
            "fg": ["focus-ring"],
            "bg": "text-surfaces",
            "count": {
              "ivory": 3,
              "plum": 3,
              "clay": 2,
              "glow": 3
            },
            "min": {
              "ivory": 15.25,
              "plum": 5.88,
              "clay": 3.72,
              "glow": 8.42
            },
            "row-2-8": true
          }
        ]
      },
      {
        "id": "VTG-10",
        "threshold": 3.3,
        "sets": [
          {
            "mode": "product",
            "fg": ["primary", "text-secondary", "border-strong"],
            "bg": ["surface"],
            "count": {
              "ivory": 3,
              "plum": 3,
              "clay": 3,
              "glow": 3
            },
            "min": {
              "ivory": 3.59,
              "plum": 3.62,
              "clay": 3.61,
              "glow": 3.68
            },
            "row-2-8": false
          }
        ]
      }
    ]
  }
}
```

### الف-۴ جفت‌های کنتراست

جدول الف-۴-الف: مجموعه‌های `contrast.groups`، شمار جفت و کمینه‌ها (بازمحاسبه با روشنایی نسبی بدون گرد میانی؛ VT-02)

| گروه | مجموعه | جفت در هر تم (عاج/آلو/سفال/شب‌تاب) | کمینه عاج | کمینه آلو | کمینه سفال | کمینه شب‌تاب | ردیف ۲-۸ |
| --- | --- | --- | --- | --- | --- | --- | --- |
| VTG-01 | `text-primary` روی سطح‌های متن | ۳/۳/۲/۳ | ۱۵٫۲۵ | ۱۳٫۰۶ | ۱۲٫۰۷ | ۱۳٫۹۲ | بله |
| VTG-01 | `text-secondary` روی سطح‌های متن | ۳/۳/۲/۳ | ۵٫۷۷ | ۷٫۸۱ | ۵٫۴۵ | ۷٫۱۵ | بله |
| VTG-01 | `on-background-text` روی `background` | ۱/۱/۱/۱ | ۱۶٫۵۳ | ۱۵٫۷۱ | ۵٫۰۲ | ۱۸٫۱۷ | خیر |
| VTG-01 | `on-background-text-secondary` روی `background` (فقط متن درشت، آستانه‌ی ۳) | ۱/۱/۱/۱ | ۶٫۲۵ | ۹٫۴۰ | ۳٫۹۵ | ۹٫۳۳ | خیر |
| VTG-02 | `primary-text` و هفت رنگ پرکننده‌ی دیگر به‌عنوان متن روی سطح‌های متن | ۲۴/۲۴/۱۶/۲۴ | ۴٫۵۱ | ۵٫۸۸ | ۴٫۵۰ | ۵٫۵۸ | بله |
| VTG-03 | `on-fill` روی هشت رنگ پرکننده، hover و pressed | ۲۴/۲۴/۲۴/۲۴ | ۵٫۳۹ | ۷٫۰۷ | ۴٫۹۳ | ۷٫۲۸ | بله |
| VTG-04 | `primary-text` و هفت رنگ دیگر روی `*-subtle` همان رنگ | ۸/۸/۸/۸ | ۴٫۸۱ | ۵٫۰۶ | ۴٫۷۶ | ۵٫۲۱ | بله |
| VTG-04 | `text-primary` روی هشت `*-subtle` | ۸/۸/۸/۸ | ۱۵٫۳۵ | ۱۰٫۲۵ | ۱۲٫۷۳ | ۱۱٫۴۶ | خیر |
| VTG-05 | `inverse-text` روی `inverse-surface` | ۱/۱/۱/۱ | ۱۸٫۲۲ | ۱۴٫۴۱ | ۱۴٫۴۲ | ۱۶٫۰۸ | خیر |
| VTG-06 | `border-strong` روی سطح‌های متن | ۳/۳/۲/۳ | ۳٫۰۱ | ۳٫۲۸ | ۳٫۰۲ | ۳٫۱۹ | بله |
| VTG-07 | چهار رنگ کمان (`primary` و سه `accent-*`) روی `ring-track` | ۴/۴/۴/۴ | ۳٫۸۶ | ۵٫۰۲ | ۳٫۱۲ | ۵٫۵۴ | بله |
| VTG-08 | هشت رنگ پرکننده روی سطح‌های متن (مرز دکمه) | ۲۴/۲۴/۱۶/۲۴ | ۴٫۵۱ | ۵٫۸۸ | ۳٫۷۲ | ۵٫۵۸ | بله |
| VTG-09 | `focus-ring` روی سطح‌های متن | ۳/۳/۲/۳ | ۱۵٫۲۵ | ۵٫۸۸ | ۳٫۷۲ | ۸٫۴۲ | بله |
| VTG-10 | `primary`، `text-secondary` و `border-strong` روی `surface` (جدا گزارش می‌شود) | ۳/۳/۳/۳ | ۳٫۵۹ | ۳٫۶۲ | ۳٫۶۱ | ۳٫۶۸ | خیر |

- **AX-06 (شمار جفت‌ها):** کمینه‌ی هر ردیف این جدول برای هر تم با `min` همان مجموعه (تا دو رقم) برابر است. VTG-01 تا VTG-09 در عاج، آلو و شب‌تاب ۱۰۷ جفت و در سفال ۸۷ جفت دارند (سفال روی `background` فقط `on-background-text*` دارد، SE-13)، روی هم ۴۰۸ بررسی؛ VTG-10 جدا گزارش می‌شود (۱۲ بررسی). VT-03 شمار هر تم را از `contrast.groups` می‌خواند و مغایرتش با این شمارها را شکست گزارش می‌کند. شمار ۲۱۰ نسخه‌ی ۱٫۱ (دو تم روشن و تیره) دیگر به کار نمی‌رود.

### الف-۵ آزمون

- **AX-08 (آزمون):** مطابق CM-13 و VR-06: الف) مرحله‌ی ایستای `ui_check.dart tokens` (VT-01 تا VT-06) روی فایل مخزن سبز است؛ ب) فایل مخزن با الف-۳ برابر و `checksum` آن با AX-02 درست است؛ پ) نام‌های جدول الف-۲-الف و کلیدهای فایل برابرند؛ ت) هر مقدار فایل با جدول‌های ۲-۲ تا ۲-۵، ۳-۱ و ۴-۲ برابر است و تنها مقدار تازه `tooltip-delay` است (AX-04؛ در نسخه‌ی ۲٫۰ رنگ‌ها و سایه‌های ۲-۲ تا ۲-۴ هنوز مقدار ۱٫۱ را نشان می‌دهند و تا بستن SE-13 فایل برنده است)؛ ث) کمینه‌های جدول الف-۴-الف با `min` فایل برابرند (دو رقم). شمار هر تم در AX-06 با جمع شمار جفت‌های الف-۴-الف برابر است و هر مغایرتی شکست VT-03 است.
