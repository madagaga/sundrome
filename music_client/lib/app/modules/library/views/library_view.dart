import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../controllers/library_controller.dart';
import '../../../widgets/edit_playlist_dialog.dart';
import '../../../widgets/floating_nav_bar.dart';
import '../../../widgets/loading_widget.dart';
import '../../../widgets/sleeve_cover.dart';
import '../../../theme/app_theme.dart';
import '../../../routes/app_pages.dart';

class LibraryView extends GetView<LibraryController> {
  const LibraryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Obx(() {
          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildHeader(context),
              SliverToBoxAdapter(
                child: controller.isLoading.value
                    ? LinearProgressIndicator(
                        backgroundColor: AppTheme.border,
                        valueColor: const AlwaysStoppedAnimation(AppTheme.primary),
                        borderRadius: BorderRadius.circular(2),
                        minHeight: 2,
                      )
                    : const SizedBox(height: 2),
              ),
              _buildContent(context),
              const SliverToBoxAdapter(child: NavBarSpacer()),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR SHELF', style: AppTheme.label(9, letterSpacing: 3)),
                Text('Library', style: AppTheme.display(36, height: 1.0)),
              ],
            ),
            Row(
              children: [
                _circleBtn(
                    Icons.refresh_rounded,
                    () => controller.loadData(forceRefresh: true)),
                const SizedBox(width: 8),
                _circleBtn(
                    Icons.add_rounded,
                    () => _showAddPlaylistDialog(context)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.primary.withValues(alpha: 0.10),
          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, color: AppTheme.primary, size: 20),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (controller.isLoading.value && controller.playlists.isEmpty) {
      return const SliverFillRemaining(child: MusicLoadingWidget());
    }

    if (controller.playlists.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.library_music_outlined,
                  size: 64, color: AppTheme.textMuted),
              const SizedBox(height: 16),
              Text('Your library is empty',
                  style: AppTheme.body(16, color: AppTheme.textSecondary)),
              TextButton(
                onPressed: () => controller.loadData(forceRefresh: true),
                style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
                child: const Text('Sync with Server'),
              ),
            ],
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index == 0) return _buildFavoritesRow(context);
          return _buildPlaylistRow(context, controller.playlists[index - 1]);
        },
        childCount: controller.playlists.length + 1,
      ),
    );
  }

  Widget _buildFavoritesRow(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.28)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          await controller.loadFavorites();
          Get.toNamed(Routes.detail,
              arguments: {'type': 'favorites', 'songs': controller.favoriteSongs});
        },
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.favorite_rounded,
                  color: AppTheme.primary, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Favorites',
                      style: AppTheme.body(15, weight: FontWeight.w600)),
                  Text('★ STARRED SONGS',
                      style: AppTheme.label(9,
                          color: AppTheme.textSecondary, letterSpacing: 0.8)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.play_arrow_rounded,
                  color: AppTheme.primary, size: 26),
              onPressed: () async {
                await controller.loadFavorites();
                if (controller.favoriteSongs.isNotEmpty) {
                  controller.enqueue(controller.favoriteSongs.first);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaylistRow(BuildContext context, dynamic playlist) {
    return InkWell(
      onTap: () => Get.toNamed(Routes.detail, arguments: playlist),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: playlist.coverArt != null
                  ? CachedNetworkImage(
                      imageUrl: controller.getCoverUrl(playlist.coverArt),
                      cacheKey: playlist.coverArt,
                      width: 52, height: 52, fit: BoxFit.cover,
                      placeholder: (c, u) => _thumb(playlist),
                      errorWidget: (c, u, e) => _thumb(playlist),
                    )
                  : _thumb(playlist),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(playlist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(15, weight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(
                    '${playlist.songCount.toString().padLeft(3, '0')} TRACKS · PLAYLIST',
                    style: AppTheme.label(9, letterSpacing: 0.5),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.play_arrow_rounded,
                  color: AppTheme.primary, size: 24),
              onPressed: () => controller.enqueue(playlist),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumb([dynamic playlist]) {
    // Mix local : composition géométrique warm
    if (playlist != null && (playlist.id as String).startsWith('_local_')) {
      return SleeveCover(
        size: 52,
        palette: SleevePalette.sienna,
        fill: SleeveFill.sun,
        borderRadius: 8,
      );
    }
    return Container(
      width: 52,
      height: 52,
      color: AppTheme.elevated,
      child: const Icon(Icons.playlist_play_rounded,
          color: AppTheme.textMuted, size: 24),
    );
  }

  void _showAddPlaylistDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => EditPlaylistDialog(
        initialName: '',
        initialIsPublic: true,
        title: 'Create Playlist',
        onSave: (name, isPublic) => controller.createPlaylist(name),
      ),
    );
  }
}
