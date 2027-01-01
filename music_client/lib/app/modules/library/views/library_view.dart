import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../controllers/library_controller.dart';
import '../../../services/subsonic/subsonic_types.dart';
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

    final own = <Playlist>[];
    final others = <Playlist>[];
    final grouped = <String, List<Playlist>>{};
    for (final (i, p) in controller.playlists.indexed) {
      final group = controller.groups[p.id];
      if (group != null) {
        (grouped[group] ??= []).add(p);
      } else {
        (i < controller.ownCount ? own : others).add(p);
      }
    }
    final names = _sortedNames(grouped.keys);

    // Builders, so that only the visible rows are created.
    final rows = <Widget Function()>[
      () => _buildFavoritesRow(context),
      if (names.isNotEmpty) () => _buildSectionTitle('GROUPS'),
      for (final name in names) ...[
        () => _buildGroupRow(context, name, grouped[name]!.length),
        if (controller.expandedGroups.contains(name))
          for (final p in grouped[name]!)
            () => _buildPlaylistRow(context, p, indent: 24),
      ],
      if (own.isNotEmpty && (names.isNotEmpty || others.isNotEmpty))
        () => _buildSectionTitle('MY PLAYLISTS'),
      for (final p in own) () => _buildPlaylistRow(context, p),
      if (others.isNotEmpty) () => _buildSectionTitle('PUBLIC PLAYLISTS'),
      for (final p in others) () => _buildPlaylistRow(context, p),
    ];

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => rows[index](),
        childCount: rows.length,
      ),
    );
  }

  List<String> _sortedNames(Iterable<String> names) => names.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  Widget _buildGroupRow(BuildContext context, String name, int count) {
    final expanded = controller.expandedGroups.contains(name);
    return InkWell(
      onTap: () => controller.toggleGroup(name),
      onLongPress: () => _showGroupMenu(context, name),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppTheme.elevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                  expanded ? Icons.folder_open_rounded : Icons.folder_rounded,
                  color: AppTheme.primary,
                  size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(15, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('$count ${count == 1 ? 'PLAYLIST' : 'PLAYLISTS'}',
                      style: AppTheme.label(9, letterSpacing: 0.5)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(
                  expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: AppTheme.textSecondary,
                  size: 24),
            ),
          ],
        ),
      ),
    );
  }

  void _showPlaylistMenu(BuildContext context, Playlist playlist) {
    final current = controller.groups[playlist.id];
    // Only groups with a visible playlist, like the list itself.
    final names = _sortedNames({
      for (final p in controller.playlists)
        if (controller.groups[p.id] case final name? when name != current) name,
    });
    _showMenu(context, playlist.name, [
      if (current != null)
        _menuItem(context, Icons.folder_off_outlined, 'Remove from "$current"',
            () => controller.setGroup(playlist, null)),
      _menuItem(context, Icons.create_new_folder_outlined, 'New group…',
          () => _showGroupNameDialog(context, 'New group', '',
              (name) => controller.setGroup(playlist, name))),
      for (final name in names)
        _menuItem(context, Icons.folder_rounded, 'Move to "$name"',
            () => controller.setGroup(playlist, name)),
    ]);
  }

  void _showGroupMenu(BuildContext context, String name) {
    _showMenu(context, name, [
      _menuItem(context, Icons.edit_rounded, 'Rename',
          () => _showGroupNameDialog(context, 'Rename group', name,
              (newName) => controller.renameGroup(name, newName))),
      _menuItem(context, Icons.folder_off_outlined,
          'Ungroup (playlists are kept)', () => controller.deleteGroup(name)),
    ]);
  }

  void _showMenu(BuildContext context, String title, List<Widget> items) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(18)),
            ),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _menuItem(
      BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primary, size: 22),
      title: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(14)),
      onTap: () {
        Navigator.of(context).pop();
        onTap();
      },
    );
  }

  void _showGroupNameDialog(BuildContext context, String title, String initial,
      ValueChanged<String> onSave) {
    var name = initial;
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        void save() {
          final trimmed = name.trim();
          if (trimmed.isEmpty) return;
          Navigator.of(dialogContext).pop();
          if (trimmed != initial) onSave(trimmed);
        }

        return AlertDialog(
          backgroundColor: AppTheme.surface,
          title: Text(title, style: AppTheme.display(18)),
          content: TextFormField(
            initialValue: initial,
            autofocus: true,
            style: AppTheme.body(15),
            decoration: const InputDecoration(hintText: 'Group name'),
            onChanged: (v) => name = v,
            onFieldSubmitted: (_) => save(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style:
                  TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: save,
              style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      child: Text(title, style: AppTheme.label(9, letterSpacing: 2.5)),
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
        onTap: () =>
            Get.toNamed(Routes.detail, arguments: const {'type': 'favorites'}),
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

  Widget _buildPlaylistRow(BuildContext context, Playlist playlist,
      {double indent = 0}) {
    return InkWell(
      onLongPress: () => _showPlaylistMenu(context, playlist),
      onTap: () => Get.toNamed(Routes.detail, arguments: playlist),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20 + indent, 8, 20, 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: playlist.coverArt != null
                  ? CachedNetworkImage(
                      imageUrl: controller.getCoverUrl(playlist.coverArt!),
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
