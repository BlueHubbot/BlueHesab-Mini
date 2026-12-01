// GENERATED FILE: do not edit by hand (TK-01, MC-02).
// Source: design/tokens/design_tokens.json, tokens-version 2.0.
// Regenerate: dart run tool/ui_check/ui_check.dart gen

import 'dart:ui' show Color, FontFeature, FontWeight;

import 'package:flutter/animation.dart' show Cubic;
import 'package:flutter/painting.dart' show TextStyle;

/// Colours of one theme (appendix A, AXT-02 and AXT-03).
final class TokenColors {
  /// Creates the colours of one theme.
  const TokenColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.primaryText,
    required this.onBackgroundText,
    required this.onBackgroundTextSecondary,
    required this.onFill,
    required this.ringTrack,
    required this.focusRing,
    required this.inverseSurface,
    required this.inverseText,
    required this.scrim,
    required this.primary,
    required this.primaryHover,
    required this.primaryPressed,
    required this.accentHealth,
    required this.accentHealthHover,
    required this.accentHealthPressed,
    required this.accentTasks,
    required this.accentTasksHover,
    required this.accentTasksPressed,
    required this.accentCar,
    required this.accentCarHover,
    required this.accentCarPressed,
    required this.success,
    required this.successHover,
    required this.successPressed,
    required this.warning,
    required this.warningHover,
    required this.warningPressed,
    required this.danger,
    required this.dangerHover,
    required this.dangerPressed,
    required this.info,
    required this.infoHover,
    required this.infoPressed,
    required this.primarySubtle,
    required this.accentHealthSubtle,
    required this.accentTasksSubtle,
    required this.accentCarSubtle,
    required this.successSubtle,
    required this.warningSubtle,
    required this.dangerSubtle,
    required this.infoSubtle,
  });

  /// Token `background`.
  final Color background;
  /// Token `surface`.
  final Color surface;
  /// Token `surface-raised`.
  final Color surfaceRaised;
  /// Token `border`.
  final Color border;
  /// Token `border-strong`.
  final Color borderStrong;
  /// Token `text-primary`.
  final Color textPrimary;
  /// Token `text-secondary`.
  final Color textSecondary;
  /// Token `text-disabled`.
  final Color textDisabled;
  /// Token `primary-text`.
  final Color primaryText;
  /// Token `on-background-text`.
  final Color onBackgroundText;
  /// Token `on-background-text-secondary`.
  final Color onBackgroundTextSecondary;
  /// Token `on-fill`.
  final Color onFill;
  /// Token `ring-track`.
  final Color ringTrack;
  /// Token `focus-ring`.
  final Color focusRing;
  /// Token `inverse-surface`.
  final Color inverseSurface;
  /// Token `inverse-text`.
  final Color inverseText;
  /// Token `scrim`.
  final Color scrim;
  /// Token `primary`.
  final Color primary;
  /// Token `primary-hover`.
  final Color primaryHover;
  /// Token `primary-pressed`.
  final Color primaryPressed;
  /// Token `accent-health`.
  final Color accentHealth;
  /// Token `accent-health-hover`.
  final Color accentHealthHover;
  /// Token `accent-health-pressed`.
  final Color accentHealthPressed;
  /// Token `accent-tasks`.
  final Color accentTasks;
  /// Token `accent-tasks-hover`.
  final Color accentTasksHover;
  /// Token `accent-tasks-pressed`.
  final Color accentTasksPressed;
  /// Token `accent-car`.
  final Color accentCar;
  /// Token `accent-car-hover`.
  final Color accentCarHover;
  /// Token `accent-car-pressed`.
  final Color accentCarPressed;
  /// Token `success`.
  final Color success;
  /// Token `success-hover`.
  final Color successHover;
  /// Token `success-pressed`.
  final Color successPressed;
  /// Token `warning`.
  final Color warning;
  /// Token `warning-hover`.
  final Color warningHover;
  /// Token `warning-pressed`.
  final Color warningPressed;
  /// Token `danger`.
  final Color danger;
  /// Token `danger-hover`.
  final Color dangerHover;
  /// Token `danger-pressed`.
  final Color dangerPressed;
  /// Token `info`.
  final Color info;
  /// Token `info-hover`.
  final Color infoHover;
  /// Token `info-pressed`.
  final Color infoPressed;
  /// Token `primary-subtle`.
  final Color primarySubtle;
  /// Token `accent-health-subtle`.
  final Color accentHealthSubtle;
  /// Token `accent-tasks-subtle`.
  final Color accentTasksSubtle;
  /// Token `accent-car-subtle`.
  final Color accentCarSubtle;
  /// Token `success-subtle`.
  final Color successSubtle;
  /// Token `warning-subtle`.
  final Color warningSubtle;
  /// Token `danger-subtle`.
  final Color dangerSubtle;
  /// Token `info-subtle`.
  final Color infoSubtle;

  /// Alias `accent-finance` of `primary` (AXT-04).
  Color get accentFinance => primary;

  /// Alias `accent-finance-hover` of `primary-hover` (AXT-04).
  Color get accentFinanceHover => primaryHover;

  /// Alias `accent-finance-pressed` of `primary-pressed` (AXT-04).
  Color get accentFinancePressed => primaryPressed;

  /// Alias `accent-finance-subtle` of `primary-subtle` (AXT-04).
  Color get accentFinanceSubtle => primarySubtle;
}

