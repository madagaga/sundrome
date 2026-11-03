import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'dart:math';

class MusicLoadingWidget extends StatefulWidget {
  const MusicLoadingWidget({super.key});

  @override
  State<MusicLoadingWidget> createState() => _MusicLoadingWidgetState();
}

class _MusicLoadingWidgetState extends State<MusicLoadingWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..repeat();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Equalizer animation
          SizedBox(
            height: 40,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (i) {
                    final t = sin(_controller.value * 2 * pi + i);
                    final h = 10 + 30 * (0.5 + 0.5 * t);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Container(
                        width: 6,
                        height: h,
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Loading...',
            style: AppTheme.label(10, letterSpacing: 2),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
