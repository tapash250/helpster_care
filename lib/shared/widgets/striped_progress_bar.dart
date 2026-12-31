import 'package:material_ui/material_ui.dart';

/// Diagonal-striped pill progress bar ported from `StripedProgressBarView.java`
/// for the 2x2 always-dark gradient KPI cards.
class StripedProgressBar extends StatelessWidget {
  const StripedProgressBar({
    super.key,
    required this.progress,
    required this.trackColor,
    required this.stripeColorA,
    required this.stripeColorB,
    this.height = 9,
  });

  final double progress;
  final Color trackColor;
  final Color stripeColorA;
  final Color stripeColorB;
  final double height;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.05, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: clamped * 0.4, end: clamped),
      duration: const Duration(milliseconds: 420),
      curve: Curves.decelerate,
      builder: (context, value, _) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _StripedProgressPainter(
              progress: value,
              trackColor: trackColor,
              stripeA: stripeColorA,
              stripeB: stripeColorB,
            ),
          ),
        );
      },
    );
  }
}

class _StripedProgressPainter extends CustomPainter {
  const _StripedProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.stripeA,
    required this.stripeB,
  });

  final double progress;
  final Color trackColor;
  final Color stripeA;
  final Color stripeB;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final h = size.height;
    final r = Radius.circular(h / 2);

    // Track pill
    final trackPaint = Paint()..color = trackColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      trackPaint,
    );

    // Filled diagonal-striped pill
    final fillW = (size.width * progress).clamp(h, size.width);
    final fillRect = Rect.fromLTWH(0, 0, fillW, h);
    final fillRRect = RRect.fromRectAndRadius(fillRect, r);

    canvas.save();
    canvas.clipRRect(fillRRect);

    final basePaint = Paint()..color = stripeB;
    canvas.drawRect(fillRect, basePaint);

    final stripeWidth = (h * 0.52).clamp(3.0, 8.0);
    final step = stripeWidth * 1.95;
    final stripePaint = Paint()
      ..color = stripeA
      ..strokeWidth = stripeWidth
      ..style = PaintingStyle.stroke;

    for (double x = -h; x < fillW + h; x += step) {
      canvas.drawLine(Offset(x, h + 4), Offset(x + h, -4), stripePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StripedProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.stripeA != stripeA ||
        oldDelegate.stripeB != stripeB;
  }
}
