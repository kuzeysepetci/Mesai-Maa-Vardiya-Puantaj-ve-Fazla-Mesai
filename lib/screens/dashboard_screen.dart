import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/onboarding_sheet.dart';

class DashboardScreen extends StatelessWidget {
  final AppController controller;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenPaywall;
  final VoidCallback onOpenWrapped;
  final VoidCallback onOpenAuditor;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenCalendar,
    required this.onOpenPaywall,
    required this.onOpenWrapped,
    required this.onOpenAuditor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = controller.currentTheme;
    final summary = controller.currentSummary;
    final market = controller.market;
    final settings = controller.settings;
    final monthTitle =
        '${PayrollEngine2027.turkishMonths[controller.selectedMonth - 1]} ${controller.selectedYear}';

    final netPlusLive = summary.netTakeHome + controller.liveEarnedAmount;
    final usdEquivalent =
        market.usdTry > 0 ? netPlusLive / market.usdTry : 0.0;
    final goldEquivalent =
        market.gramGoldTry > 0 ? netPlusLive / market.gramGoldTry : 0.0;

    final annualOvertime = controller.currentYearTotalOvertime;
    final leaveStats = controller.currentYearLeaveStats;
    final estGross =
        PayrollEngine2027.estimateGrossFromNetJanuary(settings.baseNetSalary);
    final taxProjection = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: estGross,
    );
    final currentTaxMonth =
        taxProjection[(controller.selectedMonth - 1).clamp(0, 11)];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      children: [
        _buildTopLiveBar(context, theme),
        const SizedBox(height: 10),
        _buildWorkplaceSwitcherBar(context, theme),
        if (!settings.hasCompletedOnboarding) ...[
          const SizedBox(height: 12),
          _buildQuickSetupBanner(context, theme),
        ],
        const SizedBox(height: 12),
        _buildMonthAndThemeSwitcher(context, theme, monthTitle),
        const SizedBox(height: 14),
        _buildHeroEarningsCard(
          context,
          theme: theme,
          netTotal: netPlusLive,
          summary: summary,
          usdEquivalent: usdEquivalent,
          goldEquivalent: goldEquivalent,
        ),
        const SizedBox(height: 16),
        _buildLiveOvertimeClockCard(context, theme),
        const SizedBox(height: 16),
        _buildLeaveAndAlarmRow(context, theme, leaveStats),
        const SizedBox(height: 16),
        _buildGenZGoalCard(context, theme, summary),
        const SizedBox(height: 16),
        _buildGaugesRow(
          theme: theme,
          annualOvertime: annualOvertime,
          taxBracketPercent: currentTaxMonth.bracketPercent,
          cumulativeBase: currentTaxMonth.cumulativeTaxBase,
        ),
        const SizedBox(height: 16),
        _buildQuickActionsGrid(context, theme),
      ],
    );
  }

  Widget _buildTopLiveBar(BuildContext context, AppThemePreset theme) {
    final market = controller.market;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.cardBorder),
      ),
      child: Row(
        children: [
          PulsingLiveDot(
            color: market.isLiveFromInternet
                ? const Color(0xFF00E676)
                : theme.secondary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              market.isLiveFromInternet
                  ? 'CANLI VERİ • \$1 = ${market.usdTry.toStringAsFixed(2)}₺  •  €1 = ${market.eurTry.toStringAsFixed(2)}₺  •  2027 Tatiller Aktif'
                  : '2027 MEVZUAT AKTİF • \$1 ≈ ${market.usdTry.toStringAsFixed(2)}₺ (Yenilemek için dokun)',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: theme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: controller.isSyncingLive
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    controller.refreshLiveInternetData();
                  },
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: controller.isSyncingLive
                  ? SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.primary,
                      ),
                    )
                  : Icon(Icons.sync_rounded, size: 17, color: theme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkplaceSwitcherBar(
      BuildContext context, AppThemePreset theme) {
    final workplaces = controller.settings.workplaces;
    final activeId = controller.settings.activeWorkplaceId;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final wp in workplaces)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.switchWorkplace(wp.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: wp.id == activeId
                        ? theme.primary.withValues(alpha: 0.18)
                        : theme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          wp.id == activeId ? theme.primary : theme.cardBorder,
                      width: wp.id == activeId ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        wp.workMode.icon,
                        size: 14,
                        color: wp.id == activeId
                            ? theme.primary
                            : theme.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        wp.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: wp.id == activeId
                              ? theme.primary
                              : theme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _showAddWorkplaceDialog(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_circle_outline_rounded,
                      size: 14, color: theme.secondary),
                  const SizedBox(width: 5),
                  Text(
                    '+ Ek İş / Şantiye Ekle',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: theme.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSetupBanner(BuildContext context, AppThemePreset theme) {
    return StyledCard(
      theme: theme,
      onTap: () => showQuickOnboardingSheet(context, controller),
      borderColor: theme.secondary.withValues(alpha: 0.65),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.secondary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.auto_fix_high_rounded,
                color: theme.secondary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kendi 2027 Maaş & Vardiya Düzenini Kur (20 sn)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  'Şu an örnek veri açık. Dokunarak asgari ücret veya kendi maaşını tanımla!',
                  style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.secondary),
        ],
      ),
    );
  }

  Widget _buildMonthAndThemeSwitcher(
    BuildContext context,
    AppThemePreset theme,
    String monthTitle,
  ) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.cardBorder),
          ),
          child: Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => controller.setSelectedMonth(
                  controller.selectedYear,
                  controller.selectedMonth - 1,
                ),
              ),
              Text(
                monthTitle,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: theme.textPrimary,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => controller.setSelectedMonth(
                  controller.selectedYear,
                  controller.selectedMonth + 1,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        FilledButton.tonalIcon(
          onPressed: () => _showQuickThemeSheet(context),
          icon: Icon(Icons.palette_outlined, size: 17, color: theme.primary),
          label: Text(
            'Tema',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: theme.textPrimary,
            ),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: theme.surface,
            side: BorderSide(color: theme.cardBorder),
          ),
        ),
        const SizedBox(width: 8),
        if (!controller.settings.hasActivePro)
          FilledButton.icon(
            onPressed: onOpenPaywall,
            icon: const Icon(Icons.workspace_premium_rounded, size: 17),
            label: const Text(
              'PRO',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: theme.secondary,
              foregroundColor: Colors.black,
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.primary),
            ),
            child: Row(
              children: [
                Icon(Icons.verified_rounded, size: 16, color: theme.primary),
                const SizedBox(width: 4),
                Text(
                  'PRO AKTİF',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: theme.primary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildHeroEarningsCard(
    BuildContext context, {
    required AppThemePreset theme,
    required double netTotal,
    required MonthlySummary summary,
    required double usdEquivalent,
    required double goldEquivalent,
  }) {
    final hasMultiJobs = controller.settings.workplaces.length > 1;
    final combinedAll = controller.combinedAllWorkplacesNetTakeHome +
        controller.liveEarnedAmount;

    return StyledCard(
      theme: theme,
      gradient: theme.heroGradient,
      borderColor: theme.primary.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '${controller.settings.activeWorkplace.name.toUpperCase()} • ${controller.settings.payCutoffDay == 1 ? "Ay Sonu" : "Ayın ${controller.settings.payCutoffDay}'i"}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onOpenWrapped,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 14, color: Color(0xFFFFD54F)),
                      SizedBox(width: 5),
                      Text(
                        'Wrapped Story',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Bu Dönem Tahmini Net Ele Geçen',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          RollingCurrencyText(
            value: netTotal,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          if (hasMultiJobs) ...[
            const SizedBox(height: 4),
            Text(
              'Tüm İş Yerleri Birleşik Gelir: ${formatTL(combinedAll)}',
              style: const TextStyle(
                color: Color(0xFF69F0AE),
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _miniCurrencyPill(
                icon: Icons.attach_money_rounded,
                text: '\$${usdEquivalent.toStringAsFixed(0)} USD',
              ),
              _miniCurrencyPill(
                icon: Icons.diamond_outlined,
                text: '${goldEquivalent.toStringAsFixed(1)} Gr Altın',
              ),
              _miniCurrencyPill(
                icon: Icons.schedule_rounded,
                text:
                    '+${summary.overtimeHours.toStringAsFixed(1)} Saat Mesai',
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _heroSubMetric(
                    'Ana Maaş / Yevmiye',
                    formatTL(summary.baseEarnings, decimals: 0),
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  color: Colors.white.withValues(alpha: 0.16),
                ),
                Expanded(
                  child: _heroSubMetric(
                    'Mesai + Tatil + Prim',
                    '+${formatTL(summary.totalExtraEarnings, decimals: 0)}',
                    highlight: const Color(0xFF69F0AE),
                  ),
                ),
                Container(
                  width: 1,
                  height: 30,
                  color: Colors.white.withValues(alpha: 0.16),
                ),
                Expanded(
                  child: _heroSubMetric(
                    'Yan Hak - Kesinti',
                    formatTL(summary.allowances - summary.deductions,
                        decimals: 0),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniCurrencyPill({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFFFFE082)),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroSubMetric(String label, String value, {Color? highlight}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: highlight ?? Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveOvertimeClockCard(
      BuildContext context, AppThemePreset theme) {
    final hourlyRate = controller.settings.hourlyNetRate;
    return StyledCard(
      theme: theme,
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.bolt_rounded, color: theme.primary, size: 22),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Canlı Mesai Sayacı & Akan Kazanç',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      'Saatlik baz: ${formatTL(hourlyRate)} × ${controller.liveMultiplier.toStringAsFixed(2)} katsayı = ${formatTL(hourlyRate * controller.liveMultiplier)}/saat',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final (mult, label) in [
                (1.25, '%25 Esnek'),
                (1.50, '%50 Normal'),
                (2.00, '%100 Tatil'),
              ])
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => controller.setLiveMultiplier(mult),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: controller.liveMultiplier == mult
                          ? theme.primary.withValues(alpha: 0.20)
                          : theme.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: controller.liveMultiplier == mult
                            ? theme.primary
                            : theme.cardBorder,
                        width: controller.liveMultiplier == mult ? 1.6 : 1,
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: controller.liveMultiplier == mult
                            ? theme.primary
                            : theme.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          LiquidPulseClockRing(
            isRunning: controller.isClockRunning,
            elapsedSeconds: controller.liveElapsedSeconds,
            liveEarned: controller.liveEarnedAmount,
            theme: theme,
            onToggle: () {
              HapticFeedback.mediumImpact();
              controller.toggleLiveClock();
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    controller.toggleLiveClock();
                  },
                  icon: Icon(controller.isClockRunning
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded),
                  label: Text(
                    controller.isClockRunning
                        ? 'Mola / Duraklat'
                        : 'Mesai Başlat',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (controller.liveElapsedSeconds > 0) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      HapticFeedback.heavyImpact();
                      final target = DateTime(
                        controller.selectedYear,
                        controller.selectedMonth,
                        DateTime.now().day.clamp(1, 28),
                      );
                      final savedHours = controller
                          .finishAndSaveLiveClockToSelectedDate(target);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '+${savedHours.toStringAsFixed(2)} saat mesai takvime eklendi! 🎉',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text(
                      'Bitir & Kaydet',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveAndAlarmRow(
    BuildContext context,
    AppThemePreset theme,
    ({int annualUsed, int sickUsed}) leaveStats,
  ) {
    final totalLeave = controller.settings.annualLeaveEntitlement;
    final remainingLeave = (totalLeave - leaveStats.annualUsed).clamp(0, 99);
    final alarmOn = controller.settings.smartShiftAlarmEnabled;

    return Row(
      children: [
        Expanded(
          child: StyledCard(
            theme: theme,
            onTap: onOpenCalendar,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.beach_access_rounded,
                        size: 18, color: theme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Yıllık İzin Bakiyesi',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$remainingLeave / $totalLeave Gün Kaldı',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Köprü tatil fırsatlarını gör →',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: theme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StyledCard(
            theme: theme,
            onTap: () {
              final next = !alarmOn;
              controller.updateSettings(
                controller.settings.copyWith(smartShiftAlarmEnabled: next),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    next
                        ? 'Akıllı Vardiya Alarmı aktif (${controller.settings.alarmMinutesBeforeShift} dk önce) ⏰'
                        : 'Akıllı Vardiya Alarmı kapatıldı',
                  ),
                ),
              );
            },
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      alarmOn
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined,
                      size: 18,
                      color: alarmOn ? theme.secondary : theme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Vardiya Alarmı',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: theme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  alarmOn
                      ? '${controller.settings.alarmMinutesBeforeShift} Dk Önce'
                      : 'Kapalı',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  alarmOn ? 'Vardiyaya göre otomatik' : 'Açmak için dokun',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: alarmOn ? theme.secondary : theme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenZGoalCard(
    BuildContext context,
    AppThemePreset theme,
    MonthlySummary summary,
  ) {
    final target = controller.settings.goalTargetAmount <= 0
        ? 25000.0
        : controller.settings.goalTargetAmount;
    final progress = (summary.totalExtraEarnings / target).clamp(0.0, 1.0);
    final coffees = (summary.totalExtraEarnings / 135.0).floor();

    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.rocket_launch_rounded,
                  color: theme.secondary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hedef Kumbarası: ${controller.settings.goalTitle}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Text(
                '%${(progress * 100).toStringAsFixed(0)}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: theme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) {
                return LinearProgressIndicator(
                  value: val,
                  minHeight: 11,
                  backgroundColor: theme.surfaceAlt,
                  color: theme.primary,
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Sadece ek mesaiyle: ${formatTL(summary.totalExtraEarnings, decimals: 0)} / ${formatTL(target, decimals: 0)}',
                style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
              ),
              Text(
                '☕ ≈ $coffees Kahve',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.secondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGaugesRow({
    required AppThemePreset theme,
    required double annualOvertime,
    required int taxBracketPercent,
    required double cumulativeBase,
  }) {
    final limitRatio =
        annualOvertime / PayrollEngine2027.legalAnnualOvertimeLimit;
    final taxRatio = (taxBracketPercent - 15) / 25.0;

    return Row(
      children: [
        Expanded(
          child: StyledCard(
            theme: theme,
            padding: const EdgeInsets.all(14),
            child: AnimatedRadialGauge(
              ratio: limitRatio,
              title: '4857 Yıllık 270s Sınırı',
              centerValue: '${annualOvertime.toStringAsFixed(0)}s',
              subtitle: annualOvertime >= 270
                  ? 'Yasal sınır aşıldı!'
                  : 'Kalan: ${(270 - annualOvertime).toStringAsFixed(0)} saat',
              startColor: theme.primary,
              endColor: theme.danger,
              theme: theme,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StyledCard(
            theme: theme,
            padding: const EdgeInsets.all(14),
            child: AnimatedRadialGauge(
              ratio: taxRatio.clamp(0.15, 1.0),
              title: '2027 Vergi Dilimi',
              centerValue: '%$taxBracketPercent',
              subtitle: 'Matrah: ${formatTL(cumulativeBase, decimals: 0)}',
              startColor: theme.primary,
              endColor: theme.secondary,
              theme: theme,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context, AppThemePreset theme) {
    return Column(
      children: [
        StyledCard(
          theme: theme,
          onTap: onOpenAuditor,
          borderColor: theme.primary.withValues(alpha: 0.4),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.primary.withValues(alpha: 0.16),
                child: Icon(Icons.verified_rounded,
                    color: theme.primary, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Şirket Maaşımı Eksik mi Yatırdı? (Bordro Denetçisi)',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      'Bankaya yatan tutarı karşılaştır, eksik mesai varsa hazır İK dilekçesi al.',
                      style:
                          TextStyle(fontSize: 11.5, color: theme.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: theme.primary),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: StyledCard(
                theme: theme,
                onTap: onOpenCalendar,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: theme.primary.withValues(alpha: 0.16),
                      child: Icon(Icons.edit_calendar_rounded,
                          color: theme.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vardiya Boya',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: theme.textPrimary,
                            ),
                          ),
                          Text(
                            'Takvim & Köprü İzin',
                            style: TextStyle(
                                fontSize: 11, color: theme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StyledCard(
                theme: theme,
                onTap: onOpenWrapped,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: theme.accent.withValues(alpha: 0.18),
                      child: Icon(Icons.ios_share_rounded,
                          color: theme.accent, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PDF, Excel & PNG',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: theme.textPrimary,
                            ),
                          ),
                          Text(
                            'Puantaj & Story İndir',
                            style: TextStyle(
                                fontSize: 11, color: theme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showAddWorkplaceDialog(BuildContext context) {
    final theme = controller.currentTheme;
    final nameCtrl = TextEditingController();
    final payCtrl = TextEditingController(text: '2000');
    WorkMode mode = WorkMode.dailyWage;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            return AlertDialog(
              backgroundColor: theme.surface,
              title: Text(
                'Yeni İş Yeri / Ek Gelir Ekle',
                style: TextStyle(
                    fontWeight: FontWeight.w900, color: theme.textPrimary),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'İş Yeri / Ek İş Adı (Örn: Hafta Sonu Kurye)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<WorkMode>(
                    initialValue: mode,
                    decoration: const InputDecoration(
                      labelText: 'Ücret Modeli',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final m in WorkMode.values)
                        DropdownMenuItem(value: m, child: Text(m.title)),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDlgState(() {
                          mode = val;
                          payCtrl.text =
                              val == WorkMode.dailyWage ? '2000' : '38000';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: payCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: mode == WorkMode.dailyWage
                          ? 'Günlük Yevmiye (₺)'
                          : 'Aylık Net Maaş (₺)',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('İptal'),
                ),
                FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim().isEmpty
                        ? 'Ek İş #${controller.settings.workplaces.length}'
                        : nameCtrl.text.trim();
                    final amount = double.tryParse(payCtrl.text) ?? 2000.0;
                    controller.addWorkplaceProfile(
                      WorkplaceProfile(
                        id: 'wp_${DateTime.now().millisecondsSinceEpoch}',
                        name: name,
                        workMode: mode,
                        baseNetSalary:
                            mode == WorkMode.dailyWage ? amount * 26 : amount,
                        dailyWage:
                            mode == WorkMode.dailyWage ? amount : amount / 30,
                      ),
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text('Ekle ve Geç'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showQuickThemeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: controller.currentTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final activeTheme = controller.currentTheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Görünüm & Rakip Tema Stilleri',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: activeTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fintech karanlık, Supershift vardiya, Klasik Puantaj veya Yeni Nesil Gen-Z teması seç:',
                  style:
                      TextStyle(fontSize: 12, color: activeTheme.textSecondary),
                ),
                const SizedBox(height: 14),
                for (final preset in AppThemes.presets)
                  ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: CircleAvatar(
                      backgroundColor: preset.background,
                      child:
                          Icon(Icons.circle, color: preset.primary, size: 18),
                    ),
                    title: Row(
                      children: [
                        Text(
                          preset.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: activeTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: preset.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            preset.inspiredBy,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: preset.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      preset.subtitle,
                      style: TextStyle(
                          fontSize: 11.5, color: activeTheme.textSecondary),
                    ),
                    trailing: controller.settings.themeId == preset.id
                        ? Icon(Icons.check_circle_rounded,
                            color: activeTheme.primary)
                        : null,
                    onTap: () {
                      controller.setTheme(preset.id);
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
