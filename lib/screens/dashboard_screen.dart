import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';

class DashboardScreen extends StatelessWidget {
  final AppController controller;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenPaywall;
  final VoidCallback onOpenWrapped;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenCalendar,
    required this.onOpenPaywall,
    required this.onOpenWrapped,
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
        const SizedBox(height: 14),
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
        _buildGenZGoalCard(context, theme, summary),
        const SizedBox(height: 16),
        _buildGaugesRow(
          theme: theme,
          annualOvertime: annualOvertime,
          taxBracketPercent: currentTaxMonth.bracketPercent,
          cumulativeBase: currentTaxMonth.cumulativeTaxBase,
        ),
        const SizedBox(height: 16),
        _buildQuickActionsRow(context, theme),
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
    final onHeroText = Colors.white;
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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  '${controller.settings.workMode.title.toUpperCase()} • ${controller.settings.payCutoffDay == 1 ? "Ay Sonu Kesim" : "Ayın ${controller.settings.payCutoffDay}'i Kesim"}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Spacer(),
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
              color: onHeroText.withValues(alpha: 0.78),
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
                ChoiceChip(
                  label: Text(label),
                  selected: controller.liveMultiplier == mult,
                  onSelected: (_) => controller.setLiveMultiplier(mult),
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: controller.liveMultiplier == mult
                        ? theme.primary
                        : theme.textSecondary,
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
                    controller.isClockRunning ? 'Mola / Duraklat' : 'Mesai Başlat',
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

  Widget _buildQuickActionsRow(BuildContext context, AppThemePreset theme) {
    return Row(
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
                        '2027 Takvim & Döngü',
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
                        'PDF & Story',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: theme.textPrimary,
                        ),
                      ),
                      Text(
                        'İK Puantaj & Paylaş',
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
                style: TextStyle(fontSize: 12, color: activeTheme.textSecondary),
              ),
              const SizedBox(height: 14),
              for (final preset in AppThemes.presets)
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  leading: CircleAvatar(
                    backgroundColor: preset.background,
                    child: Icon(Icons.circle, color: preset.primary, size: 18),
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
        );
      },
    );
  }
}
