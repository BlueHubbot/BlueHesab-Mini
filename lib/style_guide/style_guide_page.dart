// Style Guide v0: control bar and the token section (T-010).
//
// SG-01, SG-03, SG-05, SG-06; SGX-01…SGX-06, SGX-09; DS-01, NM-01, MN-03;
// TK-13, TY-02, VT-02; ADR-UI-011 (four themes).
// SG-02: development page. It is reached only through its own entry point
// (`style_guide_main.dart`, the web demo); `lib/main.dart` and the release
// app never import this folder.
// T-061: the components section (SGX-09, SG-05…SG-07) follows the tokens
// section, with the components built so far (`src/sg_components.dart`). The
// motion section (SGX-07, SGX-08) is not here yet.

import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/fixtures/app_fixtures.dart';
import 'package:flutter/material.dart';

import 'src/sg_amount_formatter.dart';
import 'src/sg_color_table.dart';
import 'src/sg_components.dart';
import 'src/sg_contrast.dart';
import 'src/sg_text.dart';
import 'src/sg_type.dart';

/// Text scale choices of SG-03 in percent (1.0, 1.5, 2.0).
const List<int> sgTextScales = <int>[100, 150, 200];

/// The Style Guide page with its control bar state.
class StyleGuidePage extends StatefulWidget {
  /// Creates the page.
  const StyleGuidePage({super.key});

  @override
  State<StyleGuidePage> createState() => _StyleGuidePageState();
}

class _StyleGuidePageState extends State<StyleGuidePage> {
  // DS-01 defaults: light theme (Ivory, the first theme), RTL, Persian
  // digits, normal data, text scale 1.0.
  String _theme = DesignTokens.themeIds.first;
  bool _rtl = true;
  bool _latin = false;
  bool _worst = false;
  int _scale = sgTextScales.first;

