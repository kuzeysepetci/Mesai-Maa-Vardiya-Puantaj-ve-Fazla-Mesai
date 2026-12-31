import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import 'animated_effects.dart';

/// Çoklu Ana Ekran Widget Galerisi & Özet Düzenleyici
/// (Sabit yükseklik taşma hataları tamamen giderilmiş, esnek responsive mimari)
void showWidgetCenterSheet(BuildContext context, AppController controller) {
  final theme = controller.currentTheme;
  final t = controller.trEn;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final s = controller.settings;
          final summary = controller.currentSummary;
          final glance = controller.shiftGlanceSummary;
          final monthShort = PayrollEngine2027
              .turkishMonths[controller.selectedMonth - 1]
              .substring(0, 3);
          final daysInMonth = DateTime(
            controller.selectedYear,
            controller.selectedMonth + 1,
            0,
          ).day;

          final today = DateTime(
            controller.selectedYear,
            controller.selectedMonth,
            DateTime.now().day.clamp(1, daysInMonth),
          );
          final yesterday = today.subtract(const Duration(days: 1));
          final tomorrow = today.add(const Duration(days: 1));

          ShiftType resolveShift(DateTime d) {
            final e = controller.entryForDate(d);
            if (e.shift != ShiftType.none) return e.shift;
            return d.weekday >= DateTime.saturday
                ? ShiftType.off
                : ShiftType.morning;
          }

          final yShift = resolveShift(yesterday);
          final tShift = resolveShift(today);
          final tmShift = resolveShift(tomorrow);

          final dashboardModules = <(String, IconData, String, String)>[
            (
              'week_strip',
              Icons.view_week_rounded,
              t('7 Günlük Renkli Vardiya Şeridi', '7-Day Color Shift Strip'),
              t('Bu haftaki vardiyalarınızı Özet ekranında blok renklerle gösterir',
                  'Shows upcoming 7 days of shifts with clear color blocks'),
            ),
            (
              'payday_bar',
              Icons.bolt_rounded,
              t('Maaş İvmesi & Hızlı İşlem Barı', 'Payday Velocity & Quick Bar'),
              t('Maaş gününe kalan süre ve +1s/+2s hızlı mesai tuşları',
                  'Countdown to payday and 1-tap overtime pills'),
            ),
            (
              'chronometer',
              Icons.timer_outlined,
              t('Canlı Mesai Kronometresi', 'Live Overtime Chronometer'),
              t('Saniye bazlı canlı hakediş sayacı halkası',
                  'Real-time second-by-second overtime accrual ring'),
            ),
            (
              'gauges',
              Icons.donut_large_rounded,
              t('4\'lü Bento Gösterge Halkaları', '4x Bento Metric Gauges'),
              t('270s yasal sınır, vergi dilimi, birikim hedefi ve izin sayacı',
                  '270h legal cap, tax bracket, savings goal, and leave tiles'),
            ),
            (
              'advisor',
              Icons.lightbulb_outline_rounded,
              t('Akıllı Finans & Mevzuat Önerileri', 'Smart Payroll Advisor'),
              t('Tek tuşla uygulanabilen vergi, mola ve meslek tavsiyeleri',
                  'Actionable 1-tap tax, break, and occupation insights'),
            ),
            (
              'operations',
              Icons.apps_rounded,
              t('Hızlı Operasyon & Paylaşım Kartları', 'Operations & Sharing'),
              t('Takvim .ICS aktarımı, aile vardiya paylaşımı ve ekstreler',
                  'Calendar .ICS export, family roster share, and statements'),
            ),
          ];

          return SafeArea(
            top: false,
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.86,
              minChildSize: 0.55,
              maxChildSize: 0.94,
              builder: (_, scrollCtrl) {
                return ListView(
                  controller: scrollCtrl,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    14,
                    20,
                    MediaQuery.of(ctx).viewPadding.bottom + 24,
                  ),
                  children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: theme.cardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.widgets_rounded,
                            color: theme.primary, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('Ana Ekran Widget\'ları',
                                  'Home Screen Widgets'),
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              t('Telefon widget görünümleri ve Özet ekranı modülleri.',
                                  'Phone widget previews and dashboard module toggles.'),
                              style: TextStyle(
                                  fontSize: 11.5, color: theme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // ── WIDGET 1: 4x2 DAİRESEL VARDİYA DAĞILIM WIDGET'I ──
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E1525),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 96,
                          height: 96,
                          child: CustomPaint(
                            painter: _ShiftDonutWidgetPainter(
                              morning: glance.morningCount,
                              evening: glance.eveningCount,
                              night: glance.nightCount,
                              off: glance.offCount,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    monthShort,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '${summary.workedDays}${t("g", "d")}',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.72),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _widgetLegendRow(
                                  const Color(0xFF93C5FD),
                                  t('İzin / Dinlenme', 'Rest / Off'),
                                  '${glance.offCount}'),
                              const SizedBox(height: 5),
                              _widgetLegendRow(
                                  const Color(0xFF38BDF8),
                                  t('Gündüz (08-16)', 'Morning'),
                                  '${glance.morningCount}'),
                              const SizedBox(height: 5),
                              _widgetLegendRow(
                                  const Color(0xFFFB923C),
                                  t('Akşam (16-00)', 'Evening'),
                                  '${glance.eveningCount}'),
                              const SizedBox(height: 5),
                              _widgetLegendRow(
                                  const Color(0xFF818CF8),
                                  t('Gece / 24s Nöbet', 'Night / 24h'),
                                  '${glance.nightCount}'),
                              const SizedBox(height: 5),
                              _widgetLegendRow(
                                  const Color(0xFF10E898),
                                  t('Fazla Mesai', 'Overtime'),
                                  '+${summary.overtimeHours.toStringAsFixed(1)}s'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ── WIDGET 2 & 3: YAN YANA 2x2 STACKED PILLS + MİNİ RENKLİ AY TAKVİMİ ──
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stackVertically = constraints.maxWidth < 460;
                      final stackedPillsCard = Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1525),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _dayStackPill(
                              dayLabel: t('Dün', 'Yesterday'),
                              shiftLabel: yShift.isWorkingDay
                                  ? yShift.hoursRange
                                  : yShift.label,
                              bg: const Color(0xFFBFDBFE),
                              fg: const Color(0xFF0F172A),
                            ),
                            const SizedBox(height: 6),
                            _dayStackPill(
                              dayLabel: t('Bugün', 'Today'),
                              shiftLabel: tShift.isWorkingDay
                                  ? tShift.hoursRange
                                  : tShift.label,
                              bg: const Color(0xFF2563EB),
                              fg: Colors.white,
                            ),
                            const SizedBox(height: 6),
                            _dayStackPill(
                              dayLabel: t('Yarın', 'Tomorrow'),
                              shiftLabel: tmShift.isWorkingDay
                                  ? tmShift.hoursRange
                                  : tmShift.label,
                              bg: const Color(0xFF1E40AF),
                              fg: Colors.white,
                            ),
                          ],
                        ),
                      );

                      final miniMonthGridCard = Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E1525),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$monthShort ${controller.selectedYear}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 7),
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: daysInMonth.clamp(1, 28),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisSpacing: 3.5,
                                crossAxisSpacing: 3.5,
                              ),
                              itemBuilder: (_, idx) {
                                final dNum = idx + 1;
                                final dShift = resolveShift(DateTime(
                                  controller.selectedYear,
                                  controller.selectedMonth,
                                  dNum,
                                ));
                                final isToday = dNum == today.day;
                                return Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isToday
                                        ? Colors.white
                                        : dShift.badgeColor
                                            .withValues(alpha: 0.82),
                                    borderRadius: BorderRadius.circular(4.5),
                                  ),
                                  child: Text(
                                    '$dNum',
                                    style: TextStyle(
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w900,
                                      color: isToday
                                          ? const Color(0xFF0F172A)
                                          : Colors.white,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );

                      if (stackVertically) {
                        return Column(
                          children: [
                            stackedPillsCard,
                            const SizedBox(height: 10),
                            miniMonthGridCard,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: stackedPillsCard),
                          const SizedBox(width: 10),
                          Expanded(child: miniMonthGridCard),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  // ── WIDGET 4: BUGÜN & NET HAKEDİŞ TABLO WIDGET'I (SHIFT+ TODAY CARD) ──
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: theme.heroGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              t('BUGÜN & DÖNEM HAKEDİŞ WIDGET\'I (4×2)',
                                  'TODAY & PAYOUT WIDGET (4×2)'),
                              style: const TextStyle(
                                color: Color(0xFF6EE7B7),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                            Text(
                              s.occupation.label,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _todayKvRow(
                            t('Bugünkü Vardiya', 'Today\'s Shift'),
                            '${tShift.label} (${tShift.hoursRange})'),
                        _todayKvRow(
                            t('Sıradaki İzin', 'Next Days Off'),
                            glance.nextOffText),
                        _todayKvRow(
                            t('Fazla Çalışma', 'Overtime Hours'),
                            '+${summary.overtimeHours.toStringAsFixed(1)} ${t("Saat", "h")}'),
                        _todayKvRow(
                          t('Tahmini Net Gelir', 'Projected Net Income'),
                          formatTL(summary.netTakeHome, masked: s.hideBalances),
                          highlight: const Color(0xFF6EE7B7),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        final installed = await PlatformBridge
                            .triggerPwaHomeScreenInstall();
                        if (!installed && ctx.mounted) {
                          controller.dispatchRealNotification(
                            title: t('Ana Ekran Widget Kurulumu',
                                'Add Widget to Home Screen'),
                            body: t(
                              'Android telefonda ana ekrana basılı tutup "Widget\'lar -> Mesai & Maaş" seçerek ana ekranınıza sabitleyebilirsiniz.',
                              'Long-press your Android home screen -> Widgets -> Shift & Pay to pin.',
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.add_to_home_screen_rounded,
                          size: 18),
                      label: Text(
                        t('Telefon Ana Ekranına Widget Sabitle',
                            'Pin Widget to Phone Home Screen'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const Divider(height: 26),
                  Text(
                    t('Özet Ekranında Görünecek Modülleri Seç',
                        'Customize Visible Overview Modules'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final (id, icon, title, sub) in dashboardModules)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      secondary: Icon(icon, color: theme.primary, size: 20),
                      title: Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: theme.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        sub,
                        style: TextStyle(
                            fontSize: 11, color: theme.textSecondary),
                      ),
                      value: s.isWidgetEnabled(id),
                      onChanged: (_) {
                        HapticFeedback.selectionClick();
                        controller.toggleDashboardWidget(id);
                        setSheetState(() {});
                      },
                    ),
                ],
              );
            },
          ),
          );
        },
      );
    },
  );
}

