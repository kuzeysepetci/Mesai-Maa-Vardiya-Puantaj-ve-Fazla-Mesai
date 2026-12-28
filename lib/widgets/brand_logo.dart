import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

class BrandLogoMark extends StatelessWidget {
  final double size;
  final Color primary;
  final Color secondary;
  final bool darkSurface;

  const BrandLogoMark({
    super.key,
    this.size = 38,
    required this.primary,
    required this.secondary,
    this.darkSurface = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: darkSurface
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
              : [const Color(0xFF0F2942), const Color(0xFF163A5F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.26),
        border: Border.all(
          color: secondary.withValues(alpha: 0.55),
          width: 1.15,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          'assets/images/app_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => CustomPaint(
            painter: _BankingEmblemPainter(
              primary: primary,
              secondary: secondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _BankingEmblemPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  _BankingEmblemPainter({
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final r = w * 0.33;

    // Dış hassas kadran yayı (Altın / Şampanya)
    final arcPaint = Paint()
      ..color = secondary
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.068;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi * 0.82,
      math.pi * 1.38,
      false,
      arcPaint,
    );

    // İç yükselen finansal sütunlar + saat ibresi (Zümrüt / Banka Mavisi)
    final barPaint = Paint()
      ..color = primary
      ..style = PaintingStyle.fill;

    final barW = w * 0.075;
    final baseBottom = h * 0.68;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.33, baseBottom - h * 0.16, barW, h * 0.16),
        const Radius.circular(2),
      ),
      barPaint..color = primary.withValues(alpha: 0.72),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.46, baseBottom - h * 0.26, barW, h * 0.26),
        const Radius.circular(2),
      ),
      barPaint..color = primary.withValues(alpha: 0.88),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.59, baseBottom - h * 0.37, barW, h * 0.37),
        const Radius.circular(2),
      ),
      barPaint..color = primary,
    );

    // Kuzey yıldızı / hassas merkez noktası
    final dotPaint = Paint()..color = secondary;
    canvas.drawCircle(Offset(w * 0.628, baseBottom - h * 0.42), w * 0.036, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _BankingEmblemPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

class SubtleBankingPatternBackground extends StatelessWidget {
  final Widget child;
  final Color lineColor;
  final Color glowColor;
  final Color backgroundColor;

  const SubtleBankingPatternBackground({
    super.key,
    required this.child,
    required this.lineColor,
    required this.glowColor,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _GuillocheBankingPatternPainter(
                  lineColor: lineColor,
                  glowColor: glowColor,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _GuillocheBankingPatternPainter extends CustomPainter {
  final Color lineColor;
  final Color glowColor;

  _GuillocheBankingPatternPainter({
    required this.lineColor,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Çok hafif üst köşe ambiyans ışığı (sırıtmaz, derinlik katar)
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.85, -0.85),
        radius: 0.95,
        colors: [
          glowColor.withValues(alpha: 0.055),
          glowColor.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glowPaint);

    // İnce banknot / mimari mikro-diyagonal ızgara (%2.8 opaklık)
    final gridPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.032)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    const double step = 38.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.55, size.height),
        gridPaint,
      );
    }

    // Sağ üstte çok silik geometrik banka halkaları
    final ringPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.038)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    final anchor = Offset(size.width * 0.92, 40);
    for (final r in [90.0, 145.0, 205.0]) {
      canvas.drawCircle(anchor, r, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GuillocheBankingPatternPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor || oldDelegate.glowColor != glowColor;
}
