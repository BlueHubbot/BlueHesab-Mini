// T-069: the value types and JSON codecs of the three theme settings
// (DATA_MODEL §6 "Theme keys"; ADR-UI-011 §1–§3; ESC-017 → ADVISOR_REPLY-017).
//
// Pure Dart: no Flutter import, no colour literal (MC-01, TK-02), no double.
// Colours are 24-bit RGB integers, the same form as T-012's contrast guard.

import 'setting_key.dart';

/// The four themes that ship (ADR-UI-011 §1).
enum NamedTheme { ivory, plum, clay, glow }

/// The stored `ui.theme` value: a named theme, the time-of-day schedule
/// (ADR-UI-011 §2) or the user's custom theme (ADR-UI-011 §3).
enum ThemeChoice { ivory, plum, clay, glow, auto, custom }

const int _minutesPerHour = 60;
const int _hoursPerDay = 24;

/// One entry of the automatic schedule: from [fromMinute] (minutes after
/// local midnight) the [theme] applies.
final class ThemeSlot {
  /// Creates a slot; [fromMinute] must be in 0 … 1439.
  ThemeSlot(this.fromMinute, this.theme) {
    if (fromMinute < 0 || fromMinute >= _minutesPerHour * _hoursPerDay) {
      throw ArgumentError.value(fromMinute, 'fromMinute', 'not a minute of the day');
    }
  }

  /// Minutes after local midnight.
  final int fromMinute;

  /// The theme from [fromMinute] until the next slot.
  final NamedTheme theme;

  /// `HH:mm`, two digits each (DATA_MODEL §6).
  String get fromText {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(fromMinute ~/ _minutesPerHour)}:'
        '${two(fromMinute % _minutesPerHour)}';
  }

  @override
  bool operator ==(Object other) =>
      other is ThemeSlot &&
      other.fromMinute == fromMinute &&
      other.theme == theme;

  @override
  int get hashCode => Object.hash(fromMinute, theme);

  @override
  String toString() => 'ThemeSlot($fromText ${theme.name})';
}

/// The `ui.themeSchedule` value: at least one slot, strictly increasing by
/// `from` (sorted and unique), named themes only (DATA_MODEL §6).
final class ThemeSchedule {
  ThemeSchedule._(this.slots);

  /// The validated schedule, or null when [slots] break a DATA_MODEL §6 rule.
  static ThemeSchedule? tryCreate(List<ThemeSlot> slots) {
    if (slots.isEmpty) {
      return null;
    }
    for (int i = 1; i < slots.length; i++) {
      if (slots[i].fromMinute <= slots[i - 1].fromMinute) {
        return null;
      }
    }
    return ThemeSchedule._(List<ThemeSlot>.unmodifiable(slots));
  }

  /// The default schedule (ADR-UI-011 §2): 06:00 ivory, 11:00 clay,
  /// 17:00 plum, 21:00 glow.
  static final ThemeSchedule defaults = ThemeSchedule._(List<ThemeSlot>.unmodifiable(
    <ThemeSlot>[
      ThemeSlot(6 * _minutesPerHour, NamedTheme.ivory),
      ThemeSlot(11 * _minutesPerHour, NamedTheme.clay),
      ThemeSlot(17 * _minutesPerHour, NamedTheme.plum),
      ThemeSlot(21 * _minutesPerHour, NamedTheme.glow),
    ],
  ));

  /// The slots, sorted by `from`.
  final List<ThemeSlot> slots;

  /// The theme at [minuteOfDay] (0 … 1439, local time): the last slot whose
  /// `from` is not after it. Before the first slot the schedule wraps to the
  /// last slot of the day before (T-069: 03:00 → glow with the default).
  NamedTheme themeAt(int minuteOfDay) {
    NamedTheme current = slots.last.theme;
    for (final ThemeSlot s in slots) {
      if (s.fromMinute <= minuteOfDay) {
        current = s.theme;
      }
    }
    return current;
  }

