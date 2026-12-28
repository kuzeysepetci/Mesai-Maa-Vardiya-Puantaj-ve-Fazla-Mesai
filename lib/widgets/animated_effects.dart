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
      return Text('$prefix₺ ••••••$suffix', style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, animatedVal, _) {
        final formatted = formatTL(animatedVal, decimals: decimals);
        return Text(
          '$prefix$formatted$suffix',
          style: style,
        );
      },
    );
  }
}

/// Midas / Revolut / Copilot Money tarzı eksensiz akıcı hakediş ivmesi grafiği (Sparkline)
class EarningsSparklineChart extends StatelessWidget {
  final List<double> points;
  final Color lineColor;
  final double height;

  const EarningsSparklineChart({
    super.key,
    required this.points,
    this.lineColor = const Color(0xFF34D399),
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return SizedBox(height: height);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 900),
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
      final x = (i / (points.length - 1)) * (size.width - 8) + 4;
      final norm = (points[i] - minV) / span;
      final y = size.height - 6 - (norm * (size.height - 14));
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
          lineColor.withValues(alpha: 0.24),
          lineColor.withValues(alpha: 0.0),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    canvas.restore();

    if (revealProgress > 0.92) {
      final endPt = coords.last;
      canvas.drawCircle(
        endPt,
        6,
        Paint()..color = lineColor.withValues(alpha: 0.26),
      );
      canvas.drawCircle(endPt, 3, Paint()..color = lineColor);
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
                color: widget.color.withValues(alpha: 0.25 + _ctrl.value * 0.45),
                blurRadius: 3 + _ctrl.value * 5,
                spreadRadius: _ctrl.value * 1.4,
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
      duration: const Duration(milliseconds: 3600),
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
    final progress = ((widget.elapsedSeconds % 3600) / 3600.0).clamp(0.08, 1.0);
    return GestureDetector(
      onTap: widget.onToggle,
      child: AnimatedBuilder(
        animation: _sweepCtrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _PrecisionChronometerPainter(
              phase: _sweepCtrl.value,
              isRunning: widget.isRunning,
              progress: widget.isRunning ? progress : 0.16,
              primary: widget.theme.primary,
              secondary: widget.theme.secondary,
              trackColor: widget.theme.surfaceAlt,
              tickColor: widget.theme.cardBorder,
            ),
            child: SizedBox(
              width: 188,
              height: 188,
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
                            .withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(6),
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
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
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
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 60; i++) {
      final angle = (i / 60.0) * math.pi * 2;
      final isMajor = i % 5 == 0;
      final outerR = radius + 6;
      final innerR = isMajor ? radius + 1 : radius + 3.2;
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
          ..color = isMajor ? secondary.withValues(alpha: 0.45) : tickColor,
      );
    }

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5;
    canvas.drawCircle(center, radius - 4, trackPaint);

    if (isRunning) {
      final subtleGlow = Paint()
        ..color = primary.withValues(
            alpha: 0.10 + 0.08 * math.sin(phase * math.pi * 2).abs())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawCircle(center, radius - 4, subtleGlow);
    }

    final rect = Rect.fromCircle(center: center, radius: radius - 4);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [primary, secondary, primary],
        transform: GradientRotation(isRunning ? phase * math.pi * 2 : 0),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 7.5;

    final startAngle =
        isRunning ? -math.pi / 2 + (phase * math.pi * 2) : -math.pi / 2;
    final sweepAngle = isRunning ? math.pi * 1.35 : math.pi * 2 * progress;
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
                height: 70,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Text(
                    centerValue,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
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

class ConfettiBurstOverlay extends StatefulWidget {
  final int triggerSignal;
  final Widget child;

  const ConfettiBurstOverlay({
    super.key,
    required this.triggerSignal,
    required this.child,
  });

  @override
  State<ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<ConfettiBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didUpdateWidget(covariant ConfettiBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerSignal != oldWidget.triggerSignal &&
        widget.triggerSignal > 0) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              if (!_ctrl.isAnimating) return const SizedBox.shrink();
              final opacity = (1.0 - _ctrl.value) * 0.18;
              return Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color:
                        const Color(0xFF10B981).withValues(alpha: opacity * 2.2),
                    width: 2.0,
                  ),
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.35),
                    radius: 0.4 + _ctrl.value * 0.8,
                    colors: [
                      const Color(0xFF10B981).withValues(alpha: opacity),
                      Colors.transparent,
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
