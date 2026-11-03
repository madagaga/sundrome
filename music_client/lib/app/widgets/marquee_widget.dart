import 'package:flutter/material.dart';
import 'package:marquee/marquee.dart';

class MarqueeText extends StatelessWidget {
  final String message;
  final double? maxWidth;
  final TextStyle? style;

  const MarqueeText({
    super.key,
    required this.message,
    this.maxWidth,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final TextStyle effectiveStyle =
        style ?? const TextStyle(fontSize: 16.0, fontWeight: FontWeight.normal);

    return LayoutBuilder(
      builder: (context, constraints) {
        final textPainter = TextPainter(
          text: TextSpan(text: message, style: effectiveStyle),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout(maxWidth: constraints.maxWidth);

        if (textPainter.didExceedMaxLines) {
          return SizedBox(
            height: textPainter.size.height,
            width: textPainter.size.width ,
            child: Marquee(
              text: message,
              style: effectiveStyle,
              scrollAxis: Axis.horizontal,
              crossAxisAlignment: CrossAxisAlignment.start,
              blankSpace: 20.0,
              velocity: 50.0,
              pauseAfterRound: const Duration(seconds: 1),
              startPadding: 5.0,
              accelerationDuration: const Duration(seconds: 1),
              accelerationCurve: Curves.linear,
              decelerationDuration: const Duration(milliseconds: 500),
              decelerationCurve: Curves.easeOut,
            ),
          );
        } else {
          return Text(
            message,
            style: effectiveStyle,
            textAlign: TextAlign.center,
            maxLines: 1,
          );
        }
      },
    );
  }
}
