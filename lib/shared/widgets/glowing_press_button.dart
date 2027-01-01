import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Pressed-only Glowing Knob wrapper ported faithfully from the reference
/// Helpster Care Android prototype (`GlowingPressOverlayView.java`).
///
/// Completely invisible and dormant (zero ticker frames) at rest.
/// The instant the wrapped button or card receives pointer down, it scales to
/// `0.965` and renders the orbiting volumetric halo, tight near-edge glow,
/// directional inner light wash, `2.6px` orbiting perimeter rim arc, and
/// white-hot core filament, then smoothly fades out on release.
class GlowingPressButton extends StatefulWidget {
  const GlowingPressButton({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 14,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final bool enabled;

  @override
  State<GlowingPressButton> createState() => _GlowingPressButtonState();
}

class _GlowingPressButtonState extends State<GlowingPressButton>
    with TickerProviderStateMixin {
  late final AnimationController _orbitController;
  late final AnimationController _intensityController;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2570),
    );
    _intensityController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      reverseDuration: const Duration(milliseconds: 240),
    )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && !_pressed) {
          _orbitController.stop();
        }
      });
  }

  @override
  void dispose() {
    _orbitController.dispose();
    _intensityController.dispose();
    super.dispose();
  }

  void _handleDown() {
    if (!widget.enabled || widget.onTap == null) return;
    _pressed = true;
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reducedMotion && !_orbitController.isAnimating) {
      _orbitController.repeat();
    }
    _intensityController.forward();
  }

  void _handleUp() {
    if (!_pressed) return;
    _pressed = false;
    _intensityController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _handleDown(),
      onTapUp: (_) => _handleUp(),
      onTapCancel: _handleUp,
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _orbitController,
          _intensityController,
        ]),
        builder: (context, child) {
          final intensity = _intensityController.value;
          final scale = 1.0 - (0.035 * intensity);
          final angleDeg =
              (isDark ? 225.0 : 42.0) - (_orbitController.value * 360.0);

          return Transform.scale(
            scale: scale,
            child: CustomPaint(
              foregroundPainter: intensity > 0.004
                  ? _GlowingPressPainter(
                      intensity: intensity,
                      angleDeg: angleDeg,
                      radius: widget.borderRadius,
                      isDark: isDark,
                    )
                  : null,
              child: child,
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _GlowingPressPainter extends CustomPainter {
  const _GlowingPressPainter({
    required this.intensity,
    required this.angleDeg,
    required this.radius,
    required this.isDark,
  });

  final double intensity;
  final double angleDeg;
  final double radius;
  final bool isDark;

  static const Color _darkOuter = Color(0xFF4466FF);
  static const Color _lightOuter = Color(0xFFFF9E12);
  static const Color _darkMid = Color(0xFF84A6FF);
  static const Color _lightMid = Color(0xFFFFCC30);
  static const Color _darkHot = Color(0xFFE0ECFF);
  static const Color _lightHot = Color(0xFFFFF6CC);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1 || size.height <= 1 || intensity <= 0.004) return;

    final outer = isDark ? _darkOuter : _lightOuter;
    final mid = isDark ? _darkMid : _lightMid;
    final hot = isDark ? _darkHot : _lightHot;

    final r = math.min(radius, math.min(size.width, size.height) * 0.5);
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(r));
    final startRad = (angleDeg - 58.0 - 90.0) * math.pi / 180.0;
    final sweepTransform = GradientRotation(startRad);

    // 1. Wide outer volumetric halo
    final wideRect = rect.inflate(2.0);
    final widePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9.0)
      ..shader = SweepGradient(
        colors: <Color>[
          Colors.transparent,
          outer.withValues(alpha: 0.78 * intensity),
          mid.withValues(alpha: 0.92 * intensity),
          outer.withValues(alpha: 0.68 * intensity),
          Colors.transparent,
          Colors.transparent,
        ],
        stops: const <double>[0.01, 0.095, 0.161, 0.233, 0.34, 1.0],
        transform: sweepTransform,
      ).createShader(wideRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(wideRect, Radius.circular(r + 2.0)),
      widePaint,
    );

    // 2. Tight near-edge glow
    final tightRect = rect.inflate(0.8);
    final tightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.8)
      ..shader = SweepGradient(
        colors: <Color>[
          Colors.transparent,
          outer.withValues(alpha: 0.18 * intensity),
          mid.withValues(alpha: 0.94 * intensity),
          hot.withValues(alpha: 1.0 * intensity),
          mid.withValues(alpha: 0.88 * intensity),
          Colors.transparent,
          Colors.transparent,
        ],
        stops: const <double>[0.0, 0.028, 0.111, 0.161, 0.217, 0.32, 1.0],
        transform: sweepTransform,
      ).createShader(tightRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tightRect, Radius.circular(r + 0.8)),
      tightPaint,
    );

    // 3. Directional inner light wash tracking the orbiting arc
    final rad = (angleDeg - 90.0) * math.pi / 180.0;
    final alignX = math.cos(rad) * 0.84;
    final alignY = math.sin(rad) * 0.84;
    final washPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(alignX, alignY),
        radius: 1.15,
        colors: <Color>[
          hot.withValues(alpha: 0.36 * intensity),
          mid.withValues(alpha: 0.20 * intensity),
          outer.withValues(alpha: 0.08 * intensity),
          Colors.transparent,
        ],
        stops: const <double>[0.0, 0.36, 0.68, 0.92],
      ).createShader(rect);
    canvas.drawRRect(rrect, washPaint);

    // 4. Razor-sharp orbiting perimeter rim arc
    final rimBase = Colors.white.withValues(alpha: 0.16 * intensity);
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..shader = SweepGradient(
        colors: <Color>[
          rimBase,
          outer.withValues(alpha: 0.92 * intensity),
          mid.withValues(alpha: 1.0 * intensity),
          hot.withValues(alpha: 1.0 * intensity),
          mid.withValues(alpha: 0.95 * intensity),
          outer.withValues(alpha: 0.50 * intensity),
          rimBase,
          rimBase,
        ],
        stops: const <double>[0.0, 0.05, 0.117, 0.161, 0.211, 0.272, 0.34, 1.0],
        transform: sweepTransform,
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);

    // 5. White-hot inner filament along arc peak
    final corePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
      ..shader = SweepGradient(
        colors: <Color>[
          Colors.transparent,
          Colors.transparent,
          Colors.white.withValues(alpha: 0.98 * intensity),
          Colors.white.withValues(alpha: 0.98 * intensity),
          Colors.transparent,
          Colors.transparent,
        ],
        stops: const <double>[0.0, 0.061, 0.144, 0.178, 0.261, 1.0],
        transform: sweepTransform,
      ).createShader(rect);
    canvas.drawRRect(rrect, corePaint);
  }

  @override
  bool shouldRepaint(covariant _GlowingPressPainter oldDelegate) {
    return oldDelegate.intensity != intensity ||
        oldDelegate.angleDeg != angleDeg ||
        oldDelegate.isDark != isDark ||
        oldDelegate.radius != radius;
  }
}
