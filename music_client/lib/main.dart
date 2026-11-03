import 'package:audio_service/audio_service.dart' as pkg_audio;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/routes/app_pages.dart';
import 'app/theme/app_theme.dart';
import 'app/services/database/database_service.dart';
import 'app/services/downloader/downloader_service.dart';
import 'app/services/subsonic/subsonic_binding.dart';
import 'app/services/audio/audio_service.dart';
import 'app/services/audio/navidrome_audio_handler.dart';
import 'app/services/music/music_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Initialize audio handler with proper boundary handling for notification controls
  final audioHandler = await pkg_audio.AudioService.init<NavidromeAudioHandler>(
    builder: () => NavidromeAudioHandler(),
    config: const pkg_audio.AudioServiceConfig(
      androidNotificationChannelId: 'com.navidrome.music_client.channel.audio',
      androidNotificationChannelName: 'Music playback',
      androidNotificationOngoing: true,
      androidShowNotificationBadge: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'drawable/ic_stat_sundrome',
      fastForwardInterval: Duration(seconds: 10),
      rewindInterval: Duration(seconds: 10),
    ),
  );

  // Initialize database service FIRST (before other services)
  await Get.putAsync(() => DatabaseService().init());

  await Get.putAsync(() => DownloaderService().init(), permanent: true);

  SubsonicBinding().dependencies();
  Get.put(MusicService(), permanent: true);
  await Get.put(AudioService()).init(audioHandler);

  // Check if user is configured
  final prefs = await SharedPreferences.getInstance();
  final url = prefs.getString('primaryServerUrl') ?? '';
  final login = prefs.getString('login') ?? '';
  final password = prefs.getString('password') ?? '';

  final String initialRoute =
      (url.isNotEmpty && login.isNotEmpty && password.isNotEmpty)
          ? AppPages.INITIAL
          : Routes.SETTINGS;

  runApp(NavidromeClient(initialRoute: initialRoute));
}

class NavidromeClient extends StatelessWidget {
  final String initialRoute;

  const NavidromeClient({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'SunDrome',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.warmTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      initialRoute: initialRoute,
      getPages: AppPages.routes,
    );
  }
}