  @override
  Widget build(BuildContext context) {
    final TokenColors c = DesignTokens.colorsByTheme[_theme]!;
    final MediaQueryData mq = MediaQuery.of(context);
    // SG-03: every control applies at once to the whole page, no animation.
    return MediaQuery(
      data: mq.copyWith(textScaler: TextScaler.linear(_scale / 100)),
      child: Directionality(
        textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
        child: ColoredBox(
          key: const ValueKey<String>('sg.page'),
          color: c.background,
          child: DefaultTextStyle(
            style: sgText(DesignTokens.textBody, c.textPrimary),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final TokenLayout layout = _layoutFor(box.maxWidth);
                return SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: DesignTokens.contentMax),
                      child: Padding(
                        padding: EdgeInsets.all(layout.pagePadding),
                        child: _content(c, layout),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  static TokenLayout _layoutFor(double width) {
    for (final TokenLayout l in <TokenLayout>[
      DesignTokens.layoutLarge,
      DesignTokens.layoutExpanded,
      DesignTokens.layoutMedium,
    ]) {
      if (width >= l.minWidth) {
        return l;
      }
    }
    return DesignTokens.layoutCompact;
  }

  Widget _content(TokenColors c, TokenLayout layout) {
    final Widget sectionGap = SizedBox(height: layout.sectionGap);
    final Widget cardGap = SizedBox(height: layout.cardGap);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(sgxTitle,
            key: const ValueKey<String>('sg.title'),
            style: sgText(DesignTokens.textTitle, c.textPrimary)),
        cardGap,
        _controlBar(c),
        sectionGap,
        Text(sgxTokens,
            key: const ValueKey<String>('sg.section.tokens'),
            style: sgText(DesignTokens.textTitleSm, c.textPrimary)),
        cardGap,
        _card(c, layout, 'color', _colors(c)),
        cardGap,
        _card(c, layout, 'contrast', _contrast(c)),
        cardGap,
        _card(c, layout, 'typography', _typography(c)),
        cardGap,
        _card(c, layout, 'space', _spaces(c)),
        cardGap,
        _card(c, layout, 'radius', _radii(c)),
        cardGap,
        _card(c, layout, 'size', _sizes(c)),
        cardGap,
        _card(c, layout, 'elevation', _elevation(c)),
        cardGap,
        _card(c, layout, 'amount', _amount(c)),
        sectionGap,
        SgComponents(
          theme: _theme,
          latinDigits: _latin,
          worst: _worst,
          layout: layout,
        ),
      ],
    );
  }

  // ---- Control bar (SG-03) -------------------------------------------------

  Widget _controlBar(TokenColors c) {
    const Widget gap =
        SizedBox(width: DesignTokens.space2, height: DesignTokens.space2);
    return Wrap(
      key: const ValueKey<String>('sg.controls'),
      spacing: DesignTokens.space2,
      runSpacing: DesignTokens.space2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (final String id in DesignTokens.themeIds)
          _TempChip(
            key: ValueKey<String>('sg.control.theme.$id'),
            label: sgThemeNames[id]!,
            selected: _theme == id,
            colors: c,
            onTap: () => setState(() => _theme = id),
          ),
        gap,
        _TempChip(
          key: const ValueKey<String>('sg.control.rtl'),
          label: sgxRtl,
          selected: _rtl,
          colors: c,
          onTap: () => setState(() => _rtl = !_rtl),
        ),
        _TempChip(
          key: const ValueKey<String>('sg.control.latin'),
          label: sgxLatinDigits,
          selected: _latin,
          colors: c,
          onTap: () => setState(() => _latin = !_latin),
        ),
        _TempChip(
          key: const ValueKey<String>('sg.control.worst'),
          label: sgxWorst,
          selected: _worst,
          colors: c,
          onTap: () => setState(() => _worst = !_worst),
        ),
        gap,
        Text(sgxTextScale,
            style: sgText(DesignTokens.textLabel, c.textSecondary)),
        for (final int s in sgTextScales)
          _TempChip(
            key: ValueKey<String>('sg.control.scale.$s'),
            label: sgDigits(_scaleText(s), latinDigits: _latin),
            selected: _scale == s,
            colors: c,
            onTap: () => setState(() => _scale = s),
          ),
      ],
    );
  }

  /// 100 → "1.0", 150 → "1.5" (one decimal, integer arithmetic).
  String _scaleText(int percent) =>
      '${percent ~/ 100}${_latin ? '.' : String.fromCharCode(0x066B)}'
      '${(percent % 100) ~/ 10}';

  // ---- Token cards (SG-05) -------------------------------------------------

  Widget _card(TokenColors c, TokenLayout layout, String id, Widget body) {
    return DecoratedBox(
      key: ValueKey<String>('sg.tokens.$id'),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
      ),
      child: Padding(
        padding: EdgeInsets.all(layout.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _ltr(Text(id,
                style: sgText(DesignTokens.textTitleSm, c.textPrimary))),
            const SizedBox(height: DesignTokens.space3),
            body,
          ],
        ),
      ),
    );
  }

  /// Token names and values are code identifiers: LTR island (WR-09).
  static Widget _ltr(Widget child) => Directionality(
        textDirection: TextDirection.ltr,
        child: Align(alignment: AlignmentDirectional.centerStart, child: child),
      );

