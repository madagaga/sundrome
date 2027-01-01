import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../../../services/music/music_service.dart';
import '../../../services/subsonic/subsonic_types.dart';
import '../../../services/audio/audio_service.dart';

class DetailController extends GetxController {
  final RxList<Song> songs = <Song>[].obs;
  final RxList<Album> albums = <Album>[].obs;
  final RxBool isLoading = false.obs;
  final RxString coverArt = ''.obs;
  final RxString name = ''.obs;
  final RxString artist = ''.obs;
  final RxDouble scrollPosition = 0.0.obs;
  final RxBool showTitleInAppBar = false.obs;

  late final MusicService _music;
  final AudioService _audioService = Get.find<AudioService>();
  Object? _currentArgument;

  @override
  void onInit() {
    super.onInit();
    try {
      _music = Get.find<MusicService>();
    } catch (e) {
      debugPrint('Error getting MusicService: $e');
    }
  }

  void loadData(dynamic argument) async {
    _currentArgument = argument;
    isLoading.value = true;
    songs.value = [];
    albums.value = [];

    if (argument is Artist) {
      name.value = argument.name;
      coverArt.value = argument.coverArt ?? '';
      artist.value = '';
      albums.value = await _music.getAlbumsByArtist(argument.id);
    } else if (argument is Album) {
      name.value = argument.name;
      coverArt.value = argument.coverArt ?? '';
      artist.value = argument.artist ?? '';
      songs.value = await _music.getSongsByAlbum(argument.id);
    } else if (argument is Playlist) {
      final playlist = await _music.getPlaylist(argument.id) ?? argument;
      name.value = playlist.name;
      coverArt.value = playlist.coverArt ?? '';
      artist.value = '';
      songs.value = playlist.songs;
    } else if (argument is Map && argument['type'] == 'favorites') {
      name.value = 'Favoris';
      coverArt.value = '';
      artist.value = '';
      // Show the local list right away, then refresh it from the server.
      songs.value = await _music.getLocalStarred();
      if (songs.isNotEmpty) isLoading.value = false;
      try {
        final fresh = await _music.getStarred();
        // The user may have opened something else in the meantime.
        if (!identical(_currentArgument, argument)) return;
        songs.value = fresh;
      } catch (e) {
        debugPrint('Error refreshing favorites: $e');
        if (!identical(_currentArgument, argument)) return;
      }
    }

    isLoading.value = false;
  }

  String getCoverUrl(String coverId) => _music.getCoverArtUrl(coverId, 300);

  Future<void> enqueueAlbum(Album album) async {
    final albumSongs = await _music.getSongsByAlbum(album.id);
    _audioService.addToQueue(albumSongs);
  }

  void enqueueSong(Song song) => _audioService.addToQueue([song]);

  Future<void> playMultipleSongs(Song song) async {
    final index = songs.indexOf(song);
    await _audioService.play(songs, index: index);
  }

  void removeSongFromPlaylist(String playlistId, int songIndex) async {
    if (await _music.removeSongFromPlaylist(playlistId, songIndex)) {
      final playlist = await _music.getPlaylist(playlistId);
      songs.value = playlist?.songs ?? [];
    }
  }

  bool isPlaying(String songId) {
    return _audioService.isPlaying.value &&
        _audioService.currentMediaItem.value?.id == songId;
  }

  Future<void> deletePlaylist(Playlist playlist) async {
    await _music.deletePlaylist(playlist.id);
    Get.back();
  }

  Future<void> updatePlaylist(String playlistId, String name, bool isPublic) async {
    await _music.updatePlaylist(playlistId, name);
    this.name.value = name;
  }
}
