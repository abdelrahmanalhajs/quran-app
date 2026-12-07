import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:quran_app/screens/home/start_menu_screen.dart';
import 'package:quran_app/state/settings_provider.dart';

void main() {
  testWidgets('start menu tiles are buttons a screen reader can activate', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SettingsProvider(),
        child: const MaterialApp(home: StartMenuScreen()),
      ),
    );

    // Without EasyLocalization, tr() returns the keys themselves.
    for (final label in ['nav.quran', 'nav.prayer', 'nav.athkar']) {
      final data = tester
          .getSemantics(find.bySemanticsLabel(label))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue, reason: label);
    }
    handle.dispose();
  });
}
