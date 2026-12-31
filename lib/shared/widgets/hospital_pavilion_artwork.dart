import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Custom sunlit medical pavilion vector artwork ported line-for-line from
/// `HospitalPavilionBannerView.java` for the Featured Patient Spotlight card.
class HospitalPavilionArtwork extends StatelessWidget {
  const HospitalPavilionArtwork({
    super.key,
    this.height = 152,
    this.borderRadius = 16,
  });

  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _HospitalPavilionPainter(
          isDark: isDark,
          cornerRadius: borderRadius,
        ),
      ),
    );
  }
}

class _HospitalPavilionPainter extends CustomPainter {
  const _HospitalPavilionPainter({
    required this.isDark,
    required this.cornerRadius,
  });

  final bool isDark;
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final fullRect = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(fullRect, Radius.circular(cornerRadius)),
    );

    final paint = Paint()..isAntiAlias = true;

    // 1. Sky gradient
    final skyRect = Rect.fromLTWH(0, 0, w, h * 0.75);
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? const <Color>[
              Color(0xFF0B2A2B),
              Color(0xFF113F3D),
              Color(0xFF1B524C),
            ]
          : const <Color>[
              Color(0xFFCBE8E6),
              Color(0xFFE3F4F1),
              Color(0xFFFFF4DE),
            ],
    ).createShader(skyRect);
    canvas.drawRect(skyRect, paint);

    // 2. Sun glow halo
    final sunCenter = Offset(w * 0.80, h * 0.25);
    final sunR = math.min(w, h) * 0.42;
    paint.shader = RadialGradient(
      colors: isDark
          ? const <Color>[
              Color(0x665EEAD4),
              Color(0x2214B8A6),
              Colors.transparent,
            ]
          : const <Color>[
              Color(0xCCFFF8DC),
              Color(0x44FDE68A),
              Colors.transparent,
            ],
    ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR));
    canvas.drawCircle(sunCenter, sunR, paint);
    paint.shader = null;

    paint.color = isDark ? const Color(0x99CCFBF1) : const Color(0xEFFFFFF2);
    canvas.drawCircle(sunCenter, math.min(w, h) * 0.085, paint);

    // 3. Soft distant clouds
    paint.color = isDark ? const Color(0x1E5EEAD4) : const Color(0xAAFFFFFF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.07, h * 0.16, w * 0.30, h * 0.25),
        Radius.circular(h * 0.05),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(w * 0.42, h * 0.12, w * 0.60, h * 0.19),
        Radius.circular(h * 0.04),
      ),
      paint,
    );

    // 4. Distant hills & foliage silhouettes
    final hillPath = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.22, h * 0.48, w * 0.46, h * 0.63)
      ..quadraticBezierTo(w * 0.72, h * 0.44, w, h * 0.62)
      ..lineTo(w, h * 0.78)
      ..lineTo(0, h * 0.78)
      ..close();
    paint.color = isDark ? const Color(0xFF0D3631) : const Color(0xFF7AB8A9);
    canvas.drawPath(hillPath, paint);

    // 5. Near greenery bank
    final bankPath = Path()
      ..moveTo(0, h * 0.74)
      ..quadraticBezierTo(w * 0.18, h * 0.59, w * 0.38, h * 0.72)
      ..lineTo(w, h * 0.72)
      ..lineTo(w, h * 0.80)
      ..lineTo(0, h * 0.80)
      ..close();
    paint.color = isDark ? const Color(0xFF0A2C27) : const Color(0xFF4F9B88);
    canvas.drawPath(bankPath, paint);

    // 6. Courtyard reflective water pool
    final poolRect = Rect.fromLTRB(0, h * 0.74, w, h);
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? const <Color>[Color(0xFF0B3030), Color(0xFF061E1E)]
          : const <Color>[Color(0xFF87C7C2), Color(0xFF3E7C7B)],
    ).createShader(poolRect);
    canvas.drawRect(poolRect, paint);
    paint.shader = null;

    // 7. Left & right low garden wings
    final bLeft = w * 0.20;
    final bRight = w * 0.80;
    final groundY = h * 0.75;

    paint.color = isDark ? const Color(0xFF183635) : const Color(0xFFE8F2F1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(bLeft - w * 0.08, h * 0.50, bLeft + w * 0.06, groundY),
        const Radius.circular(6),
      ),
      paint,
    );

    paint.color = isDark ? const Color(0xFF14302F) : const Color(0xFFDCECE9);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(bRight - w * 0.06, h * 0.52, bRight + w * 0.08, groundY),
        const Radius.circular(6),
      ),
      paint,
    );

    // 8. Main modern glass charity hospital pavilion
    final mLeft = w * 0.25;
    final mRight = w * 0.75;
    final mTop = h * 0.28;
    final mainRect = Rect.fromLTRB(mLeft, mTop, mRight, groundY);
    paint.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const <Color>[Color(0xFF1A3D3B), Color(0xFF112928)]
          : const <Color>[Color(0xFFFFFFFF), Color(0xFFDDEEEB)],
    ).createShader(mainRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(mainRect, const Radius.circular(8)),
      paint,
    );
    paint.shader = null;

    // Deep forest architectural roof overhang
    paint.color = const Color(0xFF0B3C37);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          mLeft - w * 0.025,
          mTop - h * 0.045,
          mRight + w * 0.025,
          mTop + h * 0.03,
        ),
        const Radius.circular(6),
      ),
      paint,
    );

    // 9. Warm glowing ward windows (3 rows x 6 cols)
    const cols = 6;
    const rows = 3;
    final padX = (mRight - mLeft) * 0.08;
    final padTop = (groundY - mTop) * 0.16;
    final gapX = (mRight - mLeft) * 0.035;
    final gapY = (groundY - mTop) * 0.09;
    final winW = ((mRight - mLeft) - padX * 2 - gapX * (cols - 1)) / cols;
    final winH = ((groundY - mTop) - padTop - gapY * rows - h * 0.07) / rows;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final wx = mLeft + padX + c * (winW + gapX);
        final wy = mTop + padTop + r * (winH + gapY);
        final warm = (r + c) % 3 != 0;
        paint.color = warm
            ? (isDark ? const Color(0xE6F59E0B) : const Color(0xCCFDE68A))
            : (isDark ? const Color(0x885EEAD4) : const Color(0xAA0E7C7B));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx, wy, winW, winH),
            const Radius.circular(3.5),
          ),
          paint,
        );
      }
    }

    // 10. Glass atrium entrance
    final entW = (mRight - mLeft) * 0.24;
    final entCx = w * 0.50;
    final entRect = Rect.fromLTRB(
      entCx - entW / 2,
      groundY - h * 0.17,
      entCx + entW / 2,
      groundY,
    );
    paint.color = const Color(0xFF062825);
    canvas.drawRRect(
      RRect.fromRectAndRadius(entRect, const Radius.circular(6)),
      paint,
    );
    paint.color = isDark ? const Color(0x555EEAD4) : const Color(0xCCFEF3C7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(entRect.deflate(2), const Radius.circular(4)),
      paint,
    );

    // 11. Elevated medical cross emblem badge
    final emR = math.min(w, h) * 0.095;
    final emCenter = Offset(entCx, mTop - h * 0.03);
    paint.color = const Color(0xFF062825);
    canvas.drawCircle(emCenter, emR, paint);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = const Color(0xFF5EEAD4);
    canvas.drawCircle(emCenter, emR, ringPaint);

    paint.color = Colors.white;
    final crossL = emR * 1.05;
    final crossT = emR * 0.36;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: emCenter, width: crossT, height: crossL),
        const Radius.circular(2.5),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: emCenter, width: crossL, height: crossT),
        const Radius.circular(2.5),
      ),
      paint,
    );

    // 12. Courtyard reflection ripples
    for (int i = 0; i < 4; i++) {
      final ry = h * (0.785 + i * 0.052);
      final rw = (mRight - mLeft) * (0.56 - i * 0.08);
      paint.color = i.isEven
          ? const Color(0x445EEAD4)
          : const Color(0x33FDE68A);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.50 - rw / 2, ry, rw, 2.2),
          const Radius.circular(2),
        ),
        paint,
      );
    }

    // 13. Foreground trees
    _drawTree(canvas, w * 0.10, groundY, h * 0.18, isDark);
    _drawTree(canvas, w * 0.16, groundY, h * 0.13, isDark);
    _drawTree(canvas, w * 0.87, groundY, h * 0.17, isDark);
    _drawTree(canvas, w * 0.93, groundY, h * 0.12, isDark);

    // 14. Dark bottom vignette for crisp badge & name readability
    final vigRect = Rect.fromLTRB(0, h * 0.52, w, h);
    paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[Colors.transparent, Color(0xC2062825)],
    ).createShader(vigRect);
    canvas.drawRect(vigRect, paint);

    canvas.restore();
  }

  void _drawTree(Canvas canvas, double cx, double groundY, double size, bool dark) {
    final p = Paint()..isAntiAlias = true;
    p.color = dark ? const Color(0xFF0D3F3B) : const Color(0xFF1D6E5C);
    canvas.drawCircle(Offset(cx, groundY - size * 0.72), size * 0.42, p);
    p.color = dark ? const Color(0xFF145C50) : const Color(0xFF2E8D74);
    canvas.drawCircle(
      Offset(cx - size * 0.18, groundY - size * 0.58),
      size * 0.28,
      p,
    );
    p.color = dark ? const Color(0xFF082420) : const Color(0xFF144D40);
    canvas.drawRect(
      Rect.fromLTRB(cx - size * 0.06, groundY - size * 0.42, cx + size * 0.06, groundY),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _HospitalPavilionPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.cornerRadius != cornerRadius;
  }
}
