import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/radius.dart';
import 'package:helpster_care/app/theme/spacing.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';

/// Single monthly/daily bar entry for [StripedCapsuleChart].
@immutable
class StripedBarDatum {
  const StripedBarDatum({
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  final String label;
  final double value;
  final bool highlighted;
}

/// Tactile striped capsule bar chart for monthly outcomes & occupancy trends
/// (AGENTS.md §8 — carried forward from the Helpster Care Android UX).
class StripedCapsuleChart extends StatelessWidget {
  const StripedCapsuleChart({super.key, required this.data, this.height = 148});

  final List<StripedBarDatum> data;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.helpsterColors;
    final maxVal = data.fold<double>(
      1,
      (prev, item) => item.value > prev ? item.value : prev,
    );

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.map((item) {
          final ratio = (item.value / maxVal).clamp(0.08, 1.0);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    item.value.toStringAsFixed(0),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: item.highlighted
                          ? semantic.aiGlow
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: ratio,
                        widthFactor: 0.72,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: CustomPaint(
                            painter: _DiagonalStripePainter(
                              baseColor: item.highlighted
                                  ? semantic.aiGlow
                                  : semantic.stripeFill,
                              stripeColor: theme.colorScheme.surface.withValues(
                                alpha: 0.22,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Striped linear progress bar for bed occupancy, AI quota & storage usage.
class StripedProgressBar extends StatelessWidget {
  const StripedProgressBar({
    super.key,
    required this.progress,
    this.height = 12,
    this.fillColor,
  });

  final double progress;
  final double height;
  final Color? fillColor;

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    final clamped = progress.clamp(0.0, 1.0);
    final effectiveFill =
        fillColor ??
        (clamped >= 0.85
            ? semantic.danger
            : clamped >= 0.70
            ? semantic.warning
            : semantic.stripeFill);

    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: semantic.stripeTrack,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: clamped,
          child: CustomPaint(
            painter: _DiagonalStripePainter(
              baseColor: effectiveFill,
              stripeColor: Theme.of(context).colorScheme.surface
                  .withValues(alpha: 0.24),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiagonalStripePainter extends CustomPainter {
  const _DiagonalStripePainter({
    required this.baseColor,
    required this.stripeColor,
  });

  final Color baseColor;
  final Color stripeColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = baseColor);
    final stripePaint = Paint()
      ..color = stripeColor
      ..strokeWidth = 3;
    const step = 10.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        stripePaint,
      );
    }
  }

  @override
  bool shouldRepaint(_DiagonalStripePainter oldDelegate) =>
      oldDelegate.baseColor != baseColor ||
      oldDelegate.stripeColor != stripeColor;
}
