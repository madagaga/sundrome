import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../controllers/home_controller.dart';
import '../../../routes/app_pages.dart';
import '../../../services/audio/audio_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/floating_nav_bar.dart';
import '../../../widgets/loading_widget.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final controller = Get.find<HomeController>();
  String _username = '';

  @override
  void initState() {
    super.initState();
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _username = prefs.getString('login') ?? '');
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'GOOD MORNING';
    if (h < 18) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) return const MusicLoadingWidget();
          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              _buildHeader(),
              _buildSectionTitle('Recently Played', 'back to the needle'),
              _buildRecentlyPlayed(),
              _buildSectionTitle('Recently Added', 'fresh from the shelf'),
              _buildRecentlyAdded(),
              _buildSectionTitle('Re-Discover', 'random picks'),
              _buildReDiscover(),
              const SliverToBoxAdapter(child: NavBarSpacer()),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildHeader() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_greeting, style: AppTheme.label(9, letterSpacing: 3)),
                Text(
                  _username.isNotEmpty ? '$_username.' : 'Hello.',
                  style: AppTheme.display(38, height: 1.0),
                ),
              ],
            ),
            Row(
              children: [
                _circleBtn(
                  Obx(() => Icon(
                    controller.isGeneratingMix.value
                        ? Icons.hourglass_top_rounded
                        : Icons.auto_awesome_rounded,
                    color: AppTheme.primary,
                    size: 20,
                  )),
                  controller.isGeneratingMix.value ? null : controller.generateMix,
                ),
                const SizedBox(width: 8),
                _circleBtn(
                  const Icon(Icons.settings_outlined, color: AppTheme.primary, size: 20),
                  () => Get.toNamed(Routes.settings),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn(Widget child, VoidCallback? onTap) {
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
        child: Center(child: child),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(title, style: AppTheme.display(22, weight: FontWeight.w500)),
            const SizedBox(width: 10),
            Text('— ${subtitle.toUpperCase()}',
                style: AppTheme.label(9, letterSpacing: 1.2)),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentlyPlayed() {
    return SliverToBoxAdapter(
      child: Obx(() {
        final songs = controller.recentlyPlayedItems;
        if (songs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Nothing played yet.',
                style: AppTheme.body(14, color: AppTheme.textMuted,
                    style: FontStyle.italic)),
          );
        }
        return SizedBox(
          height: 130,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: songs.length,
            itemBuilder: (context, i) {
              final song = songs[i];
              return GestureDetector(
                onTap: () {
                  Get.find<AudioService>().play([song]);
                  Get.toNamed(Routes.player);
                },
                child: Container(
                  width: 96,
                  margin: const EdgeInsets.only(right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: controller.getCoverUrl(song.coverArt ?? ''),
                          cacheKey: song.coverArt ?? '',
                          width: 96, height: 96, fit: BoxFit.cover,
                          placeholder: (c, u) => _artPlaceholder(96),
                          errorWidget: (c, u, e) => _artPlaceholder(96),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(12, weight: FontWeight.w600)),
                      Text(
                        (song.artist ?? '').toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.label(8, letterSpacing: 0.5),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }

  Widget _buildRecentlyAdded() {
    return SliverToBoxAdapter(
      child: Obx(() {
        final songs = controller.recentlyAddedItems;
        if (songs.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 130,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: songs.length,
            itemBuilder: (context, i) {
              final song = songs[i];
              return GestureDetector(
                onTap: () {
                  Get.find<AudioService>().play([song]);
                  Get.toNamed(Routes.player);
                },
                child: Container(
                  width: 96,
                  margin: const EdgeInsets.only(right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: controller.getCoverUrl(song.coverArt ?? ''),
                          cacheKey: song.coverArt ?? '',
                          width: 96, height: 96, fit: BoxFit.cover,
                          placeholder: (c, u) => _artPlaceholder(96),
                          errorWidget: (c, u, e) => _artPlaceholder(96),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(12, weight: FontWeight.w600)),
                      Text(
                        (song.artist ?? '').toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.label(8, letterSpacing: 0.5),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }

  Widget _buildReDiscover() {
    return SliverToBoxAdapter(
      child: Obx(() {
        final songs = controller.discoverItems;
        if (songs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('No data — try syncing.',
                style: AppTheme.body(14, color: AppTheme.textMuted,
                    style: FontStyle.italic)),
          );
        }
        return SizedBox(
          height: 120,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: songs.length,
            itemBuilder: (context, i) {
              final song = songs[i];
              return GestureDetector(
                onTap: () {
                  Get.find<AudioService>().play([song]);
                  Get.toNamed(Routes.player);
                },
                child: Container(
                  width: 172,
                  height: 110,
                  margin: const EdgeInsets.only(right: 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: controller.getCoverUrl(song.coverArt ?? ''),
                          cacheKey: song.coverArt ?? '',
                          fit: BoxFit.cover,
                          placeholder: (c, u) => Container(color: AppTheme.elevated),
                          errorWidget: (c, u, e) => Container(color: AppTheme.elevated),
                        ),
                        Positioned(
                          bottom: 0, left: 0, right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Color(0xBF2B1A10), Colors.transparent],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(song.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(13,
                                        weight: FontWeight.w600,
                                        color: const Color(0xFFF6EBD3))),
                                Text(
                                  (song.artist ?? '').toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.label(8,
                                      color: const Color(0xB3F6EBD3),
                                      letterSpacing: 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      }),
    );
  }

  Widget _artPlaceholder(double size) => Container(
        width: size,
        height: size,
        color: AppTheme.elevated,
        child: const Icon(Icons.music_note_rounded,
            color: AppTheme.textMuted, size: 24),
      );
}
