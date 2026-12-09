import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../ayah_of_day.dart';

/// The key/value payload the Android "Prayer + Ayah" widget reads.
/// Kept free of platform calls so it can be unit-tested.
@visibleForTesting
Map<String, String> ayahWidgetPayload(DailyAyah d, DateTime day) {
  return {
    'ayah_text_ar': d.textAr,
    'ayah_ref_ar': d.refAr,
    'ayah_text_en': d.textEn,
    'ayah_ref_en': d.refEn,
    'ayah_day': '${day.year}-${day.month}-${day.day}',
  };
}

/// Pushes today's ayah of the day (the same passage as the Quran tab, see
/// [dailyAyahFor]) to the home-screen widget. Text is passed through
/// unchanged; truncation is done by the native layout with an ellipsis.
class AyahWidget {
  static const _androidProvider = 'PrayerAyahWidgetProvider';

  static Future<void> update({required bool arabic}) async {
    if (kIsWeb) return;
    try {
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, now.day);
      final d = await dailyAyahFor(day);
      for (final e in ayahWidgetPayload(d, day).entries) {
        await HomeWidget.saveWidgetData(e.key, e.value);
      }
      await HomeWidget.saveWidgetData('ayah_lang', arabic ? 'ar' : 'en');
      await HomeWidget.updateWidget(androidName: _androidProvider);
    } catch (_) {
      // No widget added / platform without home widgets — ignore.
    }
  }
}
