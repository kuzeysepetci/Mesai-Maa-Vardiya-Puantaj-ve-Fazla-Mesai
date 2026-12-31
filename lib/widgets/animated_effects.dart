import 'dart:math' as math;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/app_themes.dart';

String formatTL(double amount, {int decimals = 2, bool masked = false}) {
  if (masked) return '₺ ••••••';
  final fmt = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: decimals,
  );
  return fmt.format(amount);
}

/// Sekme açılışlarında Bento kartlarını kademeli olarak kaydırıp büyüten global giriş animasyonu
class StaggeredReveal extends StatelessWidget {
  final int index;
  final Widget child;

  const StaggeredReveal({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final durationMs = (320 + (index * 55)).clamp(320, 720);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, w) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 16),
            child: w,
          ),
        );
      },
      child: child,
    );
  }
}

/// Fare & Dokunma Duyarlı 3B Eğimli + Metalik Işık Yansımalı Kart
class Metallic3DHeroCard extends StatefulWidget {
  final Widget child;
  final List<Color> gradientColors;
  final Color borderColor;

  const Metallic3DHeroCard({
    super.key,
    required this.child,
    required this.gradientColors,
    required this.borderColor,
  });

  @override
  State<Metallic3DHeroCard> createState() => _Metallic3DHeroCardState();
}

