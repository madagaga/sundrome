import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Geometric cover art placeholder — Direction A "Sun Faded" style.
/// Used for local mixes and any playlist without a real cover art.
class SleeveCover extends StatelessWidget {
  final double size;
  final SleevePalette palette;
  final SleeveFill fill;
  final double borderRadius;

  const SleeveCover({
    super.key,
    required this.size,
    this.palette = SleevePalette.sienna,
    this.fill = SleeveFill.sun,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: CustomPaint(
        size: Size(size, size),
        painter: _SleevePainter(palette: palette, fill: fill),
      ),
    );
  }
}

enum SleevePalette { sienna, mustard, forest, ocean }
enum SleeveFill { sun, eclipse, wave, lines }

class _SleevePainter extends CustomPainter {
  final SleevePalette palette;
  final SleeveFill fill;

  const _SleevePainter({required this.palette, required this.fill});

  (Color, Color, Color) get _colors => switch (palette) {
    SleevePalette.sienna  => (const Color(0xFFB53A2A), const Color(0xFF7A2418), const Color(0xFFE8B557)),
    SleevePalette.mustard => (const Color(0xFFC97B22), const Color(0xFF7A4A10), const Color(0xFFE8DDC6)),
    SleevePalette.forest  => (const Color(0xFF5B7548), const Color(0xFF2D3A22), const Color(0xFFC97B22)),
    SleevePalette.ocean   => (const Color(0xFF3A6EA5), const Color(0xFF1F3A5C), const Color(0xFFE8B557)),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final (c1, c2, c3) = _colors;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // Background gradient
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ).createShader(rect),
    );

    switch (fill) {
      case SleeveFill.sun:
        _drawSun(canvas, size, c3, c2);
      case SleeveFill.eclipse:
        _drawEclipse(canvas, size, c3, c1);
      case SleeveFill.wave:
        _drawWave(canvas, size, c3, c2);
      case SleeveFill.lines:
        _drawLines(canvas, size, c3);
    }
  }

  void _drawSun(Canvas canvas, Size s, Color sun, Color horizon) {
    final paint = Paint()..color = sun;
    // Sun circle (slightly below center)
    canvas.drawCircle(Offset(s.width * 0.5, s.height * 0.68), s.width * 0.28, paint);
    // Horizon bar
    canvas.drawRect(
      Rect.fromLTWH(0, s.height * 0.70, s.width, s.height * 0.30),
      Paint()..color = horizon.withValues(alpha: 0.6),
    );
  }

  void _drawEclipse(Canvas canvas, Size s, Color fg, Color bg) {
    canvas.drawCircle(
      Offset(s.width * 0.5, s.height * 0.5), s.width * 0.38,
      Paint()..color = fg,
    );
    canvas.drawCircle(
      Offset(s.width * 0.62, s.height * 0.42), s.width * 0.34,
      Paint()..color = bg,
    );
  }

  void _drawWave(Canvas canvas, Size s, Color fg, Color fg2) {
    final path1 = Path()
      ..moveTo(0, s.height * 0.60)
      ..quadraticBezierTo(s.width * 0.25, s.height * 0.40, s.width * 0.5, s.height * 0.60)
      ..quadraticBezierTo(s.width * 0.75, s.height * 0.80, s.width, s.height * 0.60)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(path1, Paint()..color = fg.withValues(alpha: 0.85));

    final path2 = Path()
      ..moveTo(0, s.height * 0.75)
      ..quadraticBezierTo(s.width * 0.25, s.height * 0.55, s.width * 0.5, s.height * 0.75)
      ..quadraticBezierTo(s.width * 0.75, s.height * 0.95, s.width, s.height * 0.75)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(path2, Paint()..color = fg2);
  }

  void _drawLines(Canvas canvas, Size s, Color fg) {
    final paint = Paint()..color = fg;
    for (int i = 0; i < 4; i++) {
      final y = s.height * (0.20 + i * 0.18);
      canvas.drawRect(Rect.fromLTWH(0, y, s.width, s.height * 0.06), paint);
      paint.color = fg.withValues(alpha: 1.0 - i * 0.18);
    }
  }

  @override
  bool shouldRepaint(_SleevePainter old) => old.palette != palette || old.fill != fill;
}
