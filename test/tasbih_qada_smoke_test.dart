import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/screens/athkar/tasbih_view.dart';
import 'package:quran_app/screens/prayer/qada_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(WidgetTester tester, Widget view, Locale locale) async {
  // Wide surface: the square test font is far wider than the real one.
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Translations are real asset files, so they load outside the fake clock.
  await tester.runAsync(() async {
    await tester.pumpWidget(
      EasyLocalization(
        key: UniqueKey(),
        supportedLocales: const [Locale('en'), Locale('ar')],
        path: 'assets/translations',
        startLocale: locale,
        saveLocale: false,
        child: Builder(
          builder: (context) => MaterialApp(
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: Scaffold(body: view),
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('Tasbih and Qada render without errors ($locale)', (t) async {
      SharedPreferences.setMockInitialValues({});
      await _pump(t, const TasbihView(), locale);
      expect(find.byType(DropdownButton<int>), findsOneWidget);
      expect(t.takeException(), isNull);

      await _pump(t, const QadaView(), locale);
      expect(find.byType(ListTile), findsNWidgets(5));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Qada count is saved and never goes below zero', (t) async {
    SharedPreferences.setMockInitialValues({});
    await _pump(t, const QadaView(), const Locale('en'));
    final prefs = await SharedPreferences.getInstance();
    final minus = find.widgetWithIcon(IconButton, Icons.remove).first;
    expect(t.widget<IconButton>(minus).onPressed, isNull);

    await t.tap(find.widgetWithIcon(IconButton, Icons.add).first);
    await t.pumpAndSettle();
    expect(prefs.getInt('qada_fajr'), 1);

    await t.tap(minus);
    await t.pumpAndSettle();
    expect(prefs.getInt('qada_fajr'), 0);
    expect(prefs.getInt('qada_made_up_total'), 1);
    expect(t.widget<IconButton>(minus).onPressed, isNull);
  });

  testWidgets('Tasbih counts a tap and keeps it', (t) async {
    SharedPreferences.setMockInitialValues({});
    await _pump(t, const TasbihView(), const Locale('en'));
    await t.tap(find.text('Tap to count'));
    await t.pump(const Duration(milliseconds: 200));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('tasbih_count_0'), 1);
    expect(prefs.getInt('tasbih_total_0'), 1);
  });
}