/// One shadow of an elevation level (AXT-06).
final class TokenShadow {
  /// Creates a shadow.
  const TokenShadow({
    required this.x,
    required this.y,
    required this.blur,
    required this.color,
    required this.opacity,
  });

  final double x;
  final double y;
  final double blur;
  final Color color;
  final double opacity;
}

/// An elevation level: its shadow in each theme (AXT-06).
final class TokenElevation {
  /// Creates an elevation level.
  const TokenElevation({
    required this.ivory,
    required this.plum,
    required this.clay,
    required this.glow,
  });

  final TokenShadow ivory;
  final TokenShadow plum;
  final TokenShadow clay;
  final TokenShadow glow;
}

/// A text role of table 3-1 (AXT-07).
final class TokenTextRole {
  /// Creates a text role.
  const TokenTextRole({
    required this.size,
    required this.weight,
    required this.line,
  });

  final double size;
  final FontWeight weight;
  final double line;

  /// Text style of this role (TY-02, MC-07; ADVISOR_REPLY-010): size,
  /// weight, line height and letter spacing. No colour (applied at use
  /// from `context.colors`, MC-03) and no font family (set once in
  /// ThemeData, not here).
  TextStyle get style => TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: line / size,
        letterSpacing: DesignTokens.letterSpacing,
      );

  /// [style] with tabular figures, for amounts and numbers (NM-04).
  TextStyle get tabularStyle => style.copyWith(
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      );
}

/// A layout class of table 2-5 (AXT-11).
final class TokenLayout {
  /// Creates a layout class.
  const TokenLayout({
    required this.minWidth,
    required this.maxWidth,
    required this.pagePadding,
    required this.cardPadding,
    required this.cardGap,
    required this.sectionGap,
  });

  final double minWidth;
  final double? maxWidth;
  final double pagePadding;
  final double cardPadding;
  final double cardGap;
  final double sectionGap;
}

/// The design tokens (TK-01). Widgets read values only from here.
abstract final class DesignTokens {
  static const String tokensVersion = '2.0';
  static const String checksum = 'a32170710def5fb1a4c676167b1d022520f1167b3eb6c5982efe0aef243c1556';

  /// Theme ids in file order (ADR-UI-011).
  static const List<String> themeIds = <String>['ivory', 'plum', 'clay', 'glow'];
  /// Themes whose surface is dark (scrim and shadow mode).
  static const List<String> darkThemeIds = <String>['plum', 'glow'];

