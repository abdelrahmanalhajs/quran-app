import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/state/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('first launch has no last-read data', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsProvider();
    await s.load();
    expect(s.lastReadSurah, isNull);
    expect(s.lastReadAyah, isNull);
  });

  test('last-read surah, page and ayah survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsProvider();
    await s.load();
    await s.setLastRead(18, 293, ayah: 10);
    final relaunched = SettingsProvider();
    await relaunched.load();
    expect(relaunched.lastReadSurah, 18);
    expect(relaunched.lastReadPage, 293);
    expect(relaunched.lastReadAyah, 10);
  });

  test('a save without an ayah clears the stale one', () async {
    SharedPreferences.setMockInitialValues({});
    final s = SettingsProvider();
    await s.load();
    await s.setLastRead(18, 293, ayah: 10);
    await s.setLastRead(19, 305);
    expect(s.lastReadAyah, isNull);
    final relaunched = SettingsProvider();
    await relaunched.load();
    expect(relaunched.lastReadAyah, isNull);
  });

  test('data saved by an older version still loads', () async {
    SharedPreferences.setMockInitialValues(
      {'last_read_surah': 2, 'last_read_page': 10},
    );
    final s = SettingsProvider();
    await s.load();
    expect(s.lastReadSurah, 2);
    expect(s.lastReadAyah, isNull);
  });
}