  Widget _colors(TokenColors c) {
    final Map<String, Color> table = sgColorTable(c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final MapEntry<String, Color> e in table.entries)
          Padding(
            key: ValueKey<String>('sg.color.${e.key}'),
            padding: const EdgeInsets.symmetric(vertical: DesignTokens.space1),
            child: _ltr(Row(
              children: <Widget>[
                SizedBox(
                  width: DesignTokens.avatarSm,
                  height: DesignTokens.avatarSm,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: e.value,
                      border: Border.all(color: c.borderStrong),
                      borderRadius:
                          BorderRadius.circular(DesignTokens.radiusSm),
                    ),
                  ),
                ),
                const SizedBox(width: DesignTokens.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(e.key,
                          style: sgText(DesignTokens.textLabel, c.textPrimary)),
                      Text(
                        <String>[
                          for (final String t in DesignTokens.themeIds)
                            '$t ${sgHex(sgColorTable(DesignTokens.colorsByTheme[t]!)[e.key]!)}',
                        ].join('  ·  '),
                        style: sgText(DesignTokens.textCaption, c.textSecondary,
                            tabular: true),
                      ),
                    ],
                  ),
                ),
              ],
            )),
          ),
      ],
    );
  }

  Widget _contrast(TokenColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < sgContrastSets.length; i++)
          Builder(builder: (BuildContext context) {
            final SgContrastResult r = sgEvaluate(sgContrastSets[i], _theme);
            final String bg = r.set.bg?.join(', ') ?? 'text-surfaces';
            return Padding(
              key: ValueKey<String>('sg.contrast.$i'),
              padding: const EdgeInsets.symmetric(vertical: DesignTokens.space1),
              child: _ltr(Text(
                '${r.set.group}  ${r.set.fg.join(', ')} on $bg  ·  '
                '${r.pairs} pairs  ·  min ${sgRatioText(r.min)}'
                '  ≥ ${r.set.threshold}'
                '${r.failing == 0 ? '' : '  ·  ${r.failing} FAIL'}',
                style: sgText(DesignTokens.textBodySm,
                    r.failing == 0 ? c.textPrimary : c.danger,
                    tabular: true),
              )),
            );
          }),
      ],
    );
  }

  Widget _typography(TokenColors c) {
    final List<(String, TokenTextRole)> roles = <(String, TokenTextRole)>[
      ('display', DesignTokens.textDisplay),
      ('heading', DesignTokens.textHeading),
      ('title', DesignTokens.textTitle),
      ('title-sm', DesignTokens.textTitleSm),
      ('body', DesignTokens.textBody),
      ('label', DesignTokens.textLabel),
      ('body-sm', DesignTokens.textBodySm),
      ('caption', DesignTokens.textCaption),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (String name, TokenTextRole role) in roles)
          Padding(
            key: ValueKey<String>('sg.type.$name'),
            padding: const EdgeInsets.symmetric(vertical: DesignTokens.space1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _ltr(Text(
                    '$name  ${role.size.toInt()}/${role.line.toInt()}'
                    '  w${role.weight.value}',
                    style: sgText(DesignTokens.textCaption, c.textSecondary,
                        tabular: true))),
                Text(sgxTitle, style: sgText(role, c.textPrimary)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _spaces(TokenColors c) {
    final List<(String, double)> spaces = <(String, double)>[
      ('space-1', DesignTokens.space1),
      ('space-2', DesignTokens.space2),
      ('space-3', DesignTokens.space3),
      ('space-4', DesignTokens.space4),
      ('space-6', DesignTokens.space6),
      ('space-8', DesignTokens.space8),
      ('space-12', DesignTokens.space12),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (String name, double v) in spaces)
          Padding(
            key: ValueKey<String>('sg.space.$name'),
            padding: const EdgeInsets.symmetric(vertical: DesignTokens.space1),
            child: _ltr(Row(
              children: <Widget>[
                SizedBox(
                  width: DesignTokens.space12 + DesignTokens.space12,
                  child: Text('$name  ${v.toInt()}',
                      style: sgText(DesignTokens.textCaption, c.textSecondary,
                          tabular: true)),
                ),
                SizedBox(
                  width: v,
                  height: DesignTokens.dotMd,
                  child: ColoredBox(color: c.primary),
                ),
              ],
            )),
          ),
      ],
    );
  }

  Widget _radii(TokenColors c) {
    final List<(String, double)> radii = <(String, double)>[
      ('radius-sm', DesignTokens.radiusSm),
      ('radius-md', DesignTokens.radiusMd),
      ('radius-lg', DesignTokens.radiusLg),
      ('radius-xl', DesignTokens.radiusXl),
      ('radius-full', DesignTokens.radiusFull),
    ];
    return _ltr(Wrap(
      spacing: DesignTokens.space4,
      runSpacing: DesignTokens.space4,
      children: <Widget>[
        for (final (String name, double r) in radii)
          Column(
            key: ValueKey<String>('sg.radius.$name'),
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: DesignTokens.fab,
                height: DesignTokens.fab,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.primarySubtle,
                    border: Border.all(color: c.primary),
                    borderRadius: BorderRadius.circular(r),
                  ),
                ),
              ),
              Text(name,
                  style: sgText(DesignTokens.textCaption, c.textSecondary)),
            ],
          ),
      ],
    ));
  }

  Widget _sizes(TokenColors c) {
    final List<(String, double)> sizes = <(String, double)>[
      ('touch-min', DesignTokens.touchMin),
      ('control-sm', DesignTokens.controlSm),
      ('control-md', DesignTokens.controlMd),
      ('control-lg', DesignTokens.controlLg),
      ('icon-sm', DesignTokens.iconSm),
      ('icon-md', DesignTokens.iconMd),
      ('icon-lg', DesignTokens.iconLg),
      ('dot-sm', DesignTokens.dotSm),
      ('dot-md', DesignTokens.dotMd),
      ('dot-lg', DesignTokens.dotLg),
      ('avatar-sm', DesignTokens.avatarSm),
      ('avatar-md', DesignTokens.avatarMd),
      ('fab', DesignTokens.fab),
      ('bottom-nav-height', DesignTokens.bottomNavHeight),
      ('topbar-height', DesignTokens.topbarHeight),
      ('ring-diameter', DesignTokens.ringDiameter),
      ('ring-stroke', DesignTokens.ringStroke),
      ('state-icon', DesignTokens.stateIcon),
      ('side-panel-width', DesignTokens.sidePanelWidth),
      ('reading-max-width', DesignTokens.readingMaxWidth),
      ('content-max', DesignTokens.contentMax),
    ];
    return _ltr(Text(
      <String>[for (final (String n, double v) in sizes) '$n ${v.toInt()}']
          .join('  ·  '),
      style:
          sgText(DesignTokens.textBodySm, c.textSecondary, tabular: true),
    ));
  }

  Widget _elevation(TokenColors c) {
    // MC-05: shadows are drawn only from the generated file's consumers
    // (ThemeData, ADR-UI-007); this page lists the values.
    String line(String name, TokenElevation e) {
      final TokenShadow s = switch (_theme) {
        'plum' => e.plum,
        'clay' => e.clay,
        'glow' => e.glow,
        _ => e.ivory,
      };
      return '$name  x ${s.x.toInt()}  y ${s.y.toInt()}  blur ${s.blur.toInt()}'
          '  ${sgHex(s.color)}  opacity ${s.opacity}';
    }

    return _ltr(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('elev-0  none',
            style: sgText(DesignTokens.textBodySm, c.textSecondary)),
        Text(line('elev-1', DesignTokens.elev1),
            style: sgText(DesignTokens.textBodySm, c.textSecondary,
                tabular: true)),
        Text(line('elev-2', DesignTokens.elev2),
            style: sgText(DesignTokens.textBodySm, c.textSecondary,
                tabular: true)),
      ],
    ));
  }

  Widget _amount(TokenColors c) {
    // DS-01 normal data: the stated total balance; SGX-06 worst case: W-01
    // (15-digit toman amount, never cut, CM-07).
    final FixtureAmount a = _worst
        ? WorstSet.w01
        : normalSet.statedTotals!.totalBalance;
    // MN-03, RT-07: Row of [number island], space-1, [unit].
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        key: const ValueKey<String>('sg.amount'),
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: DesignTokens.space1,
        children: <Widget>[
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              sgTomanNumber(a.minor, latinDigits: _latin),
              key: const ValueKey<String>('sg.amount.number'),
              style: sgText(DesignTokens.textTitle, c.textPrimary,
                  tabular: true),
            ),
          ),
          Text(sgUnitToman,
              key: const ValueKey<String>('sg.amount.unit'),
              style: sgText(DesignTokens.textBody, c.textSecondary)),
        ],
      ),
    );
  }
}

/// TEMP until SwitchRow/Select, SG-03: one selectable chip styled only with
/// tokens. Replaced when the shared components exist (table 7-0).
class _TempChip extends StatelessWidget {
  const _TempChip({
    super.key,
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final TokenColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TokenColors c = colors;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: DesignTokens.touchMin),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? c.primary : c.surface,
              border: Border.all(color: selected ? c.primary : c.borderStrong),
              borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: DesignTokens.space4,
                  vertical: DesignTokens.space2),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(label,
                    style: sgText(DesignTokens.textLabel,
                        selected ? c.onFill : c.textPrimary)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