  static const TokenColors colorsIvory = TokenColors(
    background: Color(0xFFF3EBD6),
    surface: Color(0xFFFBF6EA),
    surfaceRaised: Color(0xFFECE2CA),
    border: Color(0xFFDCD1B6),
    borderStrong: Color(0xFF888170),
    textPrimary: Color(0xFF0E0B05),
    textSecondary: Color(0xFF5A5547),
    textDisabled: Color(0xFF9A9588),
    primaryText: Color(0xFF0E0B05),
    onBackgroundText: Color(0xFF0E0B05),
    onBackgroundTextSecondary: Color(0xFF5A5547),
    onFill: Color(0xFFFBF6EA),
    ringTrack: Color(0xFFDCD1B6),
    focusRing: Color(0xFF0E0B05),
    inverseSurface: Color(0xFF0E0B05),
    inverseText: Color(0xFFFBF6EA),
    scrim: Color(0xFF0E0B05),
    primary: Color(0xFF0E0B05),
    primaryHover: Color(0xFF211E17),
    primaryPressed: Color(0xFF2A2720),
    accentHealth: Color(0xFF00716D),
    accentHealthHover: Color(0xFF016965),
    accentHealthPressed: Color(0xFF026561),
    accentTasks: Color(0xFF6E53B6),
    accentTasksHover: Color(0xFF664DA8),
    accentTasksPressed: Color(0xFF624AA1),
    accentCar: Color(0xFF9B418B),
    accentCarHover: Color(0xFF903D80),
    accentCarPressed: Color(0xFF8A3B7B),
    success: Color(0xFF137437),
    successHover: Color(0xFF136C33),
    successPressed: Color(0xFF126731),
    warning: Color(0xFFA44C08),
    warningHover: Color(0xFF984708),
    warningPressed: Color(0xFF924408),
    danger: Color(0xFFB91C1C),
    dangerHover: Color(0xFFAB1B1A),
    dangerPressed: Color(0xFFA41A19),
    info: Color(0xFF0369A1),
    infoHover: Color(0xFF046195),
    infoPressed: Color(0xFF045E8E),
    primarySubtle: Color(0xFFE8E3D8),
    accentHealthSubtle: Color(0xFFE7EBE0),
    accentTasksSubtle: Color(0xFFF0E9E6),
    accentCarSubtle: Color(0xFFF3E8E2),
    successSubtle: Color(0xFFE8ECDC),
    warningSubtle: Color(0xFFF4E8D8),
    dangerSubtle: Color(0xFFF6E5DA),
    infoSubtle: Color(0xFFE7EBE4),
  );

  static const TokenColors colorsPlum = TokenColors(
    background: Color(0xFF140512),
    surface: Color(0xFF21101C),
    surfaceRaised: Color(0xFF2E1826),
    border: Color(0xFF3C2433),
    borderStrong: Color(0xFF7F6A6C),
    textPrimary: Color(0xFFF3E2D5),
    textSecondary: Color(0xFFC2AFA4),
    textDisabled: Color(0xFF826F6E),
    primaryText: Color(0xFFD08A62),
    onBackgroundText: Color(0xFFF3E2D5),
    onBackgroundTextSecondary: Color(0xFFC2AFA4),
    onFill: Color(0xFF140512),
    ringTrack: Color(0xFF3C2433),
    focusRing: Color(0xFFD08A62),
    inverseSurface: Color(0xFFF3E2D5),
    inverseText: Color(0xFF21101C),
    scrim: Color(0xFF000000),
    primary: Color(0xFFD08A62),
    primaryHover: Color(0xFFD3916B),
    primaryPressed: Color(0xFFD49570),
    accentHealth: Color(0xFF0DCBC3),
    accentHealthHover: Color(0xFF1FCDC4),
    accentHealthPressed: Color(0xFF29CEC5),
    accentTasks: Color(0xFFB4A1FC),
    accentTasksHover: Color(0xFFB9A6F9),
    accentTasksPressed: Color(0xFFBCA9F7),
    accentCar: Color(0xFFE490D2),
    accentCarHover: Color(0xFFE597D2),
    accentCarPressed: Color(0xFFE69AD2),
    success: Color(0xFF4ADE80),
    successHover: Color(0xFF58DE87),
    successPressed: Color(0xFF5EDE8A),
    warning: Color(0xFFFBBF24),
    warningHover: Color(0xFFFAC232),
    warningPressed: Color(0xFFFAC339),
    danger: Color(0xFFF87171),
    dangerHover: Color(0xFFF87A79),
    dangerPressed: Color(0xFFF77F7D),
    info: Color(0xFF38BDF8),
    infoHover: Color(0xFF47C0F5),
    infoPressed: Color(0xFF4EC1F4),
    primarySubtle: Color(0xFF3D2427),
    accentHealthSubtle: Color(0xFF1E2E37),
    accentTasksSubtle: Color(0xFF392740),
    accentCarSubtle: Color(0xFF402439),
    successSubtle: Color(0xFF28312C),
    warningSubtle: Color(0xFF442C1D),
    dangerSubtle: Color(0xFF43202A),
    infoSubtle: Color(0xFF252C3F),
  );

