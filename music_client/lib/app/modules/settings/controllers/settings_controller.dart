import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../routes/app_pages.dart';
import '../../../services/downloader/downloader_service.dart';
import '../../../services/subsonic/subsonic_service.dart';
import '../../../services/music/music_service.dart';
class SettingsController extends GetxController {
  // Server settings
  final RxString primaryServerUrl = ''.obs;
  final RxString secondaryServerUrl = ''.obs;
  final RxString login = ''.obs;
  final RxString password = ''.obs;

  // Optional downloader settings
  final RxString downloaderUrl = ''.obs;
  final RxString downloaderKey = ''.obs;
  final RxnBool downloaderOk = RxnBool();

  // Connection status
  RxBool get isConnected => _subsonicService.isConnected;
  final RxString serverVersion = ''.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isLoading = false.obs;

  // Sync status (from MusicService)
  RxBool get isSyncing => _musicService.isSyncing;
  RxInt get syncedSongsCount => _musicService.syncedSongsCount;
  RxInt get syncedPlaylistsCount => _musicService.syncedPlaylistsCount;
  RxString get lastSyncTime => _musicService.lastSyncTime;

  // Services
  late final SubsonicService _subsonicService = Get.find<SubsonicService>();
  late final MusicService _musicService = Get.find<MusicService>();
  late final DownloaderService _downloader = Get.find<DownloaderService>();

  @override
  void onInit() {
    super.onInit();
    downloaderUrl.value = _downloader.baseUrl.value;
    downloaderKey.value = _downloader.apiKey.value;
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Load settings from SharedPreferences
      primaryServerUrl.value = prefs.getString('primaryServerUrl') ?? '';
      login.value = prefs.getString('login') ?? '';
      password.value = prefs.getString('password') ?? '';
    } catch (e) {
      debugPrint('Error loading settings: $e');
      primaryServerUrl.value = '';
      login.value = '';
      password.value = '';
    }
  }

  Future<void> saveSettings() async {
    try {
      isLoading.value = true;

      final prefs = await SharedPreferences.getInstance();

      // Save settings to SharedPreferences
      await prefs.setString('primaryServerUrl', primaryServerUrl.value);
      await prefs.setString('login', login.value);
      await prefs.setString('password', password.value);
      await _downloader.save(downloaderUrl.value, downloaderKey.value);

      // Test connection with the new settings
      await testConnection();

      isLoading.value = false;

      Get.offAllNamed(Routes.navigation);
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Error saving settings: $e';
      debugPrint('Error saving settings: $e');
    }
  }

  Future<bool> testConnection() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Reinitialize the service with the current settings
      await _subsonicService.init(
        primaryServerUrl: primaryServerUrl.value,
        username: login.value,
        password: password.value,
      );

      // Update connection status
      serverVersion.value = _subsonicService.serverVersion.value;

      if (!isConnected.value) {
        errorMessage.value = _subsonicService.errorMessage.value;
      }

      isLoading.value = false;
      return isConnected.value;
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Connection error: $e';
      return false;
    }
  }

  /// Checks the downloader URL and API key currently typed in the form.
  Future<void> testDownloader() async {
    await _downloader.save(downloaderUrl.value, downloaderKey.value);
    downloaderOk.value = await _downloader.ping();
  }

  void updatePrimaryServerUrl(String url) {
    primaryServerUrl.value = url;
  }

  void updateLogin(String newLogin) {
    login.value = newLogin;
  }

  void updatePassword(String newPassword) {
    password.value = newPassword;
  }

  /// Sync full library
  Future<void> syncLibrary() async {
    await _musicService.syncLibrary();
  }

  /// Check if user is configured
  bool isUserConfigured() {
    return primaryServerUrl.value.isNotEmpty &&
        login.value.isNotEmpty &&
        password.value.isNotEmpty;
  }
}
