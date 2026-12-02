import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:provider/provider.dart';
import 'core/services/notification_service.dart';
import 'core/services/offline_recitations.dart';
import 'core/services/review_prompt.dart';
import 'core/theme/app_theme.dart';
import 'screens/home/home_shell.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'state/audio_provider.dart';
import 'state/navigation_provider.dart';
import 'state/prayer_provider.dart';
import 'state/hifz_provider.dart';
import 'state/quran_provider.dart';
import 'state/reading_plan_provider.dart';
import 'state/settings_provider.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  if (!kIsWeb) {
    await NotificationService.init();
    // Lets the OS show lock-screen / notification-center play-pause-seek
    // controls for the Quran audio player; has no effect on web.
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.abdelrahmanalhajs.quranapp.audio',
      androidNotificationChannelName: 'Quran audio playback',
      androidNotificationOngoing: true,
      // just_audio_background defaults this to 'mipmap/ic_launcher', which
      // doesn't exist here — the app's launcher resource is `launcher_icon`
      // (see flutter_launcher_icons in pubspec / AndroidManifest). With the
      // default, the media notification posted as soon as any audio plays
      // throws "Invalid notification (no valid small icon)" and crashes the
      // app — which is what happened the moment the athan/Quran audio
      // actually reached playback.
      androidNotificationIcon: 'mipmap/launcher_icon',
    );
    // Resolve the offline-recitations storage path up front so the audio
    // player can synchronously prefer a downloaded surah on every play.
    await OfflineRecitations.instance.warmUp();
  }

  await ReviewPrompt.instance.recordFirstSeen();

  final settings = SettingsProvider();
  await settings.load();

  // Constructed up front (rather than via the MultiProvider's lazy
  // `create:`) so it can also be handed to [NotificationService] below —
  // both need the exact same instance, since [JustAudioBackground] only
  // ever supports one live [AudioPlayer] for the whole app; see
  // [AudioProvider.playOneShot]'s doc comment.
  final audioProvider = AudioProvider();

  // Lets NotificationService switch tabs/sub-tabs on a notification tap
  // without any screen needing to hold its own navigator reference, and
  // play the full athan through the app's one shared audio player.
  NotificationService.navigatorKey = navigatorKey;
  NotificationService.audioProvider = audioProvider;

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      useOnlyLangCode: true,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider(create: (_) => QuranProvider()),
          ChangeNotifierProvider.value(value: audioProvider),
          ChangeNotifierProvider(create: (_) => PrayerProvider()),
          ChangeNotifierProvider(create: (_) => HomeNavigationProvider()),
          ChangeNotifierProvider(create: (_) => ReadingPlanProvider()),
          ChangeNotifierProvider(create: (_) => HifzProvider()),
        ],
        child: const QuranApp(),
      ),
    ),
  );
}

/// Android's default [MaterialScrollBehavior] wraps every scrollable in a
/// stretch-on-overscroll indicator that visually expands the page when you
/// scroll past its top/bottom edge — disabled app-wide here since it reads
/// as a glitch on a Mushaf page rather than a deliberate effect.
class _NoOverscrollBehavior extends MaterialScrollBehavior {
  const _NoOverscrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class QuranApp extends StatelessWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Quran',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      // Flutter cross-fades between light and dark themes over 200ms by
      // default. With every tab (incl. the heavy Mushaf pages) mounted in
      // the IndexedStack, that fade rebuilds the whole app each frame and
      // stutters, with text sitting at a low-contrast mid-grey along the
      // way — read as the text color "taking time" to follow the theme.
      // Switch instantly instead: white text on dark, black on light,
      // immediately.
      themeAnimationDuration: Duration.zero,
      scrollBehavior: const _NoOverscrollBehavior(),
      home: settings.onboardingDone
          ? const HomeShell()
          : const OnboardingScreen(),
      builder: (context, child) {
        return Listener(
          onPointerDown: (_) {
            if (!kIsWeb && NotificationService.isAthanPlaying) {
              NotificationService.stopAthan();
            }
          },
          child: child!,
        );
      },
    );
  }
}