  static const TokenColors colorsClay = TokenColors(
    background: Color(0xFF93594F),
    surface: Color(0xFFF6E8DD),
    surfaceRaised: Color(0xFFEBD3C4),
    border: Color(0xFFDEC0B0),
    borderStrong: Color(0xFF937268),
    textPrimary: Color(0xFF2A1511),
    textSecondary: Color(0xFF74463D),
    textDisabled: Color(0xFFA8877D),
    primaryText: Color(0xFF9F4029),
    onBackgroundText: Color(0xFFFFF1E8),
    onBackgroundTextSecondary: Color(0xFFF3D3C6),
    onFill: Color(0xFFFFF4EC),
    ringTrack: Color(0xFFDEC0B0),
    focusRing: Color(0xFFB4492F),
    inverseSurface: Color(0xFF2A1511),
    inverseText: Color(0xFFF6E8DD),
    scrim: Color(0xFF2A1511),
    primary: Color(0xFFB4492F),
    primaryHover: Color(0xFFA9452D),
    primaryPressed: Color(0xFFA3432B),
    accentHealth: Color(0xFF006A66),
    accentHealthHover: Color(0xFF03635F),
    accentHealthPressed: Color(0xFF05605C),
    accentTasks: Color(0xFF674EAB),
    accentTasksHover: Color(0xFF62499F),
    accentTasksPressed: Color(0xFF604799),
    accentCar: Color(0xFF923D83),
    accentCarHover: Color(0xFF8A3A7A),
    accentCarPressed: Color(0xFF863875),
    success: Color(0xFF126C34),
    successHover: Color(0xFF146531),
    successPressed: Color(0xFF156230),
    warning: Color(0xFF984608),
    warningHover: Color(0xFF8F4209),
    warningPressed: Color(0xFF8B4009),
    danger: Color(0xFFB91C1C),
    dangerHover: Color(0xFFAE1B1B),
    dangerPressed: Color(0xFFA81B1B),
    info: Color(0xFF036398),
    infoHover: Color(0xFF065D8D),
    infoPressed: Color(0xFF085A88),
    primarySubtle: Color(0xFFF1DBCF),
    accentHealthSubtle: Color(0xFFE2DED3),
    accentTasksSubtle: Color(0xFFEBDCD9),
    accentCarSubtle: Color(0xFFEEDAD6),
    successSubtle: Color(0xFFE4DECF),
    warningSubtle: Color(0xFFEEDBCC),
    dangerSubtle: Color(0xFFF1D8CE),
    infoSubtle: Color(0xFFE3DDD7),
  );

