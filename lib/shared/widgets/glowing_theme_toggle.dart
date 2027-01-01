import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

/// Tactile Light/Dark Capsule Toggle with Orbiting Glowing Knob & Dot-Matrix
/// Sun ↔ Crescent Moon icon ported faithfully from `GlowingThemeToggleView.java`.
///
/// Zero glow at rest; the orbiting volumetric halo, inner light wash, and
/// white-hot filament appear ONLY while pressed or sliding.
class GlowingThemeToggle extends StatefulWidget {
  const GlowingThemeToggle({
    super.key,
    required this.isDark,
    required this.onToggle,
    this.width = 62,
    this.height = 34,
  });

  final bool isDark;
  final ValueChanged<bool> onToggle;
  final double width;
  final double height;

  @override
  State<GlowingThemeToggle> createState() => _GlowingThemeToggleState();
}

class _GlowingThemeToggleState extends State<GlowingThemeToggle>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _glowController;
  late final AnimationController _orbitController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    // 0.0 = Dark (left), 1.0 = Light (right) — exact match to reference APK.
    _slideController = AnimationController(
      vsync: this,
      value: widget.isDark ? 0.0 : 1.0,
      duration: const Duration(milliseconds: 280),
    );
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      reverseDuration: const Duration(milliseconds: 240),
    )..addStatusListener((status) {
        if (status == AnimationStatus.dismissed && !_isPressed) {
          _orbitController.stop();
        }
      });
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didUpdateWidget(covariant GlowingThemeToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isDark != widget.isDark) {
      final target = widget.isDark ? 0.0 : 1.0;
      _slideController.animateTo(
        target,
        curve: Curves.easeOutBack,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _glowController.dispose();
    _orbitController.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (_isPressed == pressed) return;
    _isPressed = pressed;
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (pressed) {
      if (!reducedMotion && !_orbitController.isAnimating) {
        _orbitController.repeat();
      }
      _glowController.forward();
    } else {
      _glowController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: !widget.isDark,
      button: true,
      label: widget.isDark
          ? 'Theme toggle: Dark mode. Tap to switch to Light mode.'
          : 'Theme toggle: Light mode. Tap to switch to Dark mode.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) {
          _setPressed(false);
          HapticFeedback.selectionClick();
          widget.onToggle(!widget.isDark);
        },
        onTapCancel: () => _setPressed(false),
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[
              _slideController,
              _glowController,
              _orbitController,
            ]),
            builder: (context, _) {
              final progress = _slideController.value.clamp(0.0, 1.0);
              final glow = _glowController.value.clamp(0.0, 1.0);
              final angleDeg =
                  (widget.isDark ? 225.0 : 42.0) - (_orbitController.value * 360.0);
              return CustomPaint(
                painter: _GlowingTogglePainter(
                  progress: progress,
                  glowIntensity: glow,
                  glowAngleDeg: angleDeg,
                  knobScale: 1.0 - (0.035 * glow),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GlowingTogglePainter extends CustomPainter {
  const _GlowingTogglePainter({
    required this.progress,
    required this.glowIntensity,
    required this.glowAngleDeg,
    required this.knobScale,
  });

  final double progress; // 0 = dark/left, 1 = light/right
  final double glowIntensity;
  final double glowAngleDeg;
  final double knobScale;

  static const Color _darkOuter = Color(0xFF2DD4BF);
  static const Color _lightOuter = Color(0xFFFF9E12);
  static const Color _darkMid = Color(0xFF6EB4FF);
  static const Color _lightMid = Color(0xFFFFCC30);
  static const Color _darkHot = Color(0xFFE0F7FF);
  static const Color _lightHot = Color(0xFFFFF6CC);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final t = progress;
    final gi = glowIntensity;
    final trackRadius = h / 2;
    final trackRect = Offset.zero & size;
    final trackRRect =
        RRect.fromRectAndRadius(trackRect, Radius.circular(trackRadius));

    final glowOuter = Color.lerp(_darkOuter, _lightOuter, t)!;
    final glowMid = Color.lerp(_darkMid, _lightMid, t)!;
    final glowHot = Color.lerp(_darkHot, _lightHot, t)!;

    // 1. Track fill (deep forest-teal <-> crisp mint-alabaster)
    final trTop = Color.lerp(
      const Color(0xFF0A3833),
      const Color(0xFFD8ECE8),
      t,
    )!;
    final trBot = Color.lerp(
      const Color(0xFF072824),
      const Color(0xFFEBF6F3),
      t,
    )!;
    final trackPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[trTop, trBot],
      ).createShader(trackRect);
    canvas.drawRRect(trackRRect, trackPaint);

    // Track crisp teal rim
    final borderColor = Color.lerp(
      const Color(0xFF5EEAD4),
      const Color(0xFF0E7C7B),
      t,
    )!;
    final trackStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = borderColor.withValues(alpha: 0.34 - 0.04 * t);
    canvas.drawRRect(trackRRect, trackStroke);

    // 2. Circular knob geometry
    final pad = h * 0.075;
    final knobSize = h - pad * 2;
    final travel = math.max(0.0, w - knobSize - pad * 2);
    final knobLeft = pad + t * travel;
    final knobTop = pad;
    final knobRect = Rect.fromLTWH(knobLeft, knobTop, knobSize, knobSize);
    final knobCenter = knobRect.center;
    final knobR = knobSize / 2;
    final knobRRect = RRect.fromRectAndRadius(knobRect, Radius.circular(knobR));

    canvas.save();
    canvas.translate(knobCenter.dx, knobCenter.dy);
    canvas.scale(knobScale);
    canvas.translate(-knobCenter.dx, -knobCenter.dy);

    final startRad = (glowAngleDeg - 58.0 - 90.0) * math.pi / 180.0;
    final sweepTransform = GradientRotation(startRad);

    // 3. Pressed-only wide & tight volumetric halos around knob
    if (gi > 0.005) {
      final widePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0)
        ..shader = SweepGradient(
          colors: <Color>[
            Colors.transparent,
            glowOuter.withValues(alpha: 0.84 * gi),
            glowMid.withValues(alpha: 0.96 * gi),
            glowOuter.withValues(alpha: 0.72 * gi),
            Colors.transparent,
            Colors.transparent,
          ],
          stops: const <double>[0.01, 0.095, 0.161, 0.233, 0.33, 1.0],
          transform: sweepTransform,
        ).createShader(knobRect.inflate(2.5));
      canvas.drawCircle(knobCenter, knobR + 2.0, widePaint);
    }

    // 4. Knob body (emerald-slate <-> warm ivory)
    final kbTop = Color.lerp(
      const Color(0xFF1C665D),
      const Color(0xFFFFFFFF),
      t,
    )!;
    final kbBot = Color.lerp(
      const Color(0xFF0E403A),
      const Color(0xFFECF6F3),
      t,
    )!;
    final knobPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[kbTop, kbBot],
      ).createShader(knobRect);
    canvas.drawRRect(knobRRect, knobPaint);

    // 5. Directional inner light wash (visible ONLY when pressed/sliding)
    if (gi > 0.005) {
      final rad = (glowAngleDeg - 90.0) * math.pi / 180.0;
      final washPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment(math.cos(rad) * 0.8, math.sin(rad) * 0.8),
          radius: 1.15,
          colors: <Color>[
            glowHot.withValues(alpha: 0.52 * gi),
            glowMid.withValues(alpha: 0.32 * gi),
            glowOuter.withValues(alpha: 0.12 * gi),
            Colors.transparent,
          ],
          stops: const <double>[0.0, 0.34, 0.62, 0.88],
        ).createShader(knobRect);
      canvas.drawRRect(knobRRect, washPaint);
    }

    // 6. Dot-matrix Sun <-> Crescent Moon + Stars icon inside knob
    _drawDotMatrixGlyph(canvas, knobCenter, knobSize, t);

    // 7. Knob perimeter rim (subtle resting bevel or glowing orbiting arc when active)
    if (gi > 0.005) {
      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..shader = SweepGradient(
          colors: <Color>[
            Colors.white.withValues(alpha: 0.20 * gi),
            glowOuter.withValues(alpha: 0.90 * gi),
            glowMid.withValues(alpha: 1.0 * gi),
            glowHot.withValues(alpha: 1.0 * gi),
            glowMid.withValues(alpha: 0.95 * gi),
            Colors.white.withValues(alpha: 0.20 * gi),
            Colors.white.withValues(alpha: 0.20 * gi),
          ],
          stops: const <double>[0.0, 0.05, 0.117, 0.161, 0.211, 0.33, 1.0],
          transform: sweepTransform,
        ).createShader(knobRect);
      canvas.drawCircle(knobCenter, knobR, rimPaint);
    } else {
      final restRim = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = Colors.white.withValues(alpha: 0.18 + 0.24 * t);
      canvas.drawCircle(knobCenter, knobR, restRim);
    }

    canvas.restore();
  }

  void _drawDotMatrixGlyph(
    Canvas canvas,
    Offset center,
    double knobSize,
    double t,
  ) {
    final unit = knobSize / 16.0;
    final dot = math.max(1.15, unit * 0.72);
    final dotPaint = Paint()..style = PaintingStyle.fill;

    // Moon + stars fade out as t -> 1
    final moonAlpha = (1.0 - t * 1.45).clamp(0.0, 1.0);
    if (moonAlpha > 0.02) {
      dotPaint.color = const Color(0xFFF8FAFF).withValues(alpha: moonAlpha);
      for (int y = -4; y <= 4; y++) {
        for (int x = -4; x <= 4; x++) {
          final dMain = math.sqrt((x + 0.5) * (x + 0.5) + (y - 0.3) * (y - 0.3));
          final dCut = math.sqrt((x - 1.5) * (x - 1.5) + (y + 1.3) * (y + 1.3));
          if (dMain <= 3.7 && dCut > 3.1) {
            canvas.drawRect(
              Rect.fromCenter(
                center: Offset(center.dx + x * unit, center.dy + y * unit),
                width: dot,
                height: dot,
              ),
              dotPaint,
            );
          }
        }
      }
      // Twinkling pixel stars
      dotPaint.color = const Color(0xFF5EEAD4).withValues(alpha: 0.85 * moonAlpha);
      for (final star in const <Offset>[
        Offset(3.2, -2.8),
        Offset(1.4, -3.5),
        Offset(4.0, -0.6),
      ]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(center.dx + star.dx * unit, center.dy + star.dy * unit),
            width: dot * 0.9,
            height: dot * 0.9,
          ),
          dotPaint,
        );
      }
    }

    // Sun dot-matrix core + cardinal/diagonal rays fade in as t -> 1
    final sunAlpha = ((t - 0.30) * 1.45).clamp(0.0, 1.0);
    if (sunAlpha > 0.02) {
      dotPaint.color = const Color(0xFF222226).withValues(alpha: sunAlpha);
      for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
          if (x.abs() == 2 && y.abs() == 2) continue;
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(center.dx + x * unit, center.dy + y * unit),
              width: dot,
              height: dot,
            ),
            dotPaint,
          );
        }
      }
      // 4 cardinal + 4 diagonal pixel rays
      for (final ray in const <Offset>[
        Offset(0, -4),
        Offset(0, 4),
        Offset(-4, 0),
        Offset(4, 0),
        Offset(-3, -3),
        Offset(3, -3),
        Offset(-3, 3),
        Offset(3, 3),
      ]) {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(center.dx + ray.dx * unit, center.dy + ray.dy * unit),
            width: dot * 0.95,
            height: dot * 0.95,
          ),
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlowingTogglePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.glowIntensity != glowIntensity ||
        oldDelegate.glowAngleDeg != glowAngleDeg ||
        oldDelegate.knobScale != knobScale;
  }
}