  @override
  bool operator ==(Object other) {
    if (other is! ThemeSchedule || other.slots.length != slots.length) {
      return false;
    }
    for (int i = 0; i < slots.length; i++) {
      if (other.slots[i] != slots[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(slots);

  @override
  String toString() => 'ThemeSchedule($slots)';
}

/// The stored custom theme («my theme», ADR-UI-011 §3): none yet, or the
/// four colours the user picked.
sealed class StoredCustomTheme {
  const StoredCustomTheme();
}

/// No custom theme has been saved, or the stored value does not parse.
final class NoCustomTheme extends StoredCustomTheme {
  const NoCustomTheme();

  @override
  bool operator ==(Object other) => other is NoCustomTheme;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'NoCustomTheme';
}

/// The four user-picked roles (DATA_MODEL §6 `ui.customTheme`); every other
/// role is derived at runtime (`theme_derivation.dart`, SE-13).
final class CustomThemeColors extends StoredCustomTheme {
  /// Each colour is a 24-bit RGB integer.
  CustomThemeColors({
    required this.bg,
    required this.surface,
    required this.text,
    required this.accent,
  }) {
    for (final int c in <int>[bg, surface, text, accent]) {
      if (c < 0 || c >> 24 != 0) {
        throw ArgumentError.value(c, 'colour', 'not a 24-bit RGB value');
      }
    }
  }

  final int bg;
  final int surface;
  final int text;
  final int accent;

  @override
  bool operator ==(Object other) =>
      other is CustomThemeColors &&
      other.bg == bg &&
      other.surface == surface &&
      other.text == text &&
      other.accent == accent;

  @override
  int get hashCode => Object.hash(bg, surface, text, accent);

  @override
  String toString() => 'CustomThemeColors(bg: ${rgbToHex(bg)}, '
      'surface: ${rgbToHex(surface)}, text: ${rgbToHex(text)}, '
      'accent: ${rgbToHex(accent)})';
}

/// Domain port for the contrast guard (ADVISOR_REPLY-017: the check on read
/// goes through a domain interface onto T-012's `contrast_guard.dart`).
abstract interface class TextContrastCheck {
  /// Whether normal-size text in [textRgb] is readable on [backgroundRgb]
  /// (VT-02, ADR-UI-011 §3: 4.5:1).
  bool isReadableText(int textRgb, int backgroundRgb);
}

final RegExp _hex = RegExp(r'^#[0-9A-Fa-f]{6}$');
final RegExp _hhmm = RegExp(r'^([01][0-9]|2[0-3]):([0-5][0-9])$');

/// `#RRGGBB` (either case) → RGB, or null.
int? hexToRgb(Object? json) {
  if (json is! String || !_hex.hasMatch(json)) {
    return null;
  }
  return int.parse(json.substring(1), radix: 16);
}

/// RGB → `#RRGGBB`, upper case.
String rgbToHex(int rgb) =>
    '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// `HH:mm` → minutes after midnight, or null.
int? _minuteOf(Object? json) {
  if (json is! String) {
    return null;
  }
  final RegExpMatch? m = _hhmm.firstMatch(json);
  if (m == null) {
    return null;
  }
  return int.parse(m[1]!) * _minutesPerHour + int.parse(m[2]!);
}

NamedTheme? _namedTheme(Object? json) {
  for (final NamedTheme t in NamedTheme.values) {
    if (t.name == json) {
      return t;
    }
  }
  return null;
}

/// `ui.themeSchedule`: JSON array of `{"from":"HH:mm","theme":"…"}`.
final class ThemeScheduleSettingKey extends SettingKey<ThemeSchedule> {
  ThemeScheduleSettingKey(String key) : super(key, ThemeSchedule.defaults);

  static const Set<String> _fields = <String>{'from', 'theme'};

  @override
  ThemeSchedule? fromJson(Object? json) {
    if (json is! List<Object?>) {
      return null;
    }
    final List<ThemeSlot> slots = <ThemeSlot>[];
    for (final Object? e in json) {
      if (e is! Map<String, Object?> ||
          e.length != _fields.length ||
          !e.keys.every(_fields.contains)) {
        return null;
      }
      final int? from = _minuteOf(e['from']);
      final NamedTheme? theme = _namedTheme(e['theme']);
      if (from == null || theme == null) {
        return null;
      }
      slots.add(ThemeSlot(from, theme));
    }
    return ThemeSchedule.tryCreate(slots);
  }

  @override
  Object toJson(ThemeSchedule value) => <Object>[
        for (final ThemeSlot s in value.slots)
          <String, Object>{'from': s.fromText, 'theme': s.theme.name},
      ];
}

/// `ui.customTheme`: JSON object `{"bg","surface","text","accent"}`, each
/// `#RRGGBB`; JSON `null` = none. Any other value reads as [NoCustomTheme]
/// (the reader then keeps the row, DATA_MODEL §6).
final class CustomThemeSettingKey extends SettingKey<StoredCustomTheme> {
  const CustomThemeSettingKey(String key) : super(key, const NoCustomTheme());

  static const Set<String> _roles = <String>{'bg', 'surface', 'text', 'accent'};

  @override
  StoredCustomTheme? fromJson(Object? json) {
    if (json is! Map<String, Object?> ||
        json.length != _roles.length ||
        !json.keys.every(_roles.contains)) {
      return null;
    }
    final int? bg = hexToRgb(json['bg']);
    final int? surface = hexToRgb(json['surface']);
    final int? text = hexToRgb(json['text']);
    final int? accent = hexToRgb(json['accent']);
    if (bg == null || surface == null || text == null || accent == null) {
      return null;
    }
    return CustomThemeColors(
        bg: bg, surface: surface, text: text, accent: accent);
  }

  @override
  Object? toJson(StoredCustomTheme value) => switch (value) {
        NoCustomTheme() => null,
        CustomThemeColors(:final int bg, :final int surface, :final int text,
            :final int accent) =>
          <String, Object>{
            'bg': rgbToHex(bg),
            'surface': rgbToHex(surface),
            'text': rgbToHex(text),
            'accent': rgbToHex(accent),
          },
      };
}
