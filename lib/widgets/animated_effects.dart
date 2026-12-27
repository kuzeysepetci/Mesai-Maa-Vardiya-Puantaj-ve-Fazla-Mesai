import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../theme/app_themes.dart';

String formatTL(double amount, {int decimals = 2}) {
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

  const RollingCurrencyText({
    super.key,
    required this.value,
    required this.style,
    this.decimals = 2,
    this.prefix = '',
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: const Duration(milliseconds: 750),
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
      duration: const Duration(milliseconds: 1400),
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
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.35 + _ctrl.value * 0.55),
                blurRadius: 4 + _ctrl.value * 8,
                spreadRadius: _ctrl.value * 2.2,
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
  final AppThemePreset theme;
  final VoidCallback onToggle;

  const LiquidPulseClockRing({
    super.key,
    required this.isRunning,
    required this.elapsedSeconds,
    required this.liveEarned,
    required this.theme,
    required this.onToggle,
  });

  @override
  State<LiquidPulseClockRing> createState() => _LiquidPulseClockRingState();
}

class _LiquidPulseClockRingState extends State<LiquidPulseClockRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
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
    final progress = ((widget.elapsedSeconds % 3600) / 3600.0).clamp(0.06, 1.0);
    return GestureDetector(
      onTap: widget.onToggle,
      child: AnimatedBuilder(
        animation: _waveCtrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _LiquidPulsePainter(
              phase: _waveCtrl.value,
              isRunning: widget.isRunning,
              progress: widget.isRunning ? progress : 0.12,
              primary: widget.theme.primary,
              secondary: widget.theme.secondary,
              surfaceAlt: widget.theme.surfaceAlt,
            ),
            child: SizedBox(
              width: 196,
              height: 196,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: (widget.isRunning
                                ? widget.theme.primary
                                : widget.theme.textSecondary)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        widget.isRunning ? 'CANLI AKIYOR' : 'BAŞLATMAK İÇİN DOKUN',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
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
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: widget.theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '+${formatTL(widget.liveEarned)}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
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

class _LiquidPulsePainter extends CustomPainter {
  final double phase;
  final bool isRunning;
  final double progress;
  final Color primary;
  final Color secondary;
  final Color surfaceAlt;

  _LiquidPulsePainter({
    required this.phase,
    required this.isRunning,
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.surfaceAlt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;

    if (isRunning) {
      final pulseRadius = radius + 4 + math.sin(phase * math.pi * 2) * 5;
      final glowPaint = Paint()
        ..color = primary.withValues(
            alpha: 0.14 + 0.10 * math.sin(phase * math.pi * 2).abs())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(center, pulseRadius, glowPaint);
    }

    // Arka halka
    final trackPaint = Paint()
      ..color = surfaceAlt
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawCircle(center, radius, trackPaint);

    // İç sıvı dalgası
    canvas.save();
    final clipPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius - 8));
    canvas.clipPath(clipPath);

    final waveHeight = isRunning ? 6.0 : 2.0;
    final fillLevel =
        size.height - (size.height * (isRunning ? 0.30 : 0.14));
    final wavePath = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 4) {
      final y = fillLevel +
          math.sin((x / size.width * 2 * math.pi) + (phase * 2 * math.pi)) *
              waveHeight;
      wavePath.lineTo(x, y);
    }
    wavePath.lineTo(size.width, size.height);
    wavePath.close();

    final liquidPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          primary.withValues(alpha: isRunning ? 0.28 : 0.10),
          secondary.withValues(alpha: isRunning ? 0.16 : 0.05),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    canvas.drawPath(wavePath, liquidPaint);
    canvas.restore();

    // Dönen enerji yayı
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [primary, secondary, primary],
        transform: GradientRotation(isRunning ? phase * math.pi * 2 : 0),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10;

    final startAngle =
        isRunning ? -math.pi / 2 + (phase * math.pi * 2) : -math.pi / 2;
    final sweepAngle = isRunning ? math.pi * 1.45 : math.pi * 2 * progress;
    canvas.drawArc(rect, startAngle, sweepAngle, false, sweepPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidPulsePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.isRunning != isRunning ||
      oldDelegate.progress != progress;
}

class AnimatedRadialGauge extends StatelessWidget {
  final double ratio; // 0.0 - 1.0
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
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (context, val, _) {
        final activeColor = Color.lerp(startColor, endColor, val) ?? startColor;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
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
                width: 108,
                height: 76,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Text(
                    centerValue,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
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
                fontSize: 11,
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
      ..strokeWidth = 10;
    canvas.drawArc(rect, math.pi, math.pi, false, track);

    final active = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 10;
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
  final List<_ConfettiParticle> _particles = [];
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    );
  }

  @override
  void didUpdateWidget(covariant ConfettiBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerSignal != oldWidget.triggerSignal &&
        widget.triggerSignal > 0) {
      _spawnParticles();
      _ctrl.forward(from: 0);
    }
  }

  void _spawnParticles() {
    _particles.clear();
    const palette = [
      Color(0xFF00E676),
      Color(0xFFFFB300),
      Color(0xFF38BDF8),
      Color(0xFFE879F9),
      Color(0xFFFF5252),
      Color(0xFFA855F7),
    ];
    for (int i = 0; i < 55; i++) {
      _particles.add(
        _ConfettiParticle(
          startX: 0.15 + _rng.nextDouble() * 0.70,
          vx: (_rng.nextDouble() - 0.5) * 0.75,
          vy: -0.45 - _rng.nextDouble() * 0.65,
          size: 5 + _rng.nextDouble() * 6,
          spin: (_rng.nextDouble() - 0.5) * 12,
          color: palette[_rng.nextInt(palette.length)],
        ),
      );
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
              if (!_ctrl.isAnimating || _particles.isEmpty) {
                return const SizedBox.shrink();
              }
              return CustomPaint(
                size: Size.infinite,
                painter: _ConfettiPainter(
                  t: _ctrl.value,
                  particles: _particles,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ConfettiParticle {
  final double startX;
  final double vx;
  final double vy;
  final double size;
  final double spin;
  final Color color;

  _ConfettiParticle({
    required this.startX,
    required this.vx,
    required this.vy,
    required this.size,
    required this.spin,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<_ConfettiParticle> particles;

  _ConfettiPainter({required this.t, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1.0 - Curves.easeInQuad.transform(t)).clamp(0.0, 1.0);
    for (final p in particles) {
      final x = (p.startX + p.vx * t) * size.width;
      final y = (0.35 + p.vy * t + 1.25 * t * t) * size.height;
      final paint = Paint()..color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: p.size * 1.5, height: p.size * 0.8),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.t != t;
}