class _Metallic3DHeroCardState extends State<Metallic3DHeroCard>
    with SingleTickerProviderStateMixin {
  Offset _pointerNorm = Offset.zero; // -0.5 .. 0.5
  bool _hovering = false;
  late final AnimationController _sheenCtrl;

  @override
  void initState() {
    super.initState();
    _sheenCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
  }

  @override
  void dispose() {
    _sheenCtrl.dispose();
    super.dispose();
  }

  void _updatePointer(Offset localPos, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final nx = ((localPos.dx / size.width) - 0.5).clamp(-0.5, 0.5);
    final ny = ((localPos.dy / size.height) - 0.5).clamp(-0.5, 0.5);
    setState(() {
      _hovering = true;
      _pointerNorm = Offset(nx, ny);
    });
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    final rotX = _hovering ? -_pointerNorm.dy * 0.11 : 0.0;
    final rotY = _hovering ? _pointerNorm.dx * 0.11 : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final boxSize = Size(constraints.maxWidth, 240);
        return MouseRegion(
          onHover: (e) => _updatePointer(e.localPosition, boxSize),
          onExit: (_) => setState(() {
            _hovering = false;
            _pointerNorm = Offset.zero;
          }),
          child: TweenAnimationBuilder<Offset>(
            tween: Tween<Offset>(end: Offset(rotX, rotY)),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            builder: (context, rot, _) {
              final matrix = Matrix4.identity()
                ..setEntry(3, 2, 0.0011)
                ..rotateX(rot.dx)
                ..rotateY(rot.dy);
              return Transform(
                alignment: Alignment.center,
                transform: matrix,
                child: AnimatedBuilder(
                  animation: _sheenCtrl,
                  builder: (context, _) {
                    final sweepPos = (_sheenCtrl.value * 2.6) - 0.8;
                    return Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: widget.gradientColors,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: radius,
                        border: Border.all(
                          color: widget.borderColor,
                          width: 1.25,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.42),
                            blurRadius: 26,
                            offset: const Offset(0, 14),
                          ),
                          BoxShadow(
                            color:
                                const Color(0xFF10E898).withValues(alpha: 0.12),
                            blurRadius: 28,
                            offset: const Offset(-4, -2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: radius,
                        child: Stack(
                          children: [
                            // Diyagonal hareketli metalik folyo ışık hüzmesi
                            Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment(sweepPos - 0.45, -1.0),
                                      end: Alignment(sweepPos + 0.45, 1.0),
                                      colors: [
                                        Colors.white.withValues(alpha: 0.0),
                                        Colors.white.withValues(alpha: 0.075),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // Fare takip eden holografik parlama noktası
                            if (_hovering)
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: RadialGradient(
                                        center: Alignment(
                                          _pointerNorm.dx * 2,
                                          _pointerNorm.dy * 2,
                                        ),
                                        radius: 0.75,
                                        colors: [
                                          Colors.white.withValues(alpha: 0.12),
                                          Colors.white.withValues(alpha: 0.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // Sağ üst metalik su izi halkaları
                            Positioned(
                              right: -35,
                              top: -35,
                              child: IgnorePointer(
                                child: Container(
                                  width: 145,
                                  height: 145,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.06),
                                      width: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(22),
                              child: widget.child,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// EMV Fırçalanmış Altın Akıllı Banka Kartı Çipi (Fiziksel Metal Kart Detayı)
class MetallicBankChipIcon extends StatelessWidget {
  const MetallicBankChipIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 23,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFDE68A), Color(0xFFD4AF37), Color(0xFFB4861B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white38, width: 0.7),
      ),
      child: CustomPaint(painter: _ChipLinesPainter()),
    );
  }
}

class _ChipLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF5C4208).withValues(alpha: 0.55)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
        Offset(0, size.height * 0.36), Offset(size.width, size.height * 0.36), p);
    canvas.drawLine(
        Offset(0, size.height * 0.66), Offset(size.width, size.height * 0.66), p);
    canvas.drawLine(
        Offset(size.width * 0.34, 0), Offset(size.width * 0.34, size.height), p);
    canvas.drawLine(
        Offset(size.width * 0.66, 0), Offset(size.width * 0.66, size.height), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class RollingCurrencyText extends StatelessWidget {
  final double value;
  final TextStyle style;
  final int decimals;
  final String prefix;
  final String suffix;
  final bool masked;

  const RollingCurrencyText({
    super.key,
    required this.value,
    required this.style,
    this.decimals = 2,
    this.prefix = '',
    this.suffix = '',
    this.masked = false,
  });

  @override
  Widget build(BuildContext context) {
    if (masked) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          '$prefix₺ ••••••$suffix',
          maxLines: 1,
          softWrap: false,
          style: style,
        ),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, animatedVal, _) {
        final formatted = formatTL(animatedVal, decimals: decimals);
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '$prefix$formatted$suffix',
            maxLines: 1,
            softWrap: false,
            style: style,
          ),
        );
      },
    );
  }
}

class EarningsSparklineChart extends StatelessWidget {
  final List<double> points;
  final Color lineColor;
  final double height;

  const EarningsSparklineChart({
    super.key,
    required this.points,
    this.lineColor = const Color(0xFF10E898),
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return SizedBox(height: height);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 950),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return CustomPaint(
          size: Size(double.infinity, height),
          painter: _SparklinePainter(
            points: points,
            lineColor: lineColor,
            revealProgress: progress,
          ),
        );
      },
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> points;
  final Color lineColor;
  final double revealProgress;

  _SparklinePainter({
    required this.points,
    required this.lineColor,
    required this.revealProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    double minV = points.first;
    double maxV = points.first;
    for (final v in points) {
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }
    final span = (maxV - minV) <= 0.01 ? 1.0 : (maxV - minV);

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * (size.width - 10) + 5;
      final norm = (points[i] - minV) / span;
      final y = size.height - 7 - (norm * (size.height - 16));
      coords.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    canvas.save();
    canvas.clipRect(
        Rect.fromLTWH(0, 0, size.width * revealProgress, size.height));

    final fillPath = Path.from(linePath)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          lineColor.withValues(alpha: 0.30),
          lineColor.withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final glowStroke = Paint()
      ..color = lineColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(linePath, glowStroke);

    final strokePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    canvas.restore();

    if (revealProgress > 0.90) {
      final endPt = coords.last;
      canvas.drawCircle(
        endPt,
        7,
        Paint()..color = lineColor.withValues(alpha: 0.30),
      );
      canvas.drawCircle(endPt, 3.3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.revealProgress != revealProgress ||
      oldDelegate.points != points;
}

class PulsingLiveDot extends StatefulWidget {
  final Color color;
  const PulsingLiveDot({super.key, required this.color});

  @override
  State<PulsingLiveDot> createState() => _PulsingLiveDotState();
}

class _PulsingLiveDotState extends State<PulsingLiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.25 + _ctrl.value * 0.50),
                blurRadius: 4 + _ctrl.value * 6,
                spreadRadius: _ctrl.value * 1.6,
              ),
            ],
          ),
        );
      },
    );
  }
}

class LiquidPulseClockRing extends StatefulWidget {
  final bool isRunning;
  final int elapsedSeconds;
  final double liveEarned;
  final bool masked;
  final String activeLabel;
  final String idleLabel;
  final AppThemePreset theme;
  final VoidCallback onToggle;

  const LiquidPulseClockRing({
    super.key,
    required this.isRunning,
    required this.elapsedSeconds,
    required this.liveEarned,
    this.masked = false,
    this.activeLabel = 'SAYAÇ AKTİF',
    this.idleLabel = 'BAŞLAT',
    required this.theme,
    required this.onToggle,
  });

  @override
  State<LiquidPulseClockRing> createState() => _LiquidPulseClockRingState();
}

class _LiquidPulseClockRingState extends State<LiquidPulseClockRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepCtrl;

  @override
  void initState() {
    super.initState();
    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _sweepCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final h = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final progress = ((widget.elapsedSeconds % 3600) / 3600.0).clamp(0.10, 1.0);
    return GestureDetector(
      onTap: widget.onToggle,
      child: AnimatedBuilder(
        animation: _sweepCtrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _PrecisionChronometerPainter(
              phase: _sweepCtrl.value,
              isRunning: widget.isRunning,
              progress: widget.isRunning ? progress : 0.22,
              primary: widget.theme.primary,
              secondary: widget.theme.secondary,
              trackColor: widget.theme.surfaceAlt,
              tickColor: widget.theme.cardBorder,
            ),
            child: SizedBox(
              width: 184,
              height: 184,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: (widget.isRunning
                                ? widget.theme.primary
                                : widget.theme.textSecondary)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.isRunning
                            ? widget.activeLabel
                            : widget.idleLabel,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: widget.isRunning
                              ? widget.theme.primary
                              : widget.theme.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDuration(widget.elapsedSeconds),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: widget.theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.masked
                          ? '+₺ ••••'
                          : '+${formatTL(widget.liveEarned)}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: widget.theme.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PrecisionChronometerPainter extends CustomPainter {
  final double phase;
  final bool isRunning;
  final double progress;
  final Color primary;
  final Color secondary;
  final Color trackColor;
  final Color tickColor;

  _PrecisionChronometerPainter({
    required this.phase,
    required this.isRunning,
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.trackColor,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;

    final tickPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 60; i++) {
      final angle = (i / 60.0) * math.pi * 2;
      final isMajor = i % 5 == 0;
      final outerR = radius + 6;
      final innerR = isMajor ? radius + 0.5 : radius + 3.2;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(angle) * innerR,
          center.dy + math.sin(angle) * innerR,
        ),
        Offset(
          center.dx + math.cos(angle) * outerR,
          center.dy + math.sin(angle) * outerR,
        ),
        tickPaint
          ..color = isMajor ? secondary.withValues(alpha: 0.55) : tickColor,
      );
    }

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0;
    canvas.drawCircle(center, radius - 4, trackPaint);

    final glowPaint = Paint()
      ..color = primary.withValues(
          alpha: isRunning
              ? (0.14 + 0.10 * math.sin(phase * math.pi * 2).abs())
              : 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
    canvas.drawCircle(center, radius - 4, glowPaint);

    final rect = Rect.fromCircle(center: center, radius: radius - 4);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [primary, secondary, const Color(0xFF38BDF8), primary],
        transform: GradientRotation(isRunning ? phase * math.pi * 2 : 0),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.0;

    final startAngle =
        isRunning ? -math.pi / 2 + (phase * math.pi * 2) : -math.pi / 2;
    final sweepAngle = isRunning ? math.pi * 1.38 : math.pi * 2 * progress;
    canvas.drawArc(rect, startAngle, sweepAngle, false, sweepPaint);
  }

  @override
  bool shouldRepaint(covariant _PrecisionChronometerPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.isRunning != isRunning ||
      oldDelegate.progress != progress;
}

class AnimatedRadialGauge extends StatelessWidget {
  final double ratio;
  final String title;
  final String centerValue;
  final String subtitle;
  final Color startColor;
  final Color endColor;
  final AppThemePreset theme;

  const AnimatedRadialGauge({
    super.key,
    required this.ratio,
    required this.title,
    required this.centerValue,
    required this.subtitle,
    required this.startColor,
    required this.endColor,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = ratio.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        final activeColor = Color.lerp(startColor, endColor, val) ?? startColor;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            CustomPaint(
              painter: _GaugeArcPainter(
                progress: val.clamp(0.0, 1.0),
                trackColor: theme.surfaceAlt,
                activeColor: activeColor,
              ),
              child: SizedBox(
                width: 104,
                height: 68,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Text(
                    centerValue,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: theme.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                color: activeColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GaugeArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color activeColor;

  _GaugeArcPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 6);
    final radius = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.5;
    canvas.drawArc(rect, math.pi, math.pi, false, track);

    final active = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8.5;
    canvas.drawArc(rect, math.pi, math.pi * progress, false, active);
  }

  @override
  bool shouldRepaint(covariant _GaugeArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor;
}

/// Üst Canlı Bildirim Kapsülü + Ekran Kenar Onay Işıltısı
class ConfettiBurstOverlay extends StatefulWidget {
  final int triggerSignal;
  final String? notificationTitle;
  final String? notificationBody;
  final int notificationSignal;
  final Widget child;

  const ConfettiBurstOverlay({
    super.key,
    required this.triggerSignal,
    this.notificationTitle,
    this.notificationBody,
    this.notificationSignal = 0,
    required this.child,
  });

  @override
  State<ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<ConfettiBurstOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _islandCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _islandCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    );
  }

  @override
  void didUpdateWidget(covariant ConfettiBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerSignal != oldWidget.triggerSignal &&
        widget.triggerSignal > 0) {
      _pulseCtrl.forward(from: 0);
    }
    if (widget.notificationSignal != oldWidget.notificationSignal &&
        widget.notificationSignal > 0) {
      _islandCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _islandCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (context, _) {
              if (!_pulseCtrl.isAnimating) return const SizedBox.shrink();
              final opacity = (1.0 - _pulseCtrl.value) * 0.20;
              return Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        const Color(0xFF10E898).withValues(alpha: opacity * 2.2),
                    width: 2.0,
                  ),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.35),
                    radius: 0.45 + _pulseCtrl.value * 0.75,
                    colors: [
                      const Color(0xFF10E898).withValues(alpha: opacity),
                      Colors.transparent,
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        // Üst Bildirim Kapsülü
        AnimatedBuilder(
          animation: _islandCtrl,
          builder: (context, _) {
            if (!_islandCtrl.isAnimating ||
                widget.notificationTitle == null) {
              return const SizedBox.shrink();
            }
            final v = _islandCtrl.value;
            double slideT = 1.0;
            if (v < 0.12) {
              slideT = Curves.easeOutBack.transform(v / 0.12);
            } else if (v > 0.86) {
              slideT =
                  Curves.easeInCubic.transform((1.0 - v) / 0.14).clamp(0.0, 1.0);
            }
            return SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Transform.translate(
                  offset: Offset(0, -85 + (97 * slideT)),
                  child: Opacity(
                    opacity: slideT.clamp(0.0, 1.0),
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 420),
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF090E1A),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: const Color(0xFF10E898)
                                .withValues(alpha: 0.55),
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.55),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                            BoxShadow(
                              color: const Color(0xFF10E898)
                                  .withValues(alpha: 0.20),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10E898)
                                    .withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.notifications_active_rounded,
                                color: Color(0xFF10E898),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.notificationTitle!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  if (widget.notificationBody != null)
                                    Text(
                                      widget.notificationBody!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
