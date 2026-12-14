// T-076: PageHeader v0 — title and subtitle (7-15; PH-01, PH-02, PH-03,
// PH-06, PH-07, PH-08; PG-01, PG-02; tables 7-15-a and 7-15-b).
//
// The header has no navigation and no domain logic: title and subtitle come
// ready from the page's ViewModel, from the catalog or a formatter (PH-01,
// CM-01, CM-10). It has no motion, border or shadow (PH-08, TK-10, TK-11).
//
// Not in this slice (T-076 non-goals): `onBack`, `actions`, the three-dot
// menu and `primary` (PH-04, PH-05) wait for `IconButton` (BU-08),
// `AppButton` (BU-01), the icon set (ADR-UI-005) and the PHX catalog rows;
// they join `PageHeaderVM` as named optional fields (CM-02). `TopBar`
// (TB-01) draws the title in Expanded and Large and does not exist yet.
//
// Colours (SE-13 interim rule, tokens 2.0 win over the v1 roles of PH-06):
// the header sits on `background`, where only `on-background-text` carries
// small text in every theme (on Clay `text-primary` and `text-secondary`
// fail VTG-01 on `background`, and `on-background-text-secondary` is for
// large text only). So title and subtitle are both `on-background-text`;
// the hierarchy comes from the type roles `title` and `body-sm`.

import 'package:bluehesab_mini/design/layout/window_class.dart';
import 'package:bluehesab_mini/design/text/app_text.dart';
import 'package:bluehesab_mini/design/theme/app_colors.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:flutter/widgets.dart';

/// What the page gives its header (CM-02 names; 7-15).
class PageHeaderVM {
  /// Creates the header values.
  const PageHeaderVM({required this.title, this.subtitle});

  /// Page title; one line with «…», full text in Semantics (PG-02). In
  /// Expanded and Large `TopBar` draws it (TB-01).
  final String title;

  /// Ready-made subtitle, e.g. the Home date in `date-weekday` (HM-01);
  /// one line with «…».
  final String? subtitle;
}

/// The first part of every page (PG-01): a bar in Compact and Medium, a row
/// in Expanded and Large that exists only when it has something to show.
class PageHeader extends StatelessWidget {
  /// Creates the header for [vm].
  const PageHeader({super.key, required this.vm});

  /// Title and subtitle.
  final PageHeaderVM vm;

  /// Key of the Compact/Medium bar (tests: table 7-15-b).
  static const Key barKey = Key('page-header-bar');

  /// Key of the Expanded/Large row (tests: table 7-15-b).
  static const Key rowKey = Key('page-header-row');

  @override
  Widget build(BuildContext context) {
    final WindowClass window = WindowClass.of(context);
    final TokenColors c = context.colors;
    final double pad = window.layout.pagePadding;
    final String? subtitle = vm.subtitle;

    if (window.hasTopBar) {
      // PG-02, PH-03: only the subtitle row; nothing at all without one.
      if (subtitle == null) {
        return const SizedBox.shrink();
      }
      return ColoredBox(
        color: c.background,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: pad,
            end: pad,
            top: DesignTokens.space4,
          ),
          child: SizedBox(
            key: rowKey,
            width: double.infinity,
            child: _Subtitle(subtitle, color: c.onBackgroundText),
          ),
        ),
      );
    }

    // PH-02: a fixed bar under the top inset, at least `topbar-height`,
    // growing with the text scale (CM-07, table 7-15-b).
    return ColoredBox(
      color: c.background,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: MediaQuery.viewPaddingOf(context).top,
          start: pad,
          end: pad,
        ),
        child: ConstrainedBox(
          key: barKey,
          constraints:
              const BoxConstraints(minHeight: DesignTokens.topbarHeight),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Title(vm.title, color: c.onBackgroundText),
                if (subtitle != null)
                  _Subtitle(subtitle, color: c.onBackgroundText),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The title: one line with «…», one Semantics node with `header: true`
/// and the full text (PH-07).
class _Title extends StatelessWidget {
  const _Title(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        header: true,
        label: text,
        child: ExcludeSemantics(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: context.text.title.copyWith(color: color),
          ),
        ),
      );
}

/// The subtitle: one line with «…», its own Semantics node after the title
/// with the full text (PH-07).
class _Subtitle extends StatelessWidget {
  const _Subtitle(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: text,
        child: ExcludeSemantics(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: context.text.bodySm.copyWith(color: color),
          ),
        ),
      );
}
