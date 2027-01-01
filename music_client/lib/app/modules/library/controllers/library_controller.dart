import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/music/music_service.dart';
import '../../../services/subsonic/subsonic_types.dart';
import '../../../services/audio/audio_service.dart';

class LibraryController extends GetxController {
  /// The user's own playlists first, then the public ones of other users.
  final RxList<Playlist> playlists = <Playlist>[].obs;

  /// Number of own playlists at the start of [playlists].
  int ownCount = 0;
  /// Group name by playlist id (local only).
  final RxMap<String, String> groups = <String, String>{}.obs;
  final RxSet<String> expandedGroups = <String>{}.obs;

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
      final all = await _music.getPlaylists(forceRefresh: forceRefresh);
      final prefs = await SharedPreferences.getInstance();
      final login = (prefs.getString('login') ?? '').toLowerCase();
      // Local mixes have no owner and belong to the user.
      bool isOwn(Playlist p) =>
          p.owner == null || p.owner!.toLowerCase() == login;
      final own = all.where(isOwn).toList();
      ownCount = own.length;
      groups.value = await _music.getPlaylistGroups();
      playlists.value = [...own, ...all.where((p) => !isOwn(p))];
    } catch (e) {
      debugPrint('Error loading playlists: $e');
      if (playlists.isEmpty) playlists.value = [];
    } finally {
      isLoading.value = false;
    }
  }

  /// Moves a playlist to [group], or out of its group when null.
  Future<void> setGroup(Playlist playlist, String? group) async {
    await _music.setPlaylistGroup(playlist.id, group);
    groups.value = await _music.getPlaylistGroups();
  }

  Future<void> renameGroup(String name, String newName) async {
    await _music.renamePlaylistGroup(name, newName);
    if (expandedGroups.remove(name)) expandedGroups.add(newName);
    groups.value = await _music.getPlaylistGroups();
  }

  /// Dissolves the group; its playlists go back to the main list.
  Future<void> deleteGroup(String name) async {
    await _music.deletePlaylistGroup(name);
    expandedGroups.remove(name);
    groups.value = await _music.getPlaylistGroups();
  }

  void toggleGroup(String name) {
    if (!expandedGroups.remove(name)) expandedGroups.add(name);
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
      favoriteSongs.value = await _music.getLocalStarred();
    }
  }
}
