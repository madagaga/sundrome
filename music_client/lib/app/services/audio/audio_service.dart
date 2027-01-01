import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import '../subsonic/subsonic_types.dart';
import '../music/music_service.dart';
import 'navidrome_audio_handler.dart';

class AudioService extends GetxService {
  static AudioService get to => Get.find<AudioService>();

  late NavidromeAudioHandler _handler;
  AudioPlayer get _player => _handler.player;

  // Observables essentiels
  final Rx<Duration> position = Duration.zero.obs;
  final Rx<Duration> duration = Duration.zero.obs;
  final RxInt currentIndex = 0.obs;

  final RxList<MediaItem> queue = <MediaItem>[].obs;
  final RxString errorMessage = ''.obs;

  // États dérivés directement du player
  final RxBool isPlaying = false.obs;
  final RxBool shuffleModeEnabled = false.obs;
  final Rx<LoopMode> loopMode = LoopMode.off.obs;

  late final MusicService _musicService = Get.find<MusicService>();

  // Chanson courante comme MediaItem
  Rx<MediaItem?> currentMediaItem = Rx<MediaItem?>(null);

  String? _scrobbledSongId;

  /// Queue entry being tracked. Compared by identity: the same song can be
  /// queued twice, and each entry is a separate listen.
  MediaItem? _trackedItem;

  /// Last position really reached in [_trackedItem].
  Duration _listenedPosition = Duration.zero;

  /// The player's index and sequence are briefly out of step during an edit.
  bool _editingQueue = false;

  Future<AudioService> init(NavidromeAudioHandler handler) async {
    _handler = handler;
    setupPlayerListeners();
    return this;
  }

  // Set up listeners for player state
  void setupPlayerListeners() {
    // Écouter les changements d'état de lecture
    _player.playingStream.listen((playing) {
      isPlaying.value = playing;
    });

    // Écouter les changements de mode aléatoire
    _player.shuffleModeEnabledStream.listen((enabled) {
      shuffleModeEnabled.value = enabled;
    });

    // Écouter les changements de mode de boucle
    _player.loopModeStream.listen((mode) {
      loopMode.value = mode;
    });

    // Position updates + Last.fm scrobble rule. Once per second is enough for
    // the mm:ss display and saves wake-ups during background playback.
    _player
        .createPositionStream(
          minPeriod: const Duration(seconds: 1),
          maxPeriod: const Duration(seconds: 1),
        )
        .listen((pos) {
      _syncTrack();
      position.value = pos;
      // When skipping, just_audio first reports 0 on the track being left.
      if (pos < const Duration(seconds: 1)) return;
      _listenedPosition = pos;
      // Back to the start (repeat one, previous): this is a new listen. Wide
      // enough for the one-second updates not to miss it.
      if (pos < const Duration(seconds: 4)) _scrobbledSongId = null;
      _maybeScrobble(pos);
    });

    // Duration updates
    _player.durationStream.listen((dur) {
      duration.value = dur ?? Duration.zero;
    });

    // Current index and MediaItem updates
    _player.currentIndexStream.listen((index) {
      if (index != null) currentIndex.value = index;
      _syncTrack();
    });

    _player.playerStateStream.listen((playerState) {
      if (playerState.processingState == ProcessingState.completed) {
        _player.stop();
      }
    });
  }

  void _maybeScrobble(Duration pos) {
    final songId = currentMediaItem.value?.id;
    if (songId == null || songId == _scrobbledSongId) return;
    final dur = duration.value;
    if (dur < const Duration(seconds: 30)) return;
    final threshold = dur * 0.5 < const Duration(minutes: 4)
        ? dur * 0.5
        : const Duration(minutes: 4);
    if (pos >= threshold) {
      _scrobbledSongId = songId;
      _musicService.scrobble(songId);
    }
  }

  /// Called on every playback event (buffering, seek...), but only a real track
  /// change counts as a skip or a new listen.
  void _syncTrack() {
    if (_editingQueue) return;
    final index = _player.playbackEvent.currentIndex;
    final sequence = _player.sequence;
    if (index == null || index >= sequence.length) return;
    final item = sequence[index].tag as MediaItem;
    if (identical(item, _trackedItem)) return;
    _trackedItem = item;
    debugPrint('AudioService: Current track changed to $index');
    _maybeRecordSkip(item.id);
    _scrobbledSongId = null;
    _listenedPosition = Duration.zero;
    currentMediaItem.value = item;
    _applyReplayGain(item.extras?['trackGain'] as double?);
  }

  // Player volume can only attenuate, so positive gains are capped at 1.0;
  // untagged songs play at full volume.
  void _applyReplayGain(double? gainDb) {
    final volume = gainDb == null ? 1.0 : pow(10, gainDb / 20).toDouble();
    _player.setVolume(min(volume, 1.0));
  }

