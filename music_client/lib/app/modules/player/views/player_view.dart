import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:just_audio/just_audio.dart';
import 'package:music_client/app/widgets/add_song_to_playlist_widget.dart';
import 'package:music_client/app/widgets/marquee_widget.dart';
import 'package:music_client/app/widgets/rotating_album_cover_neon.dart';

import '../controllers/player_controller.dart';
import '../../../theme/app_theme.dart';

class PlayerView extends StatefulWidget {
  const PlayerView({super.key});

  @override
  State<PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends State<PlayerView> {
  late PlayerController controller;
  late PageController _pageController;
  int _cardPage = 0;

  @override
  void initState() {
    super.initState();
    controller = Get.find<PlayerController>();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.elevated,
      body: Stack(
        children: [
          // Sun decoration — top-right radial glow
          Positioned(
            top: -120,
            right: -120,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.secondary.withValues(alpha: 0.28),
                    AppTheme.secondary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Obx(() {
              controller.isPlaying.value; // trigger rebuild on play state
              return Column(
                children: [
                  _buildHeader(),
                  _buildAlbumArt(),
                  _buildSwipeableCard(),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppTheme.textPrimary, size: 30),
            onPressed: () => Navigator.pop(context),
          ),
          Column(
            children: [
              Text('NOW SPINNING',
                  style: AppTheme.label(9, letterSpacing: 3)),
              Obx(() {
                final item = controller.currentMediaItem.value;
                return Text(
                  item != null ? (item.album ?? '') : '',
                  style: AppTheme.body(11,
                      color: AppTheme.textSecondary,
                      style: FontStyle.italic),
                );
              }),
            ],
          ),
          PopupMenuButton<int>(
            icon: const Icon(Icons.more_horiz_rounded,
                color: AppTheme.textPrimary),
            color: AppTheme.surface,
            onSelected: (v) {
              if (v == 0) {
                showDialog(
                  context: Get.context!,
                  builder: (c) =>
                      AddSongToPlaylistDialog(songId: controller.songId),
                );
              }
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                value: 0,
                child: Row(children: [
                  const Icon(Icons.playlist_add_rounded,
                      size: 20, color: AppTheme.primary),
                  const SizedBox(width: 10),
                  Text('Add to playlist', style: AppTheme.body(14)),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumArt() {
    return Expanded(
      flex: 52,
      child: Center(
        child: Obx(() => RotatingAlbumCoverNeon(
          isPlaying: controller.isPlaying.value,
          imageUrl: controller.currentMediaItem.value?.artUri?.toString() ?? '',
          cacheKey:
              controller.currentMediaItem.value?.extras?['coverArt'] as String?,
        )),
      ),
    );
  }

  Widget _buildSwipeableCard() {
    return Expanded(
      flex: 48,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            // Drag handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 4),
                width: 32,
                height: 3,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _cardPage = i),
                children: [
                  _buildControlsPage(),
                  _buildQueuePage(),
                ],
              ),
            ),
            // Page dots
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(2, (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _cardPage == i ? 18 : 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _cardPage == i
                        ? AppTheme.primary
                        : AppTheme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                )),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsPage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          // Title + favorite
          Row(
            children: [
              Expanded(
                child: MarqueeText(
                  message: controller.songTitle,
                  style: AppTheme.display(22, weight: FontWeight.w500),
                ),
              ),
              Obx(() => IconButton(
                icon: Icon(
                  controller.isStarred.value
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: controller.isStarred.value
                      ? AppTheme.primary
                      : AppTheme.textSecondary,
                ),
                onPressed: controller.toggleStar,
              )),
            ],
          ),
          // Artist · Album
          Row(
            children: [
              Flexible(
                child: TextButton.icon(
                  icon: const Icon(Icons.person_outline_rounded, size: 14),
                  label: MarqueeText(
                    message: controller.songArtist,
                    style: AppTheme.body(12, color: AppTheme.textSecondary),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => controller.searchArtist(),
                ),
              ),
              Flexible(
                child: TextButton.icon(
                  icon: const Icon(Icons.album_outlined, size: 14),
                  label: MarqueeText(
                    message: controller.songAlbum,
                    style: AppTheme.body(12, color: AppTheme.textSecondary),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.textSecondary,
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => controller.searchAlbum(),
                ),
              ),
            ],
          ),
          // Progress bar
          Obx(() {
            final dur = controller.duration.value.inMilliseconds.toDouble();
            final pos = controller.position.value.inMilliseconds.toDouble();
            final clamped = dur == 0 ? 0.0 : pos.clamp(0.0, dur).toDouble();
            return Column(
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                    activeTrackColor: AppTheme.primary,
                    inactiveTrackColor: AppTheme.border,
                    thumbColor: AppTheme.primary,
                    overlayColor: AppTheme.primary.withValues(alpha: 0.12),
                  ),
                  child: Slider(
                    value: clamped,
                    min: 0,
                    max: dur == 0 ? 1 : dur,
                    onChanged: (v) =>
                        controller.seekTo(Duration(milliseconds: v.toInt())),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Obx(() => Text(
                        controller.formatDuration(controller.position.value),
                        style: AppTheme.label(10, letterSpacing: 0.5),
                      )),
                      Obx(() => Text(
                        controller.formatDuration(controller.duration.value),
                        style: AppTheme.label(10,
                            color: AppTheme.textMuted, letterSpacing: 0.5),
                      )),
                    ],
                  ),
                ),
              ],
            );
          }),
          // Controls row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Obx(() => IconButton(
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: controller.shuffleModeEnabled.value
                      ? AppTheme.primary
                      : AppTheme.textSecondary,
                  size: 22,
                ),
                onPressed: () => controller.toggleShuffle(),
              )),
              IconButton(
                icon: const Icon(Icons.skip_previous_rounded,
                    color: AppTheme.textPrimary, size: 32),
                onPressed: () => controller.skipToPrevious(),
              ),
              // Play/pause — large sienna circle with shadow
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primary,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryDeep.withValues(alpha: 0.45),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Obx(() => IconButton(
                  icon: Icon(
                    controller.isPlaying.value
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: AppTheme.surface,
                    size: 36,
                  ),
                  onPressed: () => controller.togglePlay(),
                )),
              ),
              Obx(() => IconButton(
                icon: Icon(
                  Icons.skip_next_rounded,
                  color: controller.queue.length > 1
                      ? AppTheme.textPrimary
                      : AppTheme.textMuted,
                  size: 32,
                ),
                onPressed: controller.queue.length > 1
                    ? () => controller.skipToNext()
                    : null,
              )),
              Obx(() => IconButton(
                icon: Icon(
                  controller.loopMode.value == LoopMode.one
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  color: controller.loopMode.value == LoopMode.off
                      ? AppTheme.textSecondary
                      : AppTheme.primary,
                  size: 22,
                ),
                onPressed: () => controller.changeRepeatMode(),
              )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQueuePage() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Up Next', style: AppTheme.display(18, weight: FontWeight.w500)),
              TextButton.icon(
                icon: const Icon(Icons.smart_display_outlined, size: 16),
                label: const Text('Suggest'),
                style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
                onPressed: () => controller.suggest(),
              ),
            ],
          ),
        ),
        Expanded(
          child: Obx(() {
            final currentIdx = controller.currentIndex.value;
            return ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: controller.queue.length,
              itemBuilder: (context, index) {
                final song = controller.queue[index];
                final isCurrent = index == currentIdx;
                return ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CachedNetworkImage(
                      imageUrl: song.artUri.toString(),
                      cacheKey: song.extras?['coverArt'] as String?,
                      width: 44, height: 44, fit: BoxFit.cover,
                      placeholder: (c, u) => Container(color: AppTheme.elevated),
                      errorWidget: (c, u, e) => Container(
                          color: AppTheme.elevated,
                          child: const Icon(Icons.music_note_rounded,
                              color: AppTheme.textMuted, size: 18)),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(13,
                        weight: FontWeight.w600,
                        color: isCurrent ? AppTheme.primary : AppTheme.textPrimary),
                  ),
                  subtitle: Text(
                    song.artist ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(11,
                        color: isCurrent
                            ? AppTheme.primary.withValues(alpha: 0.7)
                            : AppTheme.textSecondary),
                  ),
                  trailing: isCurrent
                      ? const Icon(Icons.equalizer_rounded,
                          color: AppTheme.primary, size: 18)
                      : null,
                  onTap: () {
                    if (!isCurrent) controller.playSongByIndex(index);
                  },
                );
              },
            );
          }),
        ),
      ],
    );
  }

}
