import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_pages.dart';
import '../services/audio/audio_service.dart';
import '../theme/app_theme.dart';

class FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const double kNavRowHeight      = 64.0;
  static const double kMiniPlayerHeight  = 72.0;
  static const double kOuterPaddingVertical = 16.0;

  static const _items = [
    _NavItem(label: 'HOME',    icon: Icons.home_rounded,          inactiveIcon: Icons.home_outlined),
    _NavItem(label: 'LIBRARY', icon: Icons.library_music_rounded, inactiveIcon: Icons.library_music_outlined),
    _NavItem(label: 'SEARCH',  icon: Icons.search_rounded,        inactiveIcon: Icons.search_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final audioService = Get.find<AudioService>();

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppTheme.textPrimary.withValues(alpha: 0.25),
            blurRadius: 24,
            spreadRadius: -8,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: AppTheme.textPrimary.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Mini player
          Obx(() {
            final item = audioService.currentMediaItem.value;
            if (item == null) return const SizedBox.shrink();
            final isPlaying = audioService.isPlaying.value;
            return GestureDetector(
              onTap: () => Get.toNamed(Routes.player),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 0),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: CachedNetworkImage(
                        imageUrl: item.artUri.toString(),
                        cacheKey: item.extras?['coverArt'] as String?,
                        width: 38,
                        height: 38,
                        fit: BoxFit.cover,
                        placeholder: (c, u) => Container(color: AppTheme.elevated),
                        errorWidget: (c, u, e) => Container(
                          color: AppTheme.elevated,
                          child: const Icon(Icons.music_note, color: AppTheme.textMuted, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(13,
                                weight: FontWeight.w600,
                                color: AppTheme.textPrimary),
                          ),
                          Text(
                            item.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(11, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: AppTheme.primary,
                        size: 24,
                      ),
                      onPressed: audioService.togglePlay,
                    ),
                  ],
                ),
              ),
            );
          }),
          // Separator
          Obx(() {
            if (audioService.currentMediaItem.value == null) return const SizedBox.shrink();
            return Divider(
              height: 12,
              thickness: 1,
              color: AppTheme.border,
              indent: 14,
              endIndent: 14,
            );
          }),
          // Nav items
          SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(_items.length, (index) {
                final isActive = index == currentIndex;
                return GestureDetector(
                  onTap: () => onTap(index),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    padding: isActive
                        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
                        : const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isActive ? AppTheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isActive
                              ? _items[index].icon
                              : _items[index].inactiveIcon,
                          size: 18,
                          color: isActive ? AppTheme.surface : AppTheme.textSecondary,
                        ),
                        if (isActive) ...[
                          const SizedBox(width: 6),
                          Text(
                            _items[index].label,
                            style: AppTheme.label(10,
                                color: AppTheme.surface, letterSpacing: 1),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom spacer for scrollables behind the floating nav bar: grows when the
/// mini player is shown so the last items can still scroll above it.
class NavBarSpacer extends StatelessWidget {
  const NavBarSpacer({super.key});

  @override
  Widget build(BuildContext context) {
    final audioService = Get.find<AudioService>();
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return Obx(() {
      final hasMini = audioService.currentMediaItem.value != null;
      return SizedBox(
        height: safeBottom +
            FloatingNavBar.kNavRowHeight +
            FloatingNavBar.kOuterPaddingVertical * 2 +
            (hasMini ? FloatingNavBar.kMiniPlayerHeight : 0) +
            8,
      );
    });
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData inactiveIcon;
  const _NavItem({required this.label, required this.icon, required this.inactiveIcon});
}
