import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/app_theme.dart';

class RotatingAlbumCoverNeon extends StatefulWidget {
  final bool isPlaying;
  final String imageUrl;
  final String? cacheKey;
  final double? size;

  const RotatingAlbumCoverNeon({
    super.key,
    required this.isPlaying,
    required this.imageUrl,
    this.cacheKey,
    this.size,
  });

  @override
  State<RotatingAlbumCoverNeon> createState() => _RotatingAlbumCoverNeonState();
}

class _RotatingAlbumCoverNeonState extends State<RotatingAlbumCoverNeon>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (widget.isPlaying) _rotationController.repeat();
  }

  @override
  void didUpdateWidget(RotatingAlbumCoverNeon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_rotationController.isAnimating) {
      _rotationController.repeat();
    } else if (!widget.isPlaying && _rotationController.isAnimating) {
      _rotationController.stop();
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size ?? MediaQuery.of(context).size.width * 0.72;

    // The disc is built once and kept in its own layer: each frame only
    // rotates that layer instead of repainting the shadows and grooves.
    return RotationTransition(
      turns: _rotationController,
      child: RepaintBoundary(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              // Drop shadow warm
              BoxShadow(
                color: const Color(0xFF2B1A10).withValues(alpha: 0.35),
                blurRadius: 32,
                offset: const Offset(0, 8),
              ),
              // Subtle sienna halo
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.15),
                blurRadius: 16,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ── Corps du vinyle ────────────────────────────────
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    center: Alignment(-0.25, -0.25),
                    colors: [Color(0xFF2D1C0A), Color(0xFF0E0905)],
                  ),
                  border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.22),
                    width: 1.5,
                  ),
                ),
              ),
              // ── Rainures ──────────────────────────────────────
              for (int i = 1; i <= 10; i++)
                Container(
                  width: size - (i * size * 0.048),
                  height: size - (i * size * 0.048),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.03),
                      width: 0.5,
                    ),
                  ),
                ),
              // ── Cover art ─────────────────────────────────────
              Container(
                width: size * 0.58,
                height: size * 0.58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                child: ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: widget.imageUrl,
                    cacheKey: widget.cacheKey,
                    memCacheWidth: 400,
                    fit: BoxFit.cover,
                    placeholder:
                        (context, url) => Container(
                          color: const Color(0xFF2D1C0A),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: AppTheme.primary,
                            size: 40,
                          ),
                        ),
                    errorWidget:
                        (context, url, error) => Container(
                          color: const Color(0xFF2D1C0A),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: AppTheme.primary,
                            size: 40,
                          ),
                        ),
                  ),
                ),
              ),
              // ── Label central (trou) ──────────────────────────
              Container(
                width: size * 0.10,
                height: size * 0.10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primary,
                  border: Border.all(
                    color: const Color(0xFF2B1A10).withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
