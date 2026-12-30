import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:helpster_care/app/theme/animations.dart';
import 'package:helpster_care/app/theme/theme_extensions.dart';

/// Harmonized pill-capsule Light/Dark toggle with press-only orbiting glowing knob
/// (AGENTS.md §8 — carried forward from the Helpster Care Android UX).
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _orbitController;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
  }

  @override
  void dispose() {
    _orbitController.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (_isPressed == pressed) return;
    setState(() => _isPressed = pressed);
    if (pressed) {
      _orbitController.repeat();
    } else {
      _orbitController.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.helpsterColors;
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Semantics(
      toggled: widget.isDark,
      button: true,
      label: widget.isDark ? 'Switch to light theme' : 'Switch to dark theme',
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) {
          _setPressed(false);
          widget.onToggle(!widget.isDark);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            child: AnimatedBuilder(
              animation: _orbitController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _isPressed
                      ? _OrbitGlowPainter(
                          progress: reduceMotion ? 0 : _orbitController.value,
                          glowColor: semantic.aiGlow,
                          accentColor: semantic.aiAccent,
                        )
                      : null,
                  child: child,
                );
              },
              child: AnimatedContainer(
                duration: reduceMotion ? Duration.zero : AppAnimation.fast,
                width: widget.width,
                height: widget.height,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: semantic.toggleTrack,
                  borderRadius: BorderRadius.circular(widget.height / 2),
                  border: Border.all(
                    color: _isPressed ? semantic.aiGlow : semantic.borderSubtle,
                    width: _isPressed ? 1.5 : 1.0,
                  ),
                ),
                child: AnimatedAlign(
                  duration: reduceMotion ? Duration.zero : AppAnimation.medium,
                  curve: Curves.easeOutCubic,
                  alignment: widget.isDark
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: widget.height - 6,
                    height: widget.height - 6,
                    decoration: BoxDecoration(
                      color: semantic.toggleKnob,
                      shape: BoxShape.circle,
                      boxShadow: _isPressed
                          ? <BoxShadow>[
                              BoxShadow(
                                color: semantic.aiGlow.withValues(alpha: 0.55),
                                blurRadius: 10,
                                spreadRadius: 1,
                              ),
                            ]
                          : <BoxShadow>[
                              BoxShadow(
                                color: scheme.shadow.withValues(alpha: 0.14),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                    ),
                    child: Icon(
                      widget.isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      size: 16,
                      color: widget.isDark ? semantic.aiGlow : scheme.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitGlowPainter extends CustomPainter {
  const _OrbitGlowPainter({
    required this.progress,
    required this.glowColor,
    required this.accentColor,
  });

  final double progress;
  final Color glowColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.inflate(2),
      Radius.circular(size.height / 2 + 2),
    );
    final shader = SweepGradient(
      colors: <Color>[
        glowColor.withValues(alpha: 0.0),
        glowColor,
        accentColor,
        glowColor.withValues(alpha: 0.0),
      ],
      transform: GradientRotation(progress * 2 * math.pi),
    ).createShader(rect);

    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(_OrbitGlowPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.glowColor != glowColor;
}
