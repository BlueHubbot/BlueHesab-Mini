// T-108: the typed way from a destination to its titles (ND-03, KN-06).
//
// - Texts come only from the generated catalog (`CopyFa.nav*`, T-107;
//   table 5-1 through KN-01), never from literals here (CM-10).
// - Full title: sidebar, header, More. Short title: bottom-bar label only
//   (ND-03).
// - An exhaustive switch: adding a destination (ND-02, by ADR) fails to
//   compile until its titles exist.

import 'package:bluehesab_mini/app/navigation/destination_catalog.dart';
import 'package:bluehesab_mini/design/copy/copy_catalog.g.dart';

/// The full title of [id] (`nav.<id>.title`; ND-03).
String destinationTitle(DestinationId id) => switch (id) {
      DestinationId.home => CopyFa.navHomeTitle,
      DestinationId.accounting => CopyFa.navAccountingTitle,
      DestinationId.budget => CopyFa.navBudgetTitle,
      DestinationId.tasks => CopyFa.navTasksTitle,
      DestinationId.health => CopyFa.navHealthTitle,
      DestinationId.car => CopyFa.navCarTitle,
      DestinationId.markets => CopyFa.navMarketsTitle,
      DestinationId.assistant => CopyFa.navAssistantTitle,
      DestinationId.reports => CopyFa.navReportsTitle,
      DestinationId.settings => CopyFa.navSettingsTitle,
    };

/// The short title of [id] (`nav.<id>.short`; bottom-bar label, ND-03).
String destinationShortTitle(DestinationId id) => switch (id) {
      DestinationId.home => CopyFa.navHomeShort,
      DestinationId.accounting => CopyFa.navAccountingShort,
      DestinationId.budget => CopyFa.navBudgetShort,
      DestinationId.tasks => CopyFa.navTasksShort,
      DestinationId.health => CopyFa.navHealthShort,
      DestinationId.car => CopyFa.navCarShort,
      DestinationId.markets => CopyFa.navMarketsShort,
      DestinationId.assistant => CopyFa.navAssistantShort,
      DestinationId.reports => CopyFa.navReportsShort,
      DestinationId.settings => CopyFa.navSettingsShort,
    };
