// T-078 widget tests of the Style Guide `PageHeader` subsection (table
// 10-3-a row `PageHeader`; SG-05, SG-06, SG-07; 7-15 tables a and b; PH-02,
// PH-03, PH-08, PH-09 c; HM-01, HMX-02; DS-01, DS-05).

import 'dart:io';

import 'package:bluehesab_mini/app/formatter_words_fa.dart';
import 'package:bluehesab_mini/core/format/date_formatter.dart';
import 'package:bluehesab_mini/core/format/number_formatter.dart';
import 'package:bluehesab_mini/design/components/page_header.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';
import 'package:bluehesab_mini/design/tokens/design_tokens.g.dart';
import 'package:bluehesab_mini/fixtures/app_fixtures.dart';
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

/// The `PageHeader` row of table 10-3-a, read from the spec file itself.
String _table103aPageHeaderRow() {
  final String spec =
      File('docs/design/ui-spec/10-style-guide-and-fixtures.md')
          .readAsStringSync();
  final List<String> rows = spec
      .split('\n')
      .where((String l) => l.startsWith('| `PageHeader` |'))
      .toList();
  expect(rows, hasLength(1), reason: 'one PageHeader row in table 10-3-a');
  return rows.single;
}

const String _bar = 'sg.PageHeader.barSubtitle.normal';
const String _row = 'sg.PageHeader.rowSubtitle.normal';
const String _worst = 'sg.PageHeader.longTitleScale2.worst';

/// DS-01 Compact reference width.
double _compactWidth() => sgViewport('compact').width.toDouble();

void main() {
  test('table 10-3-a texts: «امروز» is HMX-02, «شنبه ۲ آبان» is the DS-01 '
      'day in date-weekday, the worst title is byte for byte', () {
    final String row = _table103aPageHeaderRow();
    expect(row, contains('«${CopyFa.hmx02Title}»'));
    expect(row, contains('«$sgPageHeaderWorstTitle»'));
    final String date = formatDateWeekday(sgToday(),
        digits: DigitSet.persian, words: formatterWordsFa());
    expect(row, contains('«$date»'));
    expect(date, 'شنبه ۲ آبان');
  });

  testWidgets('normal: Compact bar with title and subtitle (HM-01, PH-02)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await tester.ensureVisible(_key(_bar));
    expect(_in(_bar, find.byKey(PageHeader.barKey)), findsOneWidget);
    expect(_in(_bar, find.text(CopyFa.hmx02Title)), findsOneWidget);
    expect(_in(_bar, find.text('شنبه ۲ آبان')), findsOneWidget);
    final Size bar = tester.getSize(_in(_bar, find.byKey(PageHeader.barKey)));
    // Table 7-15-b «نوار با زیرعنوان» at s = 1.0; bar width = DS-01 Compact
    // minus the two Compact page paddings.
    expect(bar.height, DesignTokens.topbarHeight);
    expect(bar.width,
        _compactWidth() - 2 * DesignTokens.layoutCompact.pagePadding);
    expect(tester.takeException(), isNull);
  });

  testWidgets('normal: Expanded row with the subtitle only (PH-03, PG-02)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await tester.ensureVisible(_key(_row));
    expect(_in(_row, find.byKey(PageHeader.rowKey)), findsOneWidget);
    expect(_in(_row, find.byKey(PageHeader.barKey)), findsNothing);
    expect(_in(_row, find.text(CopyFa.hmx02Title)), findsNothing);
    expect(_in(_row, find.text('شنبه ۲ آبان')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SGX-05 Latin digits reach the date subtitle (DS-05, NM-01)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.latin');
    expect(_in(_bar, find.text('شنبه 2 آبان')), findsOneWidget);
    expect(_in(_bar, find.text('شنبه ۲ آبان')), findsNothing);
  });

  testWidgets('worst: long title at scale 2.0 is one line with «…» in the '
      'Compact bar (PH-08, PH-09 c, table 7-15-b)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const StyleGuideApp());
    await _tap(tester, 'sg.control.worst');
    await tester.ensureVisible(_key(_worst));
    expect(_key(_bar), findsNothing);
    expect(_key(_row), findsNothing);
    final Finder title = _in(_worst, find.text(sgPageHeaderWorstTitle));
    expect(title, findsOneWidget);
    final RenderParagraph p = tester.renderObject<RenderParagraph>(title);
    expect(p.maxLines, 1);
    expect(p.overflow, TextOverflow.ellipsis);
    expect(p.didExceedMaxLines, isTrue);
    final Size bar =
        tester.getSize(_in(_worst, find.byKey(PageHeader.barKey)));
    // Table 7-15-b «نوار بدون زیرعنوان» at s = 2.0: 68.
    expect(bar.height, 68);
    expect(bar.width,
        _compactWidth() - 2 * DesignTokens.layoutCompact.pagePadding);
    expect(tester.takeException(), isNull);
  });
}
