import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Why a store-rating prompt might be shown.
enum ReviewTrigger { khatmaCompleted, streak }

/// Pure eligibility rule for asking for a store rating (no I/O, so it is
/// unit-testable with a fake clock).
///
/// Ask only after a completed khatma or a 7-day streak, never during the
/// first 3 days after install, never more than once per 120 days, and never
/// while audio is playing.
class ReviewPromptPolicy {
  static const minStreak = 7;
  static const minInstallAge = Duration(days: 3);
  static const cooldown = Duration(days: 120);

  static bool isEligible({
    required DateTime now,
    required DateTime? firstSeen,
    required DateTime? lastAsked,
    required bool khatmaJustCompleted,
    required int streak,
    required bool audioPlaying,
  }) {
    if (audioPlaying) return false;
    if (!khatmaJustCompleted && streak < minStreak) return false;
    if (firstSeen == null || now.difference(firstSeen) < minInstallAge) {
      return false;
    }
    if (lastAsked != null && now.difference(lastAsked) < cooldown) {
      return false;
    }
    return true;
  }
}

/// Requests the native in-app review sheet when [ReviewPromptPolicy] allows.
/// Uses the OS API only (no custom "rate us" gate), and silently skips on any
/// failure (quota exhausted, offline, unsupported platform).
class ReviewPrompt {
  ReviewPrompt._();
  static final instance = ReviewPrompt._();

  static const _kFirstSeen = 'rv_first_seen';
  static const _kLastAsked = 'rv_last_asked';

  /// Records the first launch date; call once at startup.
  Future<void> recordFirstSeen() async {
    final p = await SharedPreferences.getInstance();
    if (p.getString(_kFirstSeen) == null) {
      await p.setString(_kFirstSeen, DateTime.now().toIso8601String());
    }
  }

  /// Returns true if the sheet was requested.
  Future<bool> maybeRequest({
    required bool khatmaJustCompleted,
    required int streak,
    required bool audioPlaying,
    bool forceForDebug = false,
  }) async {
    if (kIsWeb) return false;
    try {
      final p = await SharedPreferences.getInstance();
      final eligible = forceForDebug ||
          ReviewPromptPolicy.isEligible(
            now: DateTime.now(),
            firstSeen: DateTime.tryParse(p.getString(_kFirstSeen) ?? ''),
            lastAsked: DateTime.tryParse(p.getString(_kLastAsked) ?? ''),
            khatmaJustCompleted: khatmaJustCompleted,
            streak: streak,
            audioPlaying: audioPlaying,
          );
      if (!eligible) return false;
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return false;
      // Record before requesting so a crash/quota issue can't cause a re-ask.
      await p.setString(_kLastAsked, DateTime.now().toIso8601String());
      await review.requestReview();
      return true;
    } catch (_) {
      return false;
    }
  }
}
