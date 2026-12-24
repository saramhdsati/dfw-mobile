import 'package:material_ui/material_ui.dart';

/// Renders the exact DFW vector monogram + sweeping fashion ribbon from dfw-reference.
class DfwVectorLogo extends StatelessWidget {
  final double width;
  final Color color;
  final bool showSubtitle;
  final double dProgress;
  final double fProgress;
  final double wProgress;
  final double ribbonProgress;
  final double subtitleProgress;

  const DfwVectorLogo({
    super.key,
    this.width = 240,
    this.color = Colors.white,
    this.showSubtitle = true,
    this.dProgress = 1,
    this.fProgress = 1,
    this.wProgress = 1,
    this.ribbonProgress = 1,
    this.subtitleProgress = 1,
  });

  @override
  Widget build(BuildContext context) {
    final markHeight = width * (200 / 600);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: width,
            height: markHeight,
            child: CustomPaint(
              painter: _DfwLogoPainter(
                color: color,
                dProgress: dProgress,
                fProgress: fProgress,
                wProgress: wProgress,
                ribbonProgress: ribbonProgress,
              ),
            ),
          ),
          if (showSubtitle) ...[
            const SizedBox(height: 6),
            Opacity(
              opacity: subtitleProgress.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - subtitleProgress.clamp(0.0, 1.0)) * 8),
                child: Text(
                  'DIGITAL FASHION WORLD',
                  style: TextStyle(
                    color: color.withValues(alpha: 0.92),
                    fontSize: (width * 0.044).clamp(9.0, 14.0),
                    fontWeight: FontWeight.w600,
                    letterSpacing: (width * 0.015).clamp(2.5, 5.5),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DfwLogoPainter extends CustomPainter {
  final Color color;
  final double dProgress;
  final double fProgress;
  final double wProgress;
  final double ribbonProgress;

  const _DfwLogoPainter({
    required this.color,
    required this.dProgress,
    required this.fProgress,
    required this.wProgress,
    required this.ribbonProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 600.0;
    final sy = size.height / 200.0;
    canvas.save();
    canvas.scale(sx, sy);

    void drawPiece(
      double progress,
      Path Function() buildPath, {
      bool clipSweep = false,
      double anchorX = 0,
    }) {
      final p = progress.clamp(0.0, 1.0);
      if (p <= 0) return;
      final paint = Paint()
        ..color = color.withValues(alpha: p)
        ..style = PaintingStyle.fill;
      canvas.save();
      if (clipSweep) {
        canvas.clipRect(Rect.fromLTWH(0, 0, 600 * p, 200));
      } else {
        final scale = 0.90 + (0.10 * p);
        canvas.translate(-26 * (1 - p), 0);
        canvas.translate(anchorX, 100);
        canvas.scale(scale, scale);
        canvas.translate(-anchorX, -100);
      }
      canvas.drawPath(buildPath(), paint);
      canvas.restore();
    }

    drawPiece(
      dProgress,
      () {
        return Path()
          ..moveTo(48, 24)
          ..lineTo(118, 24)
          ..cubicTo(174, 24, 210, 54, 218, 90)
          ..cubicTo(202, 84, 184, 80, 166, 80)
          ..cubicTo(154, 49, 128, 36, 96, 36)
          ..lineTo(96, 108)
          ..cubicTo(78, 122, 64, 136, 52, 148)
          ..lineTo(52, 44)
          ..cubicTo(52, 32, 48, 27, 40, 24)
          ..close()
          ..moveTo(96, 168)
          ..cubicTo(128, 168, 156, 150, 168, 122)
          ..cubicTo(184, 126, 198, 134, 212, 144)
          ..cubicTo(192, 174, 156, 188, 112, 188)
          ..lineTo(96, 188)
          ..close();
      },
      anchorX: 128,
    );

    drawPiece(
      fProgress,
      () {
        return Path()
          ..moveTo(220, 24)
          ..lineTo(352, 24)
          ..lineTo(352, 36)
          ..lineTo(266, 36)
          ..lineTo(266, 102)
          ..cubicTo(284, 86, 308, 82, 328, 76)
          ..lineTo(328, 98)
          ..cubicTo(306, 94, 276, 96, 266, 114)
          ..lineTo(266, 120)
          ..cubicTo(250, 106, 236, 96, 226, 90)
          ..lineTo(226, 42)
          ..cubicTo(226, 32, 224, 27, 220, 24)
          ..close();
      },
      anchorX: 280,
    );

    drawPiece(
      wProgress,
      () {
        return Path()
          ..moveTo(322, 24)
          ..lineTo(352, 24)
          ..lineTo(398, 122)
          ..lineTo(438, 24)
          ..lineTo(444, 24)
          ..lineTo(490, 122)
          ..lineTo(516, 54)
          ..cubicTo(528, 24, 552, 12, 588, 12)
          ..cubicTo(562, 18, 542, 36, 528, 68)
          ..lineTo(474, 184)
          ..lineTo(470, 184)
          ..lineTo(424, 84)
          ..lineTo(384, 184)
          ..lineTo(380, 184)
          ..lineTo(328, 54)
          ..cubicTo(324, 42, 322, 32, 322, 24)
          ..close();
      },
      anchorX: 440,
    );

    drawPiece(
      ribbonProgress,
      () {
        return Path()
          ..moveTo(14, 184)
          ..cubicTo(48, 176, 74, 146, 104, 118)
          ..cubicTo(138, 86, 178, 78, 216, 92)
          ..cubicTo(248, 104, 276, 132, 308, 152)
          ..cubicTo(336, 168, 362, 172, 384, 158)
          ..cubicTo(362, 184, 328, 192, 292, 178)
          ..cubicTo(258, 164, 228, 132, 194, 116)
          ..cubicTo(162, 102, 128, 108, 104, 136)
          ..cubicTo(84, 158, 90, 182, 112, 188)
          ..cubicTo(78, 188, 46, 184, 14, 184)
          ..close();
      },
      clipSweep: true,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DfwLogoPainter old) =>
      old.color != color ||
      old.dProgress != dProgress ||
      old.fProgress != fProgress ||
      old.wProgress != wProgress ||
      old.ribbonProgress != ribbonProgress;
}

class DfwMonogramBadge extends StatelessWidget {
  final double size;
  const DfwMonogramBadge({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF762F3B),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        'DFW',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.28,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