Widget _widgetLegendRow(Color dotColor, String label, String count) {
  return Row(
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
      ),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.82),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Text(
        count,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w900,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

Widget _dayStackPill({
  required String dayLabel,
  required String shiftLabel,
  required Color bg,
  required Color fg,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(11),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            dayLabel,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            shiftLabel,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg.withValues(alpha: 0.90),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _todayKvRow(String k, String v, {Color? highlight}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2.5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            k,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          v,
          style: TextStyle(
            color: highlight ?? Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}

class _ShiftDonutWidgetPainter extends CustomPainter {
  final int morning;
  final int evening;
  final int night;
  final int off;

  _ShiftDonutWidgetPainter({
    required this.morning,
    required this.evening,
    required this.night,
    required this.off,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = (morning + evening + night + off).clamp(1, 999);
    final segments = <(int, Color)>[
      (off, const Color(0xFF93C5FD)),
      (morning, const Color(0xFF38BDF8)),
      (evening, const Color(0xFFFB923C)),
      (night, const Color(0xFF6366F1)),
    ];

    final rect = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    double startAngle = -math.pi / 2;
    const gap = 0.06;

    for (final (count, color) in segments) {
      if (count <= 0) continue;
      final sweep = (count / total) * (math.pi * 2);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        rect,
        startAngle + gap / 2,
        math.max(0.05, sweep - gap),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _ShiftDonutWidgetPainter old) =>
      old.morning != morning ||
      old.evening != evening ||
      old.night != night ||
      old.off != off;
}
