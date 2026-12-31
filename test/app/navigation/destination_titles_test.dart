// T-108: the typed destination titles equal the catalog keys of T-106
// (`titleKey`, `shortTitleKey`) in design/copy/copy_fa.json (ND-03, KN-06).

import 'dart:convert';
import 'dart:io';

import 'package:bluehesab_mini/app/navigation/destination_catalog.dart';
import 'package:bluehesab_mini/app/navigation/destination_titles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final Map<String, Object?> catalog = (jsonDecode(
          File('design/copy/copy_fa.json').readAsStringSync())
      as Map<String, Object?>)['keys']! as Map<String, Object?>;

  for (final Destination d in destinationCatalog) {
    test('${d.key}: title and short title equal the catalog (ND-03)', () {
      expect(destinationTitle(d.id), catalog[d.titleKey]);
      expect(destinationShortTitle(d.id), catalog[d.shortTitleKey]);
    });
  }

  test('every destination of the enum has both titles', () {
    for (final DestinationId id in DestinationId.values) {
      expect(destinationTitle(id), isNotEmpty);
      expect(destinationShortTitle(id), isNotEmpty);
    }
  });
}