  static const TokenColors colorsGlow = TokenColors(
    background: Color(0xFF02080B),
    surface: Color(0xFF071A20),
    surfaceRaised: Color(0xFF0B2830),
    border: Color(0xFF123840),
    borderStrong: Color(0xFF50787F),
    textPrimary: Color(0xFFE4F7F6),
    textSecondary: Color(0xFF8DB8BD),
    textDisabled: Color(0xFF57797E),
    primaryText: Color(0xFF46D2D7),
    onBackgroundText: Color(0xFFE4F7F6),
    onBackgroundTextSecondary: Color(0xFF8DB8BD),
    onFill: Color(0xFF02080B),
    ringTrack: Color(0xFF123840),
    focusRing: Color(0xFF46D2D7),
    inverseSurface: Color(0xFFE4F7F6),
    inverseText: Color(0xFF071A20),
    scrim: Color(0xFF000000),
    primary: Color(0xFF46D2D7),
    primaryHover: Color(0xFF53D5D9),
    primaryPressed: Color(0xFF59D6DB),
    accentHealth: Color(0xFF0DCBC3),
    accentHealthHover: Color(0xFF1ECFC7),
    accentHealthPressed: Color(0xFF27D0C9),
    accentTasks: Color(0xFFB4A1FC),
    accentTasksHover: Color(0xFFB8A8FC),
    accentTasksPressed: Color(0xFFBAABFB),
    accentCar: Color(0xFFE490D2),
    accentCarHover: Color(0xFFE498D5),
    accentCarPressed: Color(0xFFE49CD6),
    success: Color(0xFF4ADE80),
    successHover: Color(0xFF56E089),
    successPressed: Color(0xFF5CE18E),
    warning: Color(0xFFFBBF24),
    warningHover: Color(0xFFF9C335),
    warningPressed: Color(0xFFF8C63D),
    danger: Color(0xFFF87171),
    dangerHover: Color(0xFFF67C7C),
    dangerPressed: Color(0xFFF68181),
    info: Color(0xFF38BDF8),
    infoHover: Color(0xFF46C2F8),
    infoPressed: Color(0xFF4DC4F8),
    primarySubtle: Color(0xFF11373D),
    accentHealthSubtle: Color(0xFF08363A),
    accentTasksSubtle: Color(0xFF233043),
    accentCarSubtle: Color(0xFF2A2D3C),
    successSubtle: Color(0xFF12392F),
    warningSubtle: Color(0xFF2E3421),
    dangerSubtle: Color(0xFF2E282D),
    infoSubtle: Color(0xFF0F3443),
  );

  /// Colours by theme id.
  static const Map<String, TokenColors> colorsByTheme = <String, TokenColors>{
    'ivory': colorsIvory,
    'plum': colorsPlum,
    'clay': colorsClay,
    'glow': colorsGlow,
  };

  static const double scrimOpacityLight = 0.4;
  static const double scrimOpacityDark = 0.6;
  static const double stateHoverLayer = 0.08;
  static const double statePressedLayer = 0.12;
  static const double stateDisabledContent = 0.38;
  static const double stateDisabledSurface = 0.12;

  static const TokenElevation? elev0 = null;
  static const TokenElevation elev1 = TokenElevation(
    ivory: TokenShadow(
      x: 0,
      y: 4,
      blur: 16,
      color: Color(0xFF0E0B05),
      opacity: 0.08,
    ),
    plum: TokenShadow(
      x: 0,
      y: 4,
      blur: 16,
      color: Color(0xFF000000),
      opacity: 0.4,
    ),
    clay: TokenShadow(
      x: 0,
      y: 4,
      blur: 16,
      color: Color(0xFF2A1511),
      opacity: 0.08,
    ),
    glow: TokenShadow(
      x: 0,
      y: 4,
      blur: 16,
      color: Color(0xFF000000),
      opacity: 0.4,
    ),
  );
  static const TokenElevation elev2 = TokenElevation(
    ivory: TokenShadow(
      x: 0,
      y: 8,
      blur: 24,
      color: Color(0xFF0E0B05),
      opacity: 0.12,
    ),
    plum: TokenShadow(
      x: 0,
      y: 8,
      blur: 24,
      color: Color(0xFF000000),
      opacity: 0.5,
    ),
    clay: TokenShadow(
      x: 0,
      y: 8,
      blur: 24,
      color: Color(0xFF2A1511),
      opacity: 0.12,
    ),
    glow: TokenShadow(
      x: 0,
      y: 8,
      blur: 24,
      color: Color(0xFF000000),
      opacity: 0.5,
    ),
  );

