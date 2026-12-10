import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:music_client/app/widgets/add_song_to_playlist_widget.dart';
import '../controllers/search_controller.dart' as app_search;
import '../../../routes/app_pages.dart';
import '../../../services/downloader/downloader_service.dart';
import '../../../services/subsonic/subsonic_types.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/floating_nav_bar.dart';
import '../../../widgets/loading_widget.dart';

class SearchView extends GetView<app_search.SearchController> {
  const SearchView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildSearchInput(),
            Expanded(
              child: Obx(() {
                if (!controller.hasSearched.value) return _buildRecentSearches();
                if (controller.isLoading.value) return _buildLoadingState();
                return _buildSearchResults(context);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('LOOK SOMETHING UP', style: AppTheme.label(9, letterSpacing: 3)),
          Text('Search', style: AppTheme.display(36, height: 1.0)),
        ],
      ),
    );
  }

  Widget _buildSearchInput() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Obx(() => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppTheme.textSecondary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller.textController,
                onSubmitted: (v) => controller.search(v),
                style: AppTheme.body(17, color: AppTheme.textPrimary),
                decoration: InputDecoration.collapsed(
                  hintText: 'Artist, album, song…',
                  hintStyle: AppTheme.body(17, color: AppTheme.textMuted),
                ),
                cursorColor: AppTheme.primary,
                cursorWidth: 1.5,
              ),
            ),
            if (controller.searchQuery.isNotEmpty)
              GestureDetector(
                onTap: controller.clearSearch,
                child: const Icon(Icons.close_rounded,
                    color: AppTheme.textSecondary, size: 18),
              )
            else
              const Icon(Icons.mic_rounded, color: AppTheme.primary, size: 20),
          ],
        ),
      )),
    );
  }

  Widget _buildRecentSearches() {
    return Obx(() {
      if (controller.recentSearches.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.search_rounded,
                  size: 64, color: AppTheme.textMuted),
              const SizedBox(height: 16),
              Text('Search for music',
                  style: AppTheme.body(16, color: AppTheme.textSecondary)),
            ],
          ),
        );
      }
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent',
                    style: AppTheme.body(15, weight: FontWeight.w600)),
                TextButton(
                  onPressed: controller.clearRecentSearches,
                  style: TextButton.styleFrom(
                      foregroundColor: AppTheme.textSecondary),
                  child: Text('Clear all', style: AppTheme.body(12)),
                ),
              ],
            ),
          ),
          ...controller.recentSearches.map((query) => _buildRecentItem(query)),
        ],
      );
    });
  }

  Widget _buildRecentItem(String query) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const Icon(Icons.history_rounded,
              color: AppTheme.textMuted, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: () {
                controller.textController.text = query;
                controller.search(query);
              },
              child: Text(query, style: AppTheme.body(14)),
            ),
          ),
          GestureDetector(
            onTap: () => controller.removeRecentSearch(query),
            child: const Icon(Icons.close_rounded,
                color: AppTheme.textMuted, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() => const MusicLoadingWidget();

  Widget _buildSearchResults(BuildContext context) {
    int songIdx = 0;
    // Online results replace the library results until the query changes.
    final showLocal = controller.ytMusicResults.isEmpty;
    return ListView(
      children: [
        // Songs
        if (showLocal && controller.songs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text('SONGS', style: AppTheme.label(9, letterSpacing: 2.5)),
          ),
          ...controller.songs.map((s) => _buildSongRow(s, songIdx++)),
        ],

        // Albums
        if (showLocal && controller.albums.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Text('ALBUMS', style: AppTheme.label(9, letterSpacing: 2.5)),
          ),
          SizedBox(
            height: 120,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: controller.albums.length,
              itemBuilder: (context, i) {
                final album = controller.albums[i];
                return GestureDetector(
                  onTap: () => Get.toNamed(Routes.detail, arguments: album),
                  child: Container(
                    width: 86,
                    margin: const EdgeInsets.only(right: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: controller.getCoverUrl(album.coverArt ?? ''),
                            cacheKey: album.coverArt ?? '',
                            width: 86, height: 86, fit: BoxFit.cover,
                            placeholder: (c, u) => _thumb(86),
                            errorWidget: (c, u, e) => _thumb(86),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(album.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(11, weight: FontWeight.w500)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        // Artists
        if (showLocal && controller.artists.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Text('ARTISTS', style: AppTheme.label(9, letterSpacing: 2.5)),
          ),
          SizedBox(
            height: 96,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: controller.artists.length,
              itemBuilder: (context, i) {
                final artist = controller.artists[i];
                return GestureDetector(
                  onTap: () =>
                      Get.toNamed(Routes.detail, arguments: artist),
                  child: Container(
                    width: 72,
                    margin: const EdgeInsets.only(right: 16),
                    child: Column(
                      children: [
                        ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: controller.getCoverUrl(artist.coverArt ?? ''),
                            cacheKey: artist.coverArt ?? '',
                            width: 60, height: 60, fit: BoxFit.cover,
                            placeholder: (c, u) => Container(
                                color: AppTheme.elevated,
                                width: 60, height: 60,
                                child: const Icon(Icons.person_rounded,
                                    color: AppTheme.textMuted)),
                            errorWidget: (c, u, e) => Container(
                                color: AppTheme.elevated,
                                width: 60, height: 60,
                                child: const Icon(Icons.person_rounded,
                                    color: AppTheme.textMuted)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(10)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        if (controller.songs.isEmpty &&
            controller.albums.isEmpty &&
            controller.artists.isEmpty &&
            controller.ytMusicResults.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: Text('No results found',
                  style: AppTheme.body(15, color: AppTheme.textSecondary)),
            ),
          ),

        // External search through the optional downloader service, shown only
        // when it is configured.
        if (controller.downloader.isConfigured) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            child: Divider(color: AppTheme.border),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: ElevatedButton.icon(
              onPressed: controller.isExternalLoading.value
                  ? null
                  : controller.searchExternal,
              icon: controller.isExternalLoading.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.deepOrange),
                    )
                  : const Icon(Icons.play_circle_fill, size: 18),
              label: Text(controller.isExternalLoading.value
                  ? 'Searching…'
                  : 'Search online'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A0A00),
                foregroundColor: Colors.deepOrange,
                side: const BorderSide(color: Colors.deepOrange),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          ...controller.ytMusicResults.map(_buildYtRow),
        ],

        const NavBarSpacer(),
      ],
    );
  }

  Widget _buildSongRow(Song song, int idx) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 1),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              controller.play(song);
              Get.toNamed(Routes.player);
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: CachedNetworkImage(
                imageUrl: controller.getCoverUrl(song.coverArt ?? ''),
                cacheKey: song.coverArt ?? '',
                width: 44, height: 44, fit: BoxFit.cover,
                placeholder: (c, u) => _thumb(44),
                errorWidget: (c, u, e) => _thumb(44),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () {
                controller.play(song);
                Get.toNamed(Routes.player);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(14, weight: FontWeight.w500)),
                  Text(
                    '${song.artist ?? ''} · ${song.album ?? ''}'.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.label(9, letterSpacing: 0.5),
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<int>(
            icon: const Icon(Icons.more_vert_rounded,
                color: AppTheme.textMuted, size: 18),
            color: AppTheme.surface,
            onSelected: (v) {
              if (v == 0) controller.enqueueSong(song);
              if (v == 1) {
                showDialog(
                  context: Get.context!,
                  builder: (c) => AddSongToPlaylistDialog(songId: song.id),
                );
              }
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                value: 0,
                child: Row(children: [
                  const Icon(Icons.queue_music_rounded,
                      size: 20, color: AppTheme.primary),
                  const SizedBox(width: 10),
                  Text('Enqueue', style: AppTheme.body(14)),
                ]),
              ),
              PopupMenuItem(
                value: 1,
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

  Widget _buildYtRow(YtResult track) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
            color: AppTheme.elevated,
            borderRadius: BorderRadius.circular(6)),
        child: const Icon(Icons.music_video_rounded,
            color: AppTheme.primary, size: 22),
      ),
      title: Text(track.title, style: AppTheme.body(14, weight: FontWeight.w500)),
      subtitle: Text(track.artist, style: AppTheme.body(12, color: AppTheme.textSecondary)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.headphones_rounded,
                color: AppTheme.textSecondary, size: 20),
            onPressed: () {
              launchUrl(Uri.parse(track.url),
                  mode: LaunchMode.externalApplication);
            },
          ),
          IconButton(
            icon: const Icon(Icons.download_rounded,
                color: AppTheme.primary, size: 20),
            onPressed: () {
              controller.download(track.title, track.url);
            },
          ),
        ],
      ),
    );
  }

  Widget _thumb(double size) => Container(
        width: size, height: size,
        color: AppTheme.elevated,
        child: const Icon(Icons.music_note_rounded,
            color: AppTheme.textMuted, size: 20),
      );
}
