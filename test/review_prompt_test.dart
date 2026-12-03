import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/services/review_prompt.dart';

void main() {
  final now = DateTime(2026, 12, 2, 12);
  bool ok({
    DateTime? firstSeen,
    DateTime? lastAsked,
    bool khatma = false,
    int streak = 0,
    bool audio = false,
  }) =>
      ReviewPromptPolicy.isEligible(
        now: now,
        firstSeen: firstSeen ?? now.subtract(const Duration(days: 30)),
        lastAsked: lastAsked,
        khatmaJustCompleted: khatma,
        streak: streak,
        audioPlaying: audio,
      );

  test('needs a khatma or a 7-day streak', () {
    expect(ok(), isFalse);
    expect(ok(streak: 6), isFalse);
    expect(ok(streak: 7), isTrue);
    expect(ok(khatma: true), isTrue);
  });

  test('never while audio is playing', () {
    expect(ok(khatma: true, audio: true), isFalse);
  });

  test('not in the first 3 days after install', () {
    expect(
      ok(khatma: true, firstSeen: now.subtract(const Duration(days: 2))),
      isFalse,
    );
    expect(
      ok(khatma: true, firstSeen: now.subtract(const Duration(days: 3))),
      isTrue,
    );
    expect(
      ReviewPromptPolicy.isEligible(
        now: now,
        firstSeen: null,
        lastAsked: null,
        khatmaJustCompleted: true,
        streak: 0,
        audioPlaying: false,
      ),
      isFalse,
    );
  });

  test('at most once per 120 days', () {
    expect(
      ok(khatma: true, lastAsked: now.subtract(const Duration(days: 119))),
      isFalse,
    );
    expect(
      ok(khatma: true, lastAsked: now.subtract(const Duration(days: 120))),
      isTrue,
    );
  });
}
