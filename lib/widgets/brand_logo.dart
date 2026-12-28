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

    final dotPaint = Paint()..color = secondary;
    canvas.drawCircle(
        Offset(w * 0.628, baseBottom - h * 0.42), w * 0.036, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _BankingEmblemPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

/// Abartısız, yavaş nefes alan (18 sn döngülü) Revolut Ultra / Özel Bankacılık arka planı
class SubtleBankingPatternBackground extends StatefulWidget {
  final Widget child;
  final Color lineColor;
  final Color glowColor;
  final Color secondaryGlowColor;
  final Color backgroundColor;

  const SubtleBankingPatternBackground({
    super.key,
    required this.child,
    required this.lineColor,
    required this.glowColor,
    this.secondaryGlowColor = const Color(0xFFD4AF37),
    required this.backgroundColor,
  });

  @override
  State<SubtleBankingPatternBackground> createState() =>
      _SubtleBankingPatternBackgroundState();
}

class _SubtleBankingPatternBackgroundState
    extends State<SubtleBankingPatternBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: widget.backgroundColor,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ambientCtrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _AnimatedGuillocheBankingPainter(
                      phase: _ambientCtrl.value,
                      lineColor: widget.lineColor,
                      glowColor: widget.glowColor,
                      secondaryGlow: widget.secondaryGlowColor,
                    ),
                  );
                },
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AnimatedGuillocheBankingPainter extends CustomPainter {
  final double phase;
  final Color lineColor;
  final Color glowColor;
  final Color secondaryGlow;

  _AnimatedGuillocheBankingPainter({
    required this.phase,
    required this.lineColor,
    required this.glowColor,
    required this.secondaryGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final angle = phase * math.pi * 2;
    final driftX = math.sin(angle) * 0.14;
    final driftY = math.cos(angle) * 0.10;

    // 1) Yavaşça süzülen çok yumuşak zümrüt/mavi üst ambiyans halesi (%6 opaklık - sırıtmaz)
    final primaryGlowPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(0.75 + driftX, -0.78 + driftY),
        radius: 0.92,
        colors: [
          glowColor.withValues(alpha: 0.068),
          glowColor.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, primaryGlowPaint);

    // 2) Sol altta ters fazda çok hafif şampanya/altın derinlik ışığı (%4 opaklık)
    final secondaryGlowPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(-0.78 - driftX * 0.7, 0.72 - driftY),
        radius: 0.85,
        colors: [
          secondaryGlow.withValues(alpha: 0.042),
          secondaryGlow.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, secondaryGlowPaint);

    // 3) İnce mimari mikro-diyagonal ızgara (%2.8 opaklık)
    final gridPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.028)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    const double step = 42.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height * 0.52, size.height),
        gridPaint,
      );
    }

    // 4) Sağ üstte çok yavaş nefes alan ve dönen ince banka kasa kadran halkaları
    final anchor = Offset(
      size.width * 0.90 + math.sin(angle) * 8,
      54 + math.cos(angle) * 6,
    );
    final ringPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.038)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (final r in [95.0, 155.0, 220.0]) {
      canvas.drawCircle(anchor, r, ringPaint);
    }

    // En dış halkada çok zarif hareketli altın/ana renk yay izi
    final accentArcPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.075)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: anchor, radius: 155.0),
      angle,
      math.pi * 0.42,
      false,
      accentArcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedGuillocheBankingPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.glowColor != glowColor;
}
