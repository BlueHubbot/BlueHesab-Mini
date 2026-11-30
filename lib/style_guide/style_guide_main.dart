// Entry point of the Style Guide web demo (T-010; SG-02, ADR-0009 web demo).
//
// Built with `flutter build web -t lib/style_guide/style_guide_main.dart`
// by `.github/workflows/pages.yml`. Kept apart from `lib/main.dart` so the
// release app never reaches this folder or `lib/fixtures/`
// (ADVISOR_REPLY-006 follow-up, SE-15).

import 'package:flutter/material.dart';

import 'style_guide_page.dart';

void main() {
  runApp(const StyleGuideApp());
}

/// Root of the Style Guide demo.
class StyleGuideApp extends StatelessWidget {
  /// Creates the demo app.
  const StyleGuideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: StyleGuidePage(),
    );
  }
}
