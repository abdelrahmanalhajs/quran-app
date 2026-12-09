import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/ayah_of_day.dart';
import 'package:quran_app/core/services/ayah_widget.dart';
import 'package:quran_app/models/ayah.dart';
import 'package:quran_app/models/surah.dart';

void main() {
  test('widget payload passes the ayah text through unchanged', () {
    final surah = SurahSummary(
      number: 112,
      nameAr: 'الإخلاص',
      englishName: 'Al-Ikhlas',
      englishNameTranslation: 'Sincerity',
      numberOfAyahs: 4,
      revelationType: 'Meccan',
    );
    final ayah = Ayah(
      number: 6222,
      numberInSurah: 1,
      textAr: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
      textEn: 'Say, He is Allah, One.',
      surahNumber: 112,
      page: 604,
      juz: 30,
      hizbQuarter: 240,
      sajda: false,
    );
    final d = DailyAyah(surah, [ayah]);
    final p = ayahWidgetPayload(d, DateTime(2026, 12, 9));
    expect(p['ayah_text_ar'], d.textAr);
    expect(p['ayah_text_en'], 'Say, He is Allah, One.');
    expect(p['ayah_ref_en'], 'Al-Ikhlas 112:1');
    expect(p['ayah_ref_ar'], d.refAr);
    expect(p['ayah_day'], '2026-12-9');
  });
}
