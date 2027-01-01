import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../routes/app_pages.dart';
import '../../../services/music/music_service.dart';
import '../../../services/subsonic/subsonic_types.dart';
import '../../../theme/app_theme.dart';

class HomeController extends GetxController {
  final RxList<Song> discoverItems = <Song>[].obs;
  final RxList<Song> recentlyPlayedItems = <Song>[].obs;
  final RxList<Song> recentlyAddedItems = <Song>[].obs;
  final RxBool isLoading = true.obs;

  late final MusicService _music = Get.find<MusicService>();

  @override
  void onInit() {
    super.onInit();
    loadData();
    _runDiffSync();
  }

  void loadData() async {
    // Only show the loader when there is nothing to display yet.
    isLoading.value = recentlyAddedItems.isEmpty;
    try {
      await _loadFromLocal();
      if (recentlyAddedItems.length < 5) {
        await _seedFromRemote();
        await _loadFromLocal();
      }
    } catch (e) {
      debugPrint('Home: Error in loadData: $e');
    }
    isLoading.value = false;
  }

  /// Fire-and-forget differential sync. Refreshes home data silently when done.
  Future<void> _runDiffSync() async {
    await _music.syncDiff();
    await _loadFromLocal();
  }

  Future<void> _loadFromLocal() async {
    discoverItems.value = await _music.getRandomSongs(10);
    recentlyPlayedItems.value = await _music.getRecentlyPlayedSongs(10);
    recentlyAddedItems.value = await _music.getRecentlyAddedSongs(10);
  }

  Future<void> _seedFromRemote() async {
    try {
      final songs = await _music.getRandomSongs(20);
      for (final song in songs) {
        await _music.insertSong(song);
      }
    } catch (e) {
      debugPrint('Home: Seeding failed: $e');
    }
  }

  Future<void> generateMix() async {
    await _music.generateMix();
    if (_music.isGeneratingMix.value) return;

    if (discoverItems.isEmpty && recentlyAddedItems.isEmpty) {
      Get.snackbar(
        'Mix',
        'Pas assez de données — écoute quelques morceaux d\'abord.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.secondary,
        colorText: AppTheme.surface,
        duration: const Duration(seconds: 3),
        icon: const Icon(Icons.info_outline_rounded, color: AppTheme.surface),
      );
      return;
    }

    // Charger le mix depuis la DB et ouvrir son détail
    final mix = await _music.getPlaylist(MusicService.mixId);
    if (mix != null) {
      Get.toNamed(Routes.detail, arguments: mix);
    } else {
      Get.snackbar(
        'Mix généré',
        'Visible dans ta Library.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.primary,
        colorText: AppTheme.surface,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.auto_awesome_rounded, color: AppTheme.surface),
      );
    }
  }

  RxBool get isGeneratingMix => _music.isGeneratingMix;

  String getCoverUrl(String id) => _music.getCoverArtUrl(id, 300);
}