  void _maybeRecordSkip(String? nextSongId) {
    final songId = currentMediaItem.value?.id;
    if (songId == null || songId == _scrobbledSongId) return;
    if (_listenedPosition < const Duration(seconds: 3)) return;
    _musicService.recordSkip(songId, previousSongId: nextSongId);
  }

  // Play a specific song by index
  Future<void> playSongByIndex(int index) async {
    if (index >= 0 && index < queue.length) {
      try {
        await _player.seek(Duration.zero, index: index);
        await _player.play();
      } catch (e) {
        errorMessage.value = 'Error playing track: $e';
      }
    }
  }

  // Add songs to the queue; [initialIndex] only applies to an empty player
  Future<void> addToQueue(List<Song> songs, {int? initialIndex}) async {
    if (songs.isEmpty) return;

    final List<MediaItem> newitems =
        songs.map((song) {
          return MediaItem(
            id: song.id,
            album: song.album,
            title: song.title,
            artist: song.artist,
            duration: Duration(seconds: song.duration),
            artUri: song.coverArt != null
                ? Uri.tryParse(_musicService.getCoverArtUrl(song.coverArt!, 300))
                : null,
            extras: {
              'artistId': song.artistId,
              'albumId': song.albumId,
              'coverArt': song.coverArt,
              'streamUrl': _musicService.getStreamUrl(song.id),
              'trackGain': song.trackGain,
            },
          );
        }).toList();

    // if player is playing add new items to the end of the current playlist
    if (_player.audioSource != null) {
      // remove all except current
      final current = _player.currentIndex ?? 0;
      _editingQueue = true;
      try {
        await _player.removeAudioSourceRange(0, current);

        await _player.addAudioSources(
          newitems
              .map(
                (mediaItem) => AudioSource.uri(
                  Uri.parse(_musicService.getStreamUrl(mediaItem.id)),
                  tag: mediaItem,
                ),
              )
              .toList(),
        );
      } finally {
        _editingQueue = false;
      }
    } else {
      // if player is not playing and has no audio source, set the entire playlist
      await _player.setAudioSources(
        newitems
            .map(
              (mediaItem) => AudioSource.uri(
                Uri.parse(_musicService.getStreamUrl(mediaItem.id)),
                tag: mediaItem,
              ),
            )
            .toList(),
        initialIndex: initialIndex,
      );
    }

    // update the observable queue with real audio sources from player
    queue.value =
        _player.sequence.map((source) => source.tag as MediaItem).toList();
  }

  Future<void> play(List<Song> songs, {int? index}) async {
    debugPrint('Playing song list of size: ${songs.length}');

    queue.clear();
    _player.audioSources.clear();
    await addToQueue(songs, initialIndex: index);
    if (queue.length == 1) {
      suggest();
    }
    await _player.play();
  }

  // Toggle play/pause
  void togglePlay() {
    if (_player.playing) {
      _player.pause();
    } else {
      _player.play();
    }
  }

  // Seek to position
  void seekTo(Duration position) {
    // Move the slider right away instead of waiting for the next tick.
    this.position.value = position;
    _player.seek(position);
  }

  void skipToNext() => _handler.skipToNext();

  void skipToPrevious() => _handler.skipToPrevious();

  // Toggle shuffle mode
  void toggleShuffle() {
    _player.setShuffleModeEnabled(!_player.shuffleModeEnabled);
  }

  // Change repeat mode
  void changeRepeatMode() {
    LoopMode nextMode;

    switch (_player.loopMode) {
      case LoopMode.off:
        nextMode = LoopMode.all;
        break;
      case LoopMode.all:
        nextMode = LoopMode.one;
        break;
      case LoopMode.one:
        nextMode = LoopMode.off;
        break;
    }

    _player.setLoopMode(nextMode);
  }

  // Méthodes utilitaires pour l'UI

  Future<void> suggest() async {
    final String artistId =
        currentMediaItem.value?.extras!['artistId'].toString() ?? '';
    if (artistId.isEmpty) return;

    List<Song>? songs;
    try {
      songs = await _musicService.getSimilarSongs(artistId, 10);
    } catch (e) {
      debugPrint('Error fetching similar songs: $e');
    }

    if (songs != null && songs.isNotEmpty) {
      // remove all which are in queue
      songs.removeWhere((song) => queue.any((item) => item.id == song.id));
      debugPrint('Found ${songs.length} suggested songs to the queue');
      addToQueue(songs);
    }
  }

  // Clean up resources
  @override
  void onClose() {
    _player.dispose();
    super.onClose();
  }
}
