import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Yüksek kontrastlı, 32x32 pikselde dahi jilet gibi okunan 3B Cam & Titanyum Global Uygulama Simgesi
class BrandLogoMark extends StatelessWidget {
  final double size;
  final Color primary;
  final Color secondary;
  final bool darkSurface;

  const BrandLogoMark({
    super.key,
    this.size = 40,
    required this.primary,
    required this.secondary,
    this.darkSurface = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.28);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF06283D),
            Color(0xFF081426),
            Color(0xFF042F2E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: radius,
        border: Border.all(
          color: const Color(0xFF34D399).withValues(alpha: 0.65),
          width: 1.35,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.32),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.25),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/app_logo.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => CustomPaint(
                painter: _HighContrastGlobalIconPainter(
                  primary: primary,
                  secondary: secondary,
                ),
              ),
            ),
            // Üst kenar parlak iOS 18 cam yansıması
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: size * 0.38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HighContrastGlobalIconPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  _HighContrastGlobalIconPainter({
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h / 2);
    final r = w * 0.34;

    final ringPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF10F5A0), Color(0xFF38BDF8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.11;

    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi * 0.80,
      math.pi * 1.48,
      false,
      ringPaint,
    );

    final boltPath = Path()
      ..moveTo(w * 0.54, h * 0.22)
      ..lineTo(w * 0.33, h * 0.53)
      ..lineTo(w * 0.49, h * 0.53)
      ..lineTo(w * 0.44, h * 0.78)
      ..lineTo(w * 0.68, h * 0.46)
      ..lineTo(w * 0.52, h * 0.46)
      ..close();

    canvas.drawPath(
      boltPath,
      Paint()..color = const Color(0xFFFBBF24),
    );
  }

  @override
  bool shouldRepaint(covariant _HighContrastGlobalIconPainter oldDelegate) =>
      false;
}

/// Revolut 10 / Copilot Money / Linear tarzı zengin Aurora Mesh & Nokta Matris Arka Plan
class SubtleBankingPatternBackground extends StatefulWidget {
  final Widget child;
  final Color lineColor;
  final Color glowColor;
  final Color secondaryGlowColor;
  final Color backgroundColor;
  final bool isDark;

  const SubtleBankingPatternBackground({
    super.key,
    required this.child,
    required this.lineColor,
    required this.glowColor,
    this.secondaryGlowColor = const Color(0xFFD4AF37),
    required this.backgroundColor,
    this.isDark = true,
  });

  @override
  State<SubtleBankingPatternBackground> createState() =>
      _SubtleBankingPatternBackgroundState();
}

class _SubtleBankingPatternBackgroundState
    extends State<SubtleBankingPatternBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _auroraCtrl;

  @override
  void initState() {
    super.initState();
    _auroraCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _auroraCtrl.dispose();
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
                animation: _auroraCtrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _GlobalAuroraMeshPainter(
                      phase: _auroraCtrl.value,
                      lineColor: widget.lineColor,
                      primaryOrb: widget.glowColor,
                      secondaryOrb: widget.secondaryGlowColor,
                      isDark: widget.isDark,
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

class _GlobalAuroraMeshPainter extends CustomPainter {
  final double phase;
  final Color lineColor;
  final Color primaryOrb;
  final Color secondaryOrb;
  final bool isDark;

  _GlobalAuroraMeshPainter({
    required this.phase,
    required this.lineColor,
    required this.primaryOrb,
    required this.secondaryOrb,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = phase * math.pi * 2;
    final orbAlpha = isDark ? 0.16 : 0.09;

    // 1) Sağ üst hareketli Zümrüt/Siyan Aurora Bulutu
    final orb1Center = Alignment(
      0.68 + math.sin(t) * 0.22,
      -0.72 + math.cos(t) * 0.14,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: orb1Center,
          radius: 0.78,
          colors: [
            primaryOrb.withValues(alpha: orbAlpha),
            primaryOrb.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    // 2) Sol orta Kraliyet Safir/İndigo Derinlik Bulutu (Revolut 10 imzası)
    final orb2Center = Alignment(
      -0.75 + math.cos(t * 0.8) * 0.20,
      -0.15 + math.sin(t) * 0.18,
    );
    const sapphire = Color(0xFF3B82F6);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: orb2Center,
          radius: 0.82,
          colors: [
            sapphire.withValues(alpha: isDark ? 0.13 : 0.07),
            sapphire.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    // 3) Sağ alt sıcak Altın/Kehribar Ambiyans Işığı
    final orb3Center = Alignment(
      0.55 - math.sin(t) * 0.18,
      0.78 - math.cos(t) * 0.14,
    );
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: orb3Center,
          radius: 0.72,
          colors: [
            secondaryOrb.withValues(alpha: isDark ? 0.09 : 0.06),
            secondaryOrb.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    // 4) Modern Silikon Vadisi (Linear / Vercel / Wise) mikro nokta matrisi
    final dotPaint = Paint()
      ..color = lineColor.withValues(alpha: isDark ? 0.055 : 0.045)
      ..style = PaintingStyle.fill;

    const double spacing = 30.0;
    for (double x = 16; x < size.width; x += spacing) {
      for (double y = 16; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }

    // 5) Sağ üstte yavaşça dönen hassas yörünge halkaları
    final anchor = Offset(
      size.width * 0.86 + math.sin(t) * 12,
      70 + math.cos(t) * 8,
    );
    final ringPaint = Paint()
      ..color = lineColor.withValues(alpha: isDark ? 0.05 : 0.04)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (final r in [110.0, 175.0, 250.0]) {
      canvas.drawCircle(anchor, r, ringPaint);
    }

    final glowArc = Paint()
      ..color = primaryOrb.withValues(alpha: 0.18)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawArc(
      Rect.fromCircle(center: anchor, radius: 175.0),
      t,
      math.pi * 0.45,
      false,
      glowArc,
    );
  }

  @override
  bool shouldRepaint(covariant _GlobalAuroraMeshPainter oldDelegate) =>
      oldDelegate.phase != phase || oldDelegate.isDark != isDark;
}
