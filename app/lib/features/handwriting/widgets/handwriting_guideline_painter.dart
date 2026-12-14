import 'package:flutter/material.dart';

enum HandwritingGuidelineLayout { uppercase, lowercase, sinhala }

/// Visual positions only, expressed as fractions of the available canvas.
/// Sinhala uses neutral boundaries pending review by a Sinhala educator.
class HandwritingGuidelineConfig {
  const HandwritingGuidelineConfig({
    required this.positions,
    required this.baselineIndex,
    this.dashedIndex,
  });

  final List<double> positions;
  final int baselineIndex;
  final int? dashedIndex;

  static const uppercase = HandwritingGuidelineConfig(
    positions: [.25, .5, .75],
    baselineIndex: 2,
    dashedIndex: 1,
  );
  static const lowercase = HandwritingGuidelineConfig(
    positions: [.2, .4, .6, .8],
    baselineIndex: 2,
    dashedIndex: 1,
  );
  // Generous margins leave room for Sinhala hooks and extensions.
  static const sinhala = HandwritingGuidelineConfig(
    positions: [.35, .65],
    baselineIndex: 1,
  );

  static HandwritingGuidelineConfig forLayout(
          HandwritingGuidelineLayout layout) =>
      switch (layout) {
        HandwritingGuidelineLayout.uppercase => uppercase,
        HandwritingGuidelineLayout.lowercase => lowercase,
        HandwritingGuidelineLayout.sinhala => sinhala,
      };
}

/// Paints behind the stroke export boundary and never receives touch points.
class HandwritingGuidelinePainter extends CustomPainter {
  const HandwritingGuidelinePainter(this.config);

  static const primaryColor = Color(0xFF527BA8);
  static const baselineColor = Color(0xFF345E91);

  final HandwritingGuidelineConfig config;

  @override
  void paint(Canvas canvas, Size size) {
    final left = size.width * .06;
    final right = size.width * .94;
    for (var i = 0; i < config.positions.length; i++) {
      final y = size.height * config.positions[i];
      final paint = Paint()
        ..color = i == config.baselineIndex ? baselineColor : primaryColor
        ..strokeWidth = i == config.baselineIndex ? 3 : 2.5;
      if (i == config.dashedIndex) {
        for (var x = left; x < right; x += 13) {
          canvas.drawLine(
              Offset(x, y), Offset((x + 8).clamp(left, right), y), paint);
        }
      } else {
        canvas.drawLine(Offset(left, y), Offset(right, y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(HandwritingGuidelinePainter oldDelegate) =>
      config != oldDelegate.config;
}

class RuledHandwritingBackground extends StatelessWidget {
  const RuledHandwritingBackground({
    super.key,
    required this.layout,
    required this.child,
  });

  final HandwritingGuidelineLayout layout;
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.white,
        child: CustomPaint(
          painter: HandwritingGuidelinePainter(
            HandwritingGuidelineConfig.forLayout(layout),
          ),
          child: child,
        ),
      );
}
