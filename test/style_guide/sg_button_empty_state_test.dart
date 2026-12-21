// T-081 widget tests of the Style Guide `AppButton` and `EmptyState`
// subsections (table 10-3-a rows `Button` and `EmptyState`; SG-05, SG-06,
// SG-07; 7-2 variant and state tables, BU-03, BU-06, BU-10, CM-07; 7-12
// ST-05, table 7-12-b; HMX-01, HMX-04, STX-04, STX-05, AIX-04).

import 'dart:io';

import 'package:bluehesab_mini/design/components/app_button.dart';
import 'package:bluehesab_mini/design/components/feedback_state.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/style_guide/src/sg_components.dart';
import 'package:bluehesab_mini/style_guide/src/sg_samples_fa.dart';
import 'package:bluehesab_mini/style_guide/style_guide_main.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Finder _key(String k) => find.byKey(ValueKey<String>(k));

Finder _in(String sample, Finder f) =>
    find.descendant(of: _key(sample), matching: f);

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.tap(_key(key));
  await tester.pump();
}

String _spec(String path) => File(path).readAsStringSync();

/// The row of table 10-3-a whose first cell starts with [firstCell].
String _table103aRow(String firstCell) {
  final List<String> rows = _spec(
          'docs/design/ui-spec/10-style-guide-and-fixtures.md')
      .split('\n')
      .where((String l) => l.startsWith('| $firstCell'))
      .toList();
  expect(rows, hasLength(1), reason: '$firstCell row in table 10-3-a');
  return rows.single;
}

const String _primary = 'sg.AppButton.primary.normal';
const String _secondary = 'sg.AppButton.secondary.normal';
const String _disabled = 'sg.AppButton.disabled.normal';
const String _confirm = 'sg.AppButton.confirmW146Scale2.worst';
const String _clear = 'sg.AppButton.clearFiltersW146Scale2.worst';
const String _emptyMessage = 'sg.EmptyState.smallMessage.normal';
const String _emptyAction = 'sg.EmptyState.smallAction.normal';
const String _emptyWorst = 'sg.EmptyState.smallScale2.worst';

/// Table 7-12-b, small: one message line is 28 × s.
const double _messageLine = 28;

/// ST-05: Compact card content = 360 − 2 × 16 (page) − 2 × 16 (card).
double _cardContentWidth() =>
    sgViewport('compact').width.toDouble() -
    2 * DesignTokens.layoutCompact.pagePadding -
    2 * DesignTokens.space4;

AppButton _button(WidgetTester tester, String sample) =>
    tester.widget<AppButton>(_in(sample, find.byType(AppButton)));

