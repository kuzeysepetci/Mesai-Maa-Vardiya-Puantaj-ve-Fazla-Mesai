import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import 'animated_effects.dart';

/// Telefon Ana Ekran Widget Önizleme / Kurulum & Özet Bento Widget Düzenleyici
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
          final today = DateTime(
            controller.selectedYear,
            controller.selectedMonth,
            DateTime.now().day.clamp(1, 28),
          );
          final todayEntry = controller.entryForDate(today);
          final activeShift = todayEntry.shift == ShiftType.none
              ? ShiftType.morning
              : todayEntry.shift;
          final velocity = controller.paydayVelocityInfo;

          final dashboardModules = <(String, IconData, String, String)>[
            (
              'week_strip',
              Icons.view_week_rounded,
              t('7 Günlük Mini Vardiya Şeridi', '7-Day Mini Shift Strip'),
              t('Bu haftaki vardiyalarınızı Özet ekranında tek satırda gösterir',
                  'Shows your upcoming 7 days of shifts right on Overview'),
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
              t('Aile vardiya paylaşımı, bordro denetçisi ve ekstre kısayolları',
                  'Family roster share, payslip auditor, and statement links'),
            ),
          ];

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(Icons.widgets_outlined,
                            color: theme.primary, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('Ana Ekran & Özet Widget Merkezi',
                                  'Home Screen & Dashboard Widgets'),
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              t('Telefon ana ekran widget\'larını sabitleyin veya Özet ekranını özelleştirin.',
                                  'Pin phone home-screen widgets or customize your Bento dashboard.'),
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
                  const SizedBox(height: 14),
                  Text(
                    t('Telefon Ana Ekran Widget Tasarımları (iOS & Android)',
                        'Phone Home Screen Widget Previews (iOS & Android)'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // CANLI 2x2 ve 4x2 TELEFON WIDGET ÖNİZLEMESİ
                  Row(
                    children: [
                      // 2x2 Kompakt Vardiya Widget'ı
                      Expanded(
                        flex: 4,
                        child: Container(
                          height: 126,
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: theme.isDark
                                ? const Color(0xFF111A2E)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: theme.cardBorder, width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.10),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: activeShift.badgeColor,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      activeShift.shortCode.isEmpty
                                          ? 'G'
                                          : activeShift.shortCode,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '2×2',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activeShift.label,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    activeShift.hoursRange,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                t('Maaşa ${velocity.daysUntilPayday}g kaldı',
                                    'Payday in ${velocity.daysUntilPayday}d'),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: theme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // 4x2 Metalik Maaş & Mesai Widget'ı
                      Expanded(
                        flex: 6,
                        child: Container(
                          height: 126,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: theme.heroGradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'MESAİ & MAAŞ 2027',
                                    style: TextStyle(
                                      color: Color(0xFF6EE7B7),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                  Text(
                                    '4×2',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.65),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formatTL(summary.netTakeHome,
                                        masked: s.hideBalances),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '+${summary.overtimeHours.toStringAsFixed(1)}s Mesai  •  +${formatTL(summary.totalExtraEarnings, decimals: 0, masked: s.hideBalances)}',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${PayrollEngine2027.turkishMonths[controller.selectedMonth - 1]} ${controller.selectedYear} • ${s.occupation.label}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.68),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        final installed = await PlatformBridge
                            .triggerPwaHomeScreenInstall();
                        if (!installed && ctx.mounted) {
                          controller.dispatchRealNotification(
                            title: t('Ana Ekran Widget & Kısayol Kurulumu',
                                'Add Widget to Home Screen'),
                            body: t(
                              'Android APK\'da ana ekrana basılı tutup "Widget\'lar -> Mesai & Maaş" seçin; Chrome/iOS\'ta sağ üst menüden "Ana Ekrana Ekle"ye dokunun.',
                              'On Android long-press Home -> Widgets -> Shift & Pay; on Chrome/Safari tap "Add to Home Screen".',
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.add_to_home_screen_rounded,
                          size: 18),
                      label: Text(
                        t('Telefon / Masaüstü Ana Ekranına Ekle',
                            'Pin Widget / App to Home Screen'),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const Divider(height: 24),
                  Text(
                    t('Özet Ekranı Bento Widget\'larını Özelleştir',
                        'Customize Overview Dashboard Widgets'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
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
              ),
            ),
          );
        },
      );
    },
  );
}