  static const String fontFamilyFa = 'system';
  static const String fontFamilyLatin = 'system';
  static const List<FontWeight> weights = <FontWeight>[
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
  ];
  static const double letterSpacing = 0;
  static const TokenTextRole textCaption = TokenTextRole(
    size: 12,
    weight: FontWeight.w400,
    line: 20,
  );
  static const TokenTextRole textBodySm = TokenTextRole(
    size: 14,
    weight: FontWeight.w400,
    line: 24,
  );
  static const TokenTextRole textBody = TokenTextRole(
    size: 16,
    weight: FontWeight.w400,
    line: 28,
  );
  static const TokenTextRole textLabel = TokenTextRole(
    size: 14,
    weight: FontWeight.w500,
    line: 22,
  );
  static const TokenTextRole textTitleSm = TokenTextRole(
    size: 20,
    weight: FontWeight.w600,
    line: 30,
  );
  static const TokenTextRole textTitle = TokenTextRole(
    size: 24,
    weight: FontWeight.w600,
    line: 34,
  );
  static const TokenTextRole textHeading = TokenTextRole(
    size: 32,
    weight: FontWeight.w700,
    line: 44,
  );
  static const TokenTextRole textDisplay = TokenTextRole(
    size: 44,
    weight: FontWeight.w700,
    line: 58,
  );

  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space6 = 24;
  static const double space8 = 32;
  static const double space12 = 48;

  static const double radiusSm = 6;
  static const double radiusMd = 8;
  static const double radiusLg = 12;
  static const double radiusXl = 16;
  static const double radiusFull = 9999;

  static const double touchMin = 44;
  static const double controlSm = 36;
  static const double controlMd = 44;
  static const double controlLg = 48;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double dotSm = 6;
  static const double dotMd = 8;
  static const double dotLg = 12;
  static const double avatarSm = 32;
  static const double avatarMd = 40;
  static const double fab = 56;
  static const double bottomNavHeight = 64;
  static const double topbarHeight = 64;
  static const double sidePanelWidth = 420;
  static const double readingMaxWidth = 720;
  static const double ringDiameter = 184;
  static const double ringStroke = 10;
  static const double ringGap = 4;
  static const double stateIcon = 48;
  static const double contentMax = 1120;
  static const double sidebarWidthCollapsed = 72;
  static const double sidebarWidthOpen = 264;

  static const TokenLayout layoutCompact = TokenLayout(
    minWidth: 0,
    maxWidth: 599,
    pagePadding: 16,
    cardPadding: 16,
    cardGap: 16,
    sectionGap: 24,
  );
  static const TokenLayout layoutMedium = TokenLayout(
    minWidth: 600,
    maxWidth: 839,
    pagePadding: 24,
    cardPadding: 16,
    cardGap: 16,
    sectionGap: 24,
  );
  static const TokenLayout layoutExpanded = TokenLayout(
    minWidth: 840,
    maxWidth: 1199,
    pagePadding: 32,
    cardPadding: 24,
    cardGap: 24,
    sectionGap: 32,
  );
  static const TokenLayout layoutLarge = TokenLayout(
    minWidth: 1200,
    maxWidth: null,
    pagePadding: 32,
    cardPadding: 24,
    cardGap: 24,
    sectionGap: 32,
  );

  static const Duration durationInstant = Duration(milliseconds: 0);
  static const Duration durationMicro = Duration(milliseconds: 120);
  static const Duration durationExit = Duration(milliseconds: 200);
  static const Duration durationBase = Duration(milliseconds: 240);
  static const Duration durationEnter = Duration(milliseconds: 320);
  static const Duration durationMax = Duration(milliseconds: 350);
  static const Duration durationRingStagger = Duration(milliseconds: 60);
  static const Duration durationSpinnerLoop = Duration(milliseconds: 800);
  static const Duration durationSkeletonLoop = Duration(milliseconds: 1200);
  static const Duration durationBreatheLoop = Duration(milliseconds: 1600);

  static const Duration timingSkeletonDelay = Duration(milliseconds: 400);
  static const Duration timingToastVisible = Duration(milliseconds: 4000);
  static const Duration timingToastUndoVisible = Duration(milliseconds: 6000);
  static const Duration timingTooltipDelay = Duration(milliseconds: 500);

  static const Cubic curveStandard = Cubic(0.2, 0, 0, 1);
  static const Cubic curveDecelerate = Cubic(0, 0, 0, 1);
  static const Cubic curveAccelerate = Cubic(0.3, 0, 1, 1);
}