void main() {
  test('table 10-3-a texts byte for byte: Button and EmptyState rows', () {
    final String button = _table103aRow('`Button`');
    expect(button, contains('«$sgButtonSubmit» (primary)'));
    expect(button, contains('«$sgButtonRetry» (secondary)'));
    expect(button, contains('«$sgButtonConfirmAndSubmit» (AIX-04)'));
    expect(button, contains('«$sgButtonClearFilters» (STX-05)'));
    expect(button, contains('عرض ۱۴۶'));
    expect(sgButtonWorstWidth, 146);
    // «تلاش دوباره» is the STX-04 label; «پاک کردن فیلترها» the STX-05
    // button (table 7-12-t).
    final String stx = _spec(
        'docs/design/ui-spec/07-components/7-12-empty-error-skeleton.md');
    expect(stx, contains('برچسب: «$sgButtonRetry»'));
    expect(stx, contains('«$sgButtonClearFilters»'));
    final String empty = _table103aRow('`EmptyState`');
    expect(empty, contains('HMX-01'));
  });

  group('AppButton (7-2)', () {
    testWidgets('normal: «ثبت» primary, «تلاش دوباره» secondary, «ثبت» '
        'disabled; md height 44 at s = 1.0 (BU-10)',
        (WidgetTester tester) async {
      await tester.pumpWidget(const StyleGuideApp());
      await tester.ensureVisible(_key(_disabled));
      final AppButton p = _button(tester, _primary);
      expect(p.label, sgButtonSubmit);
      expect(p.variant, AppButtonVariant.primary);
      expect(p.size, AppButtonSize.md);
      expect(p.onPressed, isNotNull);
      final AppButton s = _button(tester, _secondary);
      expect(s.label, sgButtonRetry);
      expect(s.variant, AppButtonVariant.secondary);
      expect(s.onPressed, isNotNull);
      final AppButton d = _button(tester, _disabled);
      expect(d.label, sgButtonSubmit);
      expect(d.onPressed, isNull);
      expect(d.disabledReason, isNull, reason: 'BU-06: only primary lg');
      for (final String k in <String>[_primary, _secondary, _disabled]) {
        expect(tester.getSize(_in(k, find.byKey(AppButton.shapeKey))).height,
            DesignTokens.controlMd,
            reason: k);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('normal: a tap on a sample runs nothing and throws nothing',
        (WidgetTester tester) async {
      await tester.pumpWidget(const StyleGuideApp());
      await tester.ensureVisible(_key(_primary));
      await tester.tap(_in(_primary, find.byKey(AppButton.shapeKey)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('worst: AIX-04 and STX-05 labels in 146 px at s = 2.0 wrap, '
        'never cut; the shape grows (BU-03, CM-07)',
        (WidgetTester tester) async {
      await tester.pumpWidget(const StyleGuideApp());
      await _tap(tester, 'sg.control.worst');
      expect(_key(_primary), findsNothing);
      for (final (String k, String label, AppButtonVariant v)
          in <(String, String, AppButtonVariant)>[
        (_confirm, sgButtonConfirmAndSubmit, AppButtonVariant.primary),
        (_clear, sgButtonClearFilters, AppButtonVariant.secondary),
      ]) {
        await tester.ensureVisible(_key(k));
        final AppButton b = _button(tester, k);
        expect(b.label, label);
        expect(b.variant, v);
        final Size shape =
            tester.getSize(_in(k, find.byKey(AppButton.shapeKey)));
        expect(shape.width, sgButtonWorstWidth, reason: k);
        final Finder text = _in(k, find.text(label));
        final RenderParagraph para = tester.renderObject<RenderParagraph>(text);
        expect(para.didExceedMaxLines, isFalse, reason: k);
        // Label line at s = 2.0 is 22 × 2 = 44; md vertical padding 2 × 8.
        final double lines = tester.getSize(text).height / 44;
        expect(lines, greaterThanOrEqualTo(2), reason: k);
        expect(shape.height, tester.getSize(text).height + 2 * DesignTokens.space2,
            reason: k);
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('EmptyState small (7-12)', () {
    testWidgets('normal: HMX-01 message only, in the Compact card width',
        (WidgetTester tester) async {
      await tester.pumpWidget(const StyleGuideApp());
      await tester.ensureVisible(_key(_emptyMessage));
      final EmptyState e =
          tester.widget<EmptyState>(_in(_emptyMessage, find.byType(EmptyState)));
      expect(e.size, StateSize.small);
      expect(e.vm.title, CopyFa.hmx01Budget);
      expect(_in(_emptyMessage, find.byType(AppButton)), findsNothing);
      final Size block =
          tester.getSize(_in(_emptyMessage, find.byType(EmptyState)));
      expect(block.width, _cardContentWidth());
      final double h = tester
          .getSize(_in(_emptyMessage, find.byKey(EmptyState.messageKey)))
          .height;
      expect(h % _messageLine, 0, reason: 'whole 28 px lines (7-12-b)');
      expect(block.height, h);
      expect(tester.takeException(), isNull);
    });

    testWidgets('normal: HMX-04 with «ساخت حساب» secondary md, space-3 gap',
        (WidgetTester tester) async {
      await tester.pumpWidget(const StyleGuideApp());
      await tester.ensureVisible(_key(_emptyAction));
      expect(_in(_emptyAction, find.text(CopyFa.hmx04Empty)), findsOneWidget);
      final AppButton b = _button(tester, _emptyAction);
      expect(b.label, CopyFa.hmx04CreateAccount);
      expect(b.variant, AppButtonVariant.secondary);
      expect(b.size, AppButtonSize.md);
      final double msg = tester
          .getSize(_in(_emptyAction, find.byKey(EmptyState.messageKey)))
          .height;
      final double block = tester
          .getSize(_in(_emptyAction, find.byType(EmptyState)))
          .height;
      // Table 7-12-b formula, small: message + 12 + button (44 at s = 1.0).
      expect(block, msg + DesignTokens.space3 + DesignTokens.controlMd);
      expect(tester.takeException(), isNull);
    });

    testWidgets('worst: HMX-01 at s = 2.0 wraps in 56 px lines, no overflow '
        '(ST-05, CM-07)', (WidgetTester tester) async {
      await tester.pumpWidget(const StyleGuideApp());
      await _tap(tester, 'sg.control.worst');
      expect(_key(_emptyMessage), findsNothing);
      expect(_key(_emptyAction), findsNothing);
      await tester.ensureVisible(_key(_emptyWorst));
      final Finder text = _in(_emptyWorst, find.text(CopyFa.hmx01Budget));
      expect(text, findsOneWidget);
      expect(tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
          isFalse);
      final double h = tester
          .getSize(_in(_emptyWorst, find.byKey(EmptyState.messageKey)))
          .height;
      expect(h % (2 * _messageLine), 0, reason: 'whole 56 px lines');
      expect(h, greaterThanOrEqualTo(2 * 2 * _messageLine), reason: 'wraps');
      expect(tester.getSize(_in(_emptyWorst, find.byType(EmptyState))).width,
          _cardContentWidth());
      expect(tester.takeException(), isNull);
    });
  });
}
