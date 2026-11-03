import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// Custom AudioHandler wrapping just_audio.
/// Fixes boundary crash: skip prev/next are disabled in the notification
/// when there is no previous/next track.
class NavidromeAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer player = AudioPlayer();

  NavidromeAudioHandler() {
    // Keep playbackState in sync with player events
    player.playbackEventStream.listen(_broadcastState);
    // Re-broadcast when sequence changes (hasNext/hasPrevious may change)
    player.sequenceStateStream.listen((_) {
      _broadcastState(null);
      _broadcastCurrentMediaItem();
    });
    player.currentIndexStream.listen((_) => _broadcastCurrentMediaItem());
  }

  // ─── Playback controls ────────────────────────────────────────────────────

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> stop() => player.stop();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (player.hasNext) await player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    if ((player.position.inSeconds) > 3) {
      await player.seek(Duration.zero);
    } else if (player.hasPrevious) {
      await player.seekToPrevious();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    await player.seek(Duration.zero, index: index);
    await player.play();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    await player.setShuffleModeEnabled(shuffleMode != AudioServiceShuffleMode.none);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await player.setLoopMode({
      AudioServiceRepeatMode.none:  LoopMode.off,
      AudioServiceRepeatMode.one:   LoopMode.one,
      AudioServiceRepeatMode.all:   LoopMode.all,
      AudioServiceRepeatMode.group: LoopMode.all,
    }[repeatMode]!);
  }

  // ─── Internal ─────────────────────────────────────────────────────────────

  void _broadcastState(PlaybackEvent? event) {
    final hasPrev = player.hasPrevious || (player.position.inSeconds > 3);
    final hasNext = player.hasNext;

    final controls = <MediaControl>[
      if (hasPrev) MediaControl.skipToPrevious,
      if (player.playing) MediaControl.pause else MediaControl.play,
      if (hasNext) MediaControl.skipToNext,
    ];

    // Indices for compact notification view (max 3 slots: 0,1,2)
    final compactIndices = <int>[];
    if (hasPrev) compactIndices.add(0);
    compactIndices.add(hasPrev ? 1 : 0);   // play/pause always in compact view
    if (hasNext) compactIndices.add(hasPrev ? 2 : 1);

    playbackState.add(PlaybackState(
      controls: controls,
      systemActions: {
        MediaAction.seek,
        if (hasPrev) MediaAction.skipToPrevious,
        if (hasNext) MediaAction.skipToNext,
      },
      androidCompactActionIndices: compactIndices.take(3).toList(),
      processingState: _toAudioProcessingState(player.processingState),
      playing: player.playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: player.currentIndex,
    ));
  }

  static AudioProcessingState _toAudioProcessingState(ProcessingState s) {
    switch (s) {
      case ProcessingState.loading:   return AudioProcessingState.loading;
      case ProcessingState.buffering: return AudioProcessingState.buffering;
      case ProcessingState.ready:     return AudioProcessingState.ready;
      case ProcessingState.completed: return AudioProcessingState.completed;
      default:                        return AudioProcessingState.idle;
    }
  }

  void _broadcastCurrentMediaItem() {
    final index = player.currentIndex;
    final sequence = player.sequence;
    if (index != null && index < sequence.length) {
      mediaItem.add(sequence[index].tag as MediaItem);
    }
  }
}
