import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../services/music/music_service.dart';
import '../../../services/subsonic/subsonic_types.dart';
import '../../../services/audio/audio_service.dart';

class LibraryController extends GetxController {
  final RxList<Playlist> playlists = <Playlist>[].obs;
  final RxList<Song> favoriteSongs = <Song>[].obs;
  final RxBool isLoading = true.obs;

  late final MusicService _music;

  @override
  void onInit() {
    super.onInit();
    try {
      _music = Get.find<MusicService>();
    } catch (e) {
      debugPrint('Error getting MusicService: $e');
    }
    loadData();
  }

  Future<void> loadData({bool forceRefresh = false}) async {
    try {
      isLoading.value = true;
      playlists.value = await _music.getPlaylists(forceRefresh: forceRefresh);
    } catch (e) {
      debugPrint('Error loading playlists: $e');
      if (playlists.isEmpty) playlists.value = [];
    } finally {
      isLoading.value = false;
    }
  }

  String getCoverUrl(String id) => _music.getCoverArtUrl(id, 300);

  void enqueue(dynamic item) async {
    List<Song> songs;
    if (item is Playlist) {
      final Playlist? playlist = await _music.getPlaylist(item.id);
      songs = playlist?.songs ?? [];
    } else if (item is Song) {
      songs = [item];
    } else {
      return;
    }
    if (songs.isNotEmpty) {
      Get.find<AudioService>().play(songs);
    }
  }

  Future<void> createPlaylist(String name) async {
    await _music.createPlaylist(name);
    await loadData(forceRefresh: true);
  }

  Future<bool> addSongToPlaylist(Song song, Playlist playlist) async {
    if (await _music.addSongToPlaylist(playlist.id, song.id)) {
      await loadData(forceRefresh: true);
      return true;
    }
    return false;
  }

  Future<void> loadFavorites() async {
    try {
      favoriteSongs.value = await _music.getStarred();
    } catch (e) {
      debugPrint('Error loading favorites: $e');
    }
  }
}
