import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:music_client/app/widgets/add_song_to_playlist_widget.dart';
import '../controllers/detail_controller.dart' as app_detail;
import '../../../routes/app_pages.dart';
import '../../../services/subsonic/subsonic_types.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/edit_playlist_dialog.dart';
import '../../../widgets/loading_widget.dart';
import '../../../widgets/sleeve_cover.dart';

class DetailView extends StatefulWidget {
  final dynamic argument;
  const DetailView({super.key, this.argument});

  @override
  State<DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<DetailView> {
  late ScrollController _scrollController;
  late app_detail.DetailController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<app_detail.DetailController>();
    _scrollController = ScrollController();
    _scrollController.addListener(() {
      controller.showTitleInAppBar.value = _scrollController.offset > 220;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = Get.arguments;
      if (args != null) controller.loadData(args);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surface.withValues(alpha: 0.85),
              border: Border.all(color: AppTheme.border),
            ),
            child: const Icon(Icons.arrow_back_rounded,
                size: 18, color: AppTheme.textPrimary),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.surface.withValues(alpha: 0.85),
              border: Border.all(color: AppTheme.border),
            ),
            child: PopupMenuButton<int>(
              icon: const Icon(Icons.more_horiz_rounded,
                  size: 18, color: AppTheme.textPrimary),
              color: AppTheme.surface,
              onSelected: (v) {
                if (v == 0 && Get.arguments is Playlist) {
                  _showEditPlaylistDialog(Get.arguments as Playlist);
                }
                if (v == 1 && Get.arguments is Playlist) {
                  _showDeleteConfirmationDialog(Get.arguments as Playlist);
                }
              },
              itemBuilder: (c) => [
                if (Get.arguments is Playlist) ...[
                  PopupMenuItem(
                    value: 0,
                    child: Row(children: [
                      const Icon(Icons.edit_rounded,
                          size: 18, color: AppTheme.primary),
                      const SizedBox(width: 10),
                      Text('Edit', style: AppTheme.body(14)),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 1,
                    child: Row(children: [
                      const Icon(Icons.delete_rounded,
                          size: 18, color: AppTheme.primary),
                      const SizedBox(width: 10),
                      Text('Delete', style: AppTheme.body(14)),
                    ]),
                  ),
                ],
              ],
            ),
          ),
        ],
        title: Obx(() => AnimatedOpacity(
          opacity: controller.showTitleInAppBar.value ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 300),
          child: Text(
            controller.name.value,
            style: AppTheme.display(16, weight: FontWeight.w500),
          ),
        )),
      ),
      body: Obx(() {
        if (controller.isLoading.value) return _buildLoadingState();
        final songs = controller.songs.toList(growable: false);
        final header = [
          _buildBanner(),
          _buildTitleBlock(),
          ..._buildAlbumsSection(),
        ];
        return ListView.builder(
          controller: _scrollController,
          itemCount: header.length + songs.length + 1,
          itemBuilder: (context, i) {
            if (i < header.length) return header[i];
            final idx = i - header.length;
            if (idx == songs.length) return const SizedBox(height: 100);
            // Own Obx so a play state change only rebuilds the visible rows.
            return Obx(() => _buildSongRow(songs[idx], idx));
          },
        );
      }),
    );
  }

  Widget _buildBanner() {
    if (controller.coverArt.value.isEmpty) {
      final args = Get.arguments;
      final isLocalMix = args != null &&
          args is Playlist &&
          args.id.startsWith('_local_');
      return SizedBox(
        height: 280,
        child: isLocalMix
            ? LayoutBuilder(builder: (context, constraints) => SleeveCover(
                size: constraints.maxWidth,
                palette: SleevePalette.sienna,
                fill: SleeveFill.sun,
                borderRadius: 0,
              ))
            : Container(color: AppTheme.elevated),
      );
    }
    final coverUrl = controller.getCoverUrl(controller.coverArt.value);
    return SizedBox(
      height: 280,
      child: Stack(
        children: [
          // Full bleed background
          Positioned.fill(
            child: CachedNetworkImage(
              imageUrl: coverUrl,
              cacheKey: controller.coverArt.value,
              fit: BoxFit.cover,
              placeholder: (c, u) => Container(color: AppTheme.elevated),
              errorWidget: (c, u, e) => Container(color: AppTheme.elevated),
            ),
          ),
          // Gradient fade to warm background
          Positioned(
            bottom: 0, left: 0, right: 0, height: 160,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    AppTheme.background,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleBlock() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _typeLabel,
            style: AppTheme.label(10, letterSpacing: 3),
          ),
          Obx(() => Text(
            controller.name.value,
            style: AppTheme.display(48,
                weight: FontWeight.w400, height: 0.95,
                letterSpacing: -0.02 * 48),
          )),
          if (controller.artist.value.isNotEmpty)
            Obx(() => GestureDetector(
              onTap: () =>
                  Get.toNamed(Routes.detail, arguments: controller.artist.value),
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'by ${controller.artist.value}',
                  style: AppTheme.body(16,
                      color: AppTheme.textSecondary,
                      style: FontStyle.italic),
                ),
              ),
            )),
          Obx(() {
            final count = controller.songs.length;
            if (count == 0) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '$count TRACKS',
                style: AppTheme.label(10, letterSpacing: 1),
              ),
            );
          }),
          const SizedBox(height: 16),
          // Action row
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  if (controller.songs.isNotEmpty) {
                    controller.playMultipleSongs(controller.songs.first);
                    Get.toNamed(Routes.player);
                  }
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: Text('Play', style: AppTheme.body(14, color: AppTheme.surface, weight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: AppTheme.surface,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 10),
                ),
              ),
              const SizedBox(width: 10),
              _iconCircleBtn(Icons.shuffle_rounded, () {
                if (controller.songs.isNotEmpty) {
                  final shuffled = List.of(controller.songs)..shuffle();
                  controller.playMultipleSongs(shuffled.first);
                  Get.toNamed(Routes.player);
                }
              }),
            ],
          ),
          const SizedBox(height: 20),
          // Track list header
          if (controller.songs.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('TRACKLIST', style: AppTheme.label(9, letterSpacing: 2.5)),
                Text('DUR.', style: AppTheme.label(9, letterSpacing: 2.5)),
              ],
            ),
          if (controller.songs.isNotEmpty)
            const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _iconCircleBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.border),
          color: AppTheme.surface,
        ),
        child: Icon(icon, size: 18, color: AppTheme.textSecondary),
      ),
    );
  }

  String get _typeLabel {
    final args = Get.arguments;
    if (args is Playlist) return 'PLAYLIST';
    if (args is Album) return 'ALBUM · LP';
    if (args is Artist) return 'ARTIST';
    return 'COLLECTION';
  }

  List<Widget> _buildAlbumsSection() {
    if (controller.songs.isEmpty && controller.albums.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Center(
            child: Text('No content', style: AppTheme.body(14, color: AppTheme.textSecondary)),
          ),
        ),
      ];
    }

    final widgets = <Widget>[];

    if (controller.albums.isNotEmpty) {
      widgets.add(Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
        child: Text('ALBUMS', style: AppTheme.label(9, letterSpacing: 2.5)),
      ));
      widgets.addAll(controller.albums.map(_buildAlbumRow));
    }

    return widgets;
  }

  Widget _buildSongRow(Song song, int idx) {
    final isPlaying = controller.isPlaying(song.id);
    final duration = song.duration > 0
        ? '${song.duration ~/ 60}:${(song.duration % 60).toString().padLeft(2, '0')}'
        : '';

    return InkWell(
      onTap: () => controller.playMultipleSongs(song),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 20, 6),
        child: Row(
          children: [
            // Track number
            SizedBox(
              width: 24,
              child: Text(
                (idx + 1).toString().padLeft(2, '0'),
                style: AppTheme.label(10,
                    color: isPlaying ? AppTheme.primary : AppTheme.textMuted,
                    letterSpacing: 0),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(14,
                        weight: isPlaying ? FontWeight.w600 : FontWeight.w400,
                        color: isPlaying ? AppTheme.primary : AppTheme.textPrimary,
                        style: isPlaying ? FontStyle.italic : FontStyle.normal),
                  ),
                  if (song.artist != null && song.artist!.isNotEmpty)
                    Text(
                      song.artist!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(11, color: AppTheme.textSecondary),
                    ),
                ],
              ),
            ),
            if (isPlaying)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Text('♪',
                    style: TextStyle(color: AppTheme.primary, fontSize: 12)),
              ),
            if (duration.isNotEmpty)
              Text(duration, style: AppTheme.label(10, letterSpacing: 0.3)),
            PopupMenuButton<int>(
              icon: const Icon(Icons.more_vert_rounded,
                  color: AppTheme.textMuted, size: 16),
              color: AppTheme.surface,
              onSelected: (v) {
                if (v == 0) controller.enqueueSong(song);
                if (v == 1) {
                  if (Get.arguments is Playlist) {
                    controller.removeSongFromPlaylist(
                        (Get.arguments as Playlist).id, idx);
                  } else {
                    showDialog(
                      context: context,
                      builder: (c) => AddSongToPlaylistDialog(songId: song.id),
                    );
                  }
                }
              },
              itemBuilder: (c) => [
                PopupMenuItem(
                  value: 0,
                  child: Row(children: [
                    const Icon(Icons.queue_music_rounded,
                        size: 18, color: AppTheme.primary),
                    const SizedBox(width: 10),
                    Text('Enqueue', style: AppTheme.body(14)),
                  ]),
                ),
                PopupMenuItem(
                  value: 1,
                  child: Row(children: [
                    Icon(
                      Get.arguments is Playlist
                          ? Icons.playlist_remove_rounded
                          : Icons.playlist_add_rounded,
                      size: 18,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      Get.arguments is Playlist
                          ? 'Remove from playlist'
                          : 'Add to playlist',
                      style: AppTheme.body(14),
                    ),
                  ]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlbumRow(Album album) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: album.coverArt != null
            ? CachedNetworkImage(
                imageUrl: controller.getCoverUrl(album.coverArt!),
                cacheKey: album.coverArt,
                width: 50, height: 50, memCacheWidth: 75, fit: BoxFit.cover,
                placeholder: (c, u) => Container(color: AppTheme.elevated),
                errorWidget: (c, u, e) => Container(
                    color: AppTheme.elevated,
                    child: const Icon(Icons.album_rounded,
                        color: AppTheme.textMuted)),
              )
            : Container(
                width: 50, height: 50, color: AppTheme.elevated,
                child: const Icon(Icons.album_rounded,
                    color: AppTheme.textMuted)),
      ),
      title: Text(album.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(14, weight: FontWeight.w600)),
      subtitle: Text(album.artist ?? '',
          maxLines: 1,
          style: AppTheme.body(12, color: AppTheme.textSecondary)),
      trailing: IconButton(
        icon: const Icon(Icons.playlist_add_rounded,
            size: 22, color: AppTheme.primary),
        onPressed: () => controller.enqueueAlbum(album),
      ),
      onTap: () => controller.loadData(album),
    );
  }

  Widget _buildLoadingState() => const MusicLoadingWidget();

  void _showEditPlaylistDialog(Playlist playlist) {
    showDialog(
      context: context,
      builder: (_) => EditPlaylistDialog(
        initialName: playlist.name,
        initialIsPublic: playlist.isPublic,
        title: 'Edit Playlist',
        onSave: (name, isPublic) =>
            controller.updatePlaylist(playlist.id, name, isPublic),
      ),
    );
  }

  void _showDeleteConfirmationDialog(Playlist playlist) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Delete Playlist', style: AppTheme.display(18)),
        content: Text('Delete "${playlist.name}"?',
            style: AppTheme.body(14, color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Get.back();
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
