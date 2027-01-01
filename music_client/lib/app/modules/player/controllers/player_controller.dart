import 'package:audio_service/audio_service.dart' hide AudioService;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_client/app/services/subsonic/subsonic_types.dart';
import '../../../services/music/music_service.dart';
import '../../../services/audio/audio_service.dart';
import '../../../routes/app_pages.dart';

class PlayerController extends GetxController {
  final AudioService audioService = Get.find<AudioService>();
  final MusicService _music = Get.find<MusicService>();

  final RxBool isStarred = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadStarred();
    ever(audioService.currentMediaItem, (_) => _loadStarred());
  }

  Future<void> _loadStarred() async {
    final id = songId;
    final starred = id.isNotEmpty && await _music.isStarred(id);
    // The track may have changed while the DB was being read.
    if (id == songId) isStarred.value = starred;
  }

  Future<void> toggleStar() async {
    final id = songId;
    if (id.isEmpty || id == 'null') return;
    final star = !isStarred.value;
    try {
      await (star ? _music.star(id) : _music.unstar(id));
      if (id == songId) isStarred.value = star;
    } catch (e) {
      debugPrint('Error updating favorite: $e');
    }
  }

  // Delegate properties to audio service
  RxBool get isPlaying => audioService.isPlaying;
  Rx<Duration> get duration => audioService.duration;
  Rx<Duration> get position => audioService.position;
  Rx<LoopMode> get loopMode => audioService.loopMode;
  RxBool get shuffleModeEnabled => audioService.shuffleModeEnabled;
  Rx<MediaItem?> get currentMediaItem => audioService.currentMediaItem;
  RxInt get currentIndex => audioService.currentIndex;
  RxList<MediaItem> get queue => audioService.queue;

  // Delegate methods to audio service
  void playSongByIndex(int index) => audioService.playSongByIndex(index);
  void togglePlay() => audioService.togglePlay();
  void seekTo(Duration position) => audioService.seekTo(position);
  void skipToNext() => audioService.skipToNext();
  void skipToPrevious() => audioService.skipToPrevious();
  void toggleShuffle() => audioService.toggleShuffle();
  void changeRepeatMode() => audioService.changeRepeatMode();

  /// Navigate to artist songs (resolved from local DB)
  void searchArtist() {
    final artistId = songArtistId;
    if (artistId.isEmpty || artistId == 'null') return;
    final artist = Artist(
      id: artistId,
      name: songArtist,
      albumCount: 0,
      albums: [],
    );
    Get.toNamed(Routes.detail, arguments: artist);
  }

  /// Navigate to album songs (resolved from local DB)
  void searchAlbum() {
    final albumId = songAlbumId;
    if (albumId.isEmpty || albumId == 'null') return;
    final album = Album(
      id: albumId,
      name: songAlbum,
      artistId: songArtistId,
      artist: songArtist,
      songCount: 0,
      duration: 0,
      songs: [],
    );
    Get.toNamed(Routes.detail, arguments: album);
  }

  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  void suggest() => audioService.suggest();

  String get songTitle => currentMediaItem.value?.title ?? 'Aucune chanson';
  String get songArtist => currentMediaItem.value?.artist ?? 'Artiste inconnu';
  String get songAlbum => currentMediaItem.value?.album ?? 'Album inconnu';
  String get songAlbumId =>
      currentMediaItem.value?.extras?['albumId']?.toString() ?? '';
  String get songArtistId =>
      currentMediaItem.value?.extras?['artistId']?.toString() ?? '';
  String get songId => currentMediaItem.value?.id ?? '';
}
