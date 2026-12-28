import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/smart_advisor_service.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/onboarding_sheet.dart';

class DashboardScreen extends StatelessWidget {
  final AppController controller;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenPaywall;
  final VoidCallback onOpenStatement;
  final VoidCallback onOpenAuditor;
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onOpenCalendar,
    required this.onOpenPaywall,
    required this.onOpenStatement,
    required this.onOpenAuditor,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final theme = controller.currentTheme;
    final summary = controller.currentSummary;
    final market = controller.market;
    final settings = controller.settings;
    final masked = settings.hideBalances;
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

    final insights = SmartAdvisorService.generateInsights(
      year: controller.selectedYear,
      month: controller.selectedMonth,
      settings: settings,
      summary: summary,
      market: market,
      annualOvertime: annualOvertime,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
      children: [
        _buildMarketTickerStrip(theme),
        const SizedBox(height: 10),
        _buildAccountAndPeriodHeader(context, theme, monthTitle),
        if (!settings.hasCompletedOnboarding) ...[
          const SizedBox(height: 12),
          _buildQuickSetupBanner(context, theme),
        ],
        if (controller.shouldShowFlashDiscount) ...[
          const SizedBox(height: 12),
          _buildFlashDiscountCampaignBanner(context, theme),
        ],
        const SizedBox(height: 12),
        _buildBankingAccountCard(
          context,
          theme: theme,
          netTotal: netPlusLive,
          summary: summary,
          usdEquivalent: usdEquivalent,
          goldEquivalent: goldEquivalent,
          masked: masked,
        ),
        const SizedBox(height: 12),
        _buildPaydayVelocityAndQuickActionsCard(context, theme, masked),
        if (insights.isNotEmpty) ...[
          const SizedBox(height: 14),
          _buildSmartAdvisorCard(theme, insights),
        ],
        const SizedBox(height: 14),
        _buildLiveChronometerCard(context, theme, masked),
        const SizedBox(height: 14),
        _buildSavingsPlanAndLeaveRow(theme, summary, leaveStats, masked),
        const SizedBox(height: 14),
        _buildGaugesRow(
          theme: theme,
          annualOvertime: annualOvertime,
          taxBracketPercent: currentTaxMonth.bracketPercent,
          cumulativeBase: currentTaxMonth.cumulativeTaxBase,
          masked: masked,
        ),
        const SizedBox(height: 14),
        _buildViralReferralAndFamilyShareCard(context, theme),
        const SizedBox(height: 14),
        _buildBankingOperationsList(theme),
        if (!settings.hasActivePro && !controller.sponsoredCardDismissed) ...[
          const SizedBox(height: 14),
          _buildMinimalSponsoredStrip(theme),
        ],
      ],
    );
  }

  Widget _buildMarketTickerStrip(AppThemePreset theme) {
    final market = controller.market;
    final t = controller.trEn;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.cardBorder),
      ),
      child: Row(
        children: [
          PulsingLiveDot(
            color: market.isLiveFromInternet
                ? const Color(0xFF10B981)
                : theme.secondary,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '${t("PİYASA & MEVZUAT", "LIVE FX & LAW")}  •  USD ${market.usdTry.toStringAsFixed(2)} ₺  |  EUR ${market.eurTry.toStringAsFixed(2)} ₺  |  ${t("ALTIN", "GOLD")} ${market.gramGoldTry.toStringAsFixed(0)} ₺',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: theme.textSecondary,
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: controller.isSyncingLive
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    controller.refreshLiveInternetData();
                  },
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: controller.isSyncingLive
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.primary,
                      ),
                    )
                  : Icon(Icons.sync_rounded,
                      size: 16, color: theme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountAndPeriodHeader(
    BuildContext context,
    AppThemePreset theme,
    String monthTitle,
  ) {
    final workplaces = controller.settings.workplaces;
    final activeId = controller.settings.activeWorkplaceId;
    final isPro = controller.settings.hasActivePro;
    final t = controller.trEn;

    return Column(
      children: [
        Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.cardBorder),
              ),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_left_rounded, size: 20),
                    onPressed: () {
                      controller.registerUserAction();
                      controller.setSelectedMonth(
                        controller.selectedYear,
                        controller.selectedMonth - 1,
                      );
                    },
                  ),
                  Text(
                    monthTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: theme.textPrimary,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.chevron_right_rounded, size: 20),
                    onPressed: () {
                      controller.registerUserAction();
                      controller.setSelectedMonth(
                        controller.selectedYear,
                        controller.selectedMonth + 1,
                      );
                    },
                  ),
                ],
              ),
            ),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: () => _showQuickThemeSheet(context),
              icon: Icon(Icons.tune_rounded, size: 15, color: theme.primary),
              label: Text(
                t('Görünüm', 'Theme'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: theme.surface,
                side: BorderSide(color: theme.cardBorder),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              ),
            ),
            const SizedBox(width: 8),
            if (!isPro)
              FilledButton.icon(
                onPressed: onOpenPaywall,
                icon: const Icon(Icons.workspace_premium_rounded, size: 15),
                label: const Text(
                  'PRO',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.secondary,
                  foregroundColor: Colors.black,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.primary),
                ),
                child: Text(
                  t('PRO HESAP', 'PRO ACTIVE'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: theme.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final wp in workplaces)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.switchWorkplace(wp.id);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: wp.id == activeId
                            ? theme.primary.withValues(alpha: 0.14)
                            : theme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: wp.id == activeId
                              ? theme.primary
                              : theme.cardBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            wp.workMode.icon,
                            size: 13,
                            color: wp.id == activeId
                                ? theme.primary
                                : theme.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            wp.name,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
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
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  if (!isPro && workplaces.isNotEmpty) {
                    onOpenPaywall();
                    return;
                  }
                  _showAddWorkplaceDialog(context);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: theme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: theme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isPro
                            ? Icons.add_circle_outline_rounded
                            : Icons.lock_outline_rounded,
                        size: 13,
                        color: theme.secondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        t('Ek İş / İkinci Hesap', 'Second Job / Account'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: theme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickSetupBanner(BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    return StyledCard(
      theme: theme,
      onTap: () => showQuickOnboardingSheet(context, controller),
      borderColor: theme.primary.withValues(alpha: 0.45),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.account_balance_wallet_outlined,
                color: theme.primary, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('Maaş & Vardiya Hesabınızı Tanımlayın',
                      'Configure Your Salary & Shift Profile'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  t('2027 asgari ücret veya özel sözleşme parametrelerinizi 20 saniyede girin.',
                      'Set your net salary, pay cutoff day, and shift cycle in 20 seconds.'),
                  style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.textSecondary),
        ],
      ),
    );
  }

  Widget _buildFlashDiscountCampaignBanner(
      BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    return StyledCard(
      theme: theme,
      onTap: onOpenPaywall,
      borderColor: theme.secondary.withValues(alpha: 0.65),
      padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: theme.secondary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              t('%60 İNDİRİM', '60% OFF'),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: theme.secondary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('2027 Lansman Kampanyası • Yıllık PRO 159,99 ₺',
                      '2027 Launch Offer • Annual PRO 159.99 ₺'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  t('399 ₺ yerine aylık 13,30 ₺\'ye tam bordro denetimi, Excel ve çoklu hesap.',
                      'Unlock full payslip audit, Excel export, and multi-job accounts.'),
                  style: TextStyle(fontSize: 11, color: theme.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: t('Kapat', 'Dismiss'),
            onPressed: controller.dismissDiscountBanner,
            icon: Icon(Icons.close_rounded,
                size: 16, color: theme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildBankingAccountCard(
    BuildContext context, {
    required AppThemePreset theme,
    required double netTotal,
    required MonthlySummary summary,
    required double usdEquivalent,
    required double goldEquivalent,
    required bool masked,
  }) {
    final t = controller.trEn;
    final hasMultiJobs = controller.settings.workplaces.length > 1;
    final combinedAll = controller.combinedAllWorkplacesNetTakeHome +
        controller.liveEarnedAmount;
    final sparkPoints = controller.currentPeriodSparkline;

    return StyledCard(
      theme: theme,
      gradient: theme.heroGradient,
      borderColor: theme.secondary.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${t("MAAŞ & PUANTAJ HESABI", "PAYROLL VAULT")}  •  ${controller.settings.activeWorkplace.name.toUpperCase()}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  controller.toggleHideBalances();
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Icon(
                    masked
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                    color: Colors.white70,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: onOpenStatement,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined,
                          size: 13, color: Color(0xFFD4AF37)),
                      const SizedBox(width: 5),
                      Text(
                        t('Ekstre', 'Statement'),
                        style: const TextStyle(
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
          const SizedBox(height: 15),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Dönem Sonu Tahmini Net Bakiye',
                          'Projected Net Period Take-Home'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.70),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    RollingCurrencyText(
                      value: netTotal,
                      masked: masked,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Midas / Revolut tarzı canlı dönem hakediş ivmesi Sparkline
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      t('Dönem İvmesi', '30d Accrual'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    EarningsSparklineChart(
                      points: sparkPoints,
                      height: 40,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasMultiJobs) ...[
            const SizedBox(height: 4),
            Text(
              '${t("Tüm Hesaplar Konsolide Toplam", "Consolidated Multi-Job Total")}: ${formatTL(combinedAll, masked: masked)}',
              style: const TextStyle(
                color: Color(0xFF6EE7B7),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _miniAssetBadge(
                label: masked
                    ? 'USD: ••••'
                    : 'USD: \$${usdEquivalent.toStringAsFixed(0)}',
              ),
              _miniAssetBadge(
                label: masked
                    ? '${t("ALTIN", "GOLD")}: •••'
                    : '${t("Altın", "Gold")}: ${goldEquivalent.toStringAsFixed(1)} gr',
              ),
              _miniAssetBadge(
                label:
                    '${t("Fazla Çalışma", "Overtime")}: +${summary.overtimeHours.toStringAsFixed(1)} ${t("Saat", "h")}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.24),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ledgerColumn(
                    t('Ana Hakediş', 'Base Pay'),
                    formatTL(summary.baseEarnings, decimals: 0, masked: masked),
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                Expanded(
                  child: _ledgerColumn(
                    t('Mesai & UBGT', 'Overtime & Hol.'),
                    '+${formatTL(summary.totalExtraEarnings, decimals: 0, masked: masked)}',
                    highlight: const Color(0xFF34D399),
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                Expanded(
                  child: _ledgerColumn(
                    t('Yan Hak - Avans', 'Perks - Adv.'),
                    formatTL(summary.allowances - summary.deductions,
                        decimals: 0, masked: masked),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Monzo Maaş Günü Geri Sayımı + Papara/Mesailerim Tek Dokunuşla Hızlı Mesai & Avans Barı
  Widget _buildPaydayVelocityAndQuickActionsCard(
    BuildContext context,
    AppThemePreset theme,
    bool masked,
  ) {
    final t = controller.trEn;
    final velocity = controller.paydayVelocityInfo;

    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_available_rounded,
                  size: 17, color: theme.primary),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  velocity.daysUntilPayday == 0
                      ? t('Bugün Maaş Hesap Kesim Günü', 'Today is Payday Cutoff')
                      : t('Maaş Gününe ${velocity.daysUntilPayday} Gün Kaldı',
                          '${velocity.daysUntilPayday} Days Until Payday'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Text(
                '${t("Bugüne Kadar", "Accrued")}: ${formatTL(velocity.accruedSoFar, decimals: 0, masked: masked)}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: velocity.periodProgress,
              minHeight: 5,
              backgroundColor: theme.surfaceAlt,
              color: theme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                t('Hızlı İşlem:', 'Quick Log:'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _quickActionPill(
                        theme: theme,
                        label: t('+1s Mesai', '+1h OT'),
                        color: theme.primary,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          controller.quickAddOvertimeToActiveDay(1.0);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(t(
                                  '+1 saat fazla mesai hesaba işlendi.',
                                  '+1h overtime logged.')),
                            ),
                          );
                        },
                      ),
                      _quickActionPill(
                        theme: theme,
                        label: t('+2s Mesai', '+2h OT'),
                        color: theme.primary,
                        onTap: () {
                          HapticFeedback.lightImpact();
                          controller.quickAddOvertimeToActiveDay(2.0);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(t(
                                  '+2 saat fazla mesai hesaba işlendi.',
                                  '+2h overtime logged.')),
                            ),
                          );
                        },
                      ),
                      _quickActionPill(
                        theme: theme,
                        label: t('+4s Tatil (2x)', '+4h Holiday (2x)'),
                        color: theme.secondary,
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          controller.quickAddOvertimeToActiveDay(4.0,
                              customMult: 2.0);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(t(
                                  '+4 saat çift yevmiyeli (2x) mesai işlendi.',
                                  '+4h double-rate overtime logged.')),
                            ),
                          );
                        },
                      ),
                      _quickActionPill(
                        theme: theme,
                        label: t('Avans Düş', 'Cash Advance'),
                        color: theme.danger,
                        onTap: () => _showQuickAdvanceDialog(context, theme),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickActionPill({
    required AppThemePreset theme,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ),
    );
  }

  void _showQuickAdvanceDialog(BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    final amountCtrl = TextEditingController(text: '3000');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text(
          t('Maaş Avansı / Kesinti Kaydı', 'Record Salary Cash Advance'),
          style:
              TextStyle(fontWeight: FontWeight.w800, color: theme.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t(
                'Ay ortasında aldığınız maaş avansı dönem sonu net bakiyenizden otomatik düşülür. (Mevcut kesinti: ${formatTL(controller.settings.monthlyDeductions, decimals: 0)})',
                'Mid-month salary advances are deducted from your projected net payout.',
              ),
              style: TextStyle(fontSize: 12, color: theme.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: t('Avans Tutarı (₺)', 'Advance Amount (₺)'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          if (controller.settings.monthlyDeductions > 0)
            TextButton(
              onPressed: () {
                controller.updateSettings(
                    controller.settings.copyWith(monthlyDeductions: 0));
                Navigator.pop(ctx);
              },
              child: Text(t('Kesintileri Sıfırla', 'Reset Advances'),
                  style: TextStyle(color: theme.danger)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('İptal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              controller.addCashAdvanceDeduction(amt);
              Navigator.pop(ctx);
            },
            child: Text(t('Bakiyeden Düş', 'Apply')),
          ),
        ],
      ),
    );
  }

  Widget _buildViralReferralAndFamilyShareCard(
      BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                HapticFeedback.selectionClick();
                final rosterTxt = controller.buildFamilyScheduleShareText();
                Clipboard.setData(ClipboardData(text: rosterTxt));
                SharePlus.instance.share(ShareParams(text: rosterTxt));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t(
                      'Vardiya planı kopyalandı; eşinize veya ekibinize gönderebilirsiniz.',
                      'Shift roster copied for family or team sharing.',
                    )),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.primary.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.share_outlined,
                          size: 18, color: theme.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Eş / Aile Vardiya Paylaş', 'Share Family Roster'),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: theme.textPrimary,
                            ),
                          ),
                          Text(
                            t('WhatsApp çizelge özeti', '1-tap schedule text'),
                            style: TextStyle(
                                fontSize: 10.5, color: theme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(width: 1, height: 34, color: theme.cardBorder),
          const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                HapticFeedback.mediumImpact();
                final inviteTxt = t(
                  'Maaş, vardiya ve 2027 vergi dilimi hesabımı Kuzey Studio "Mesai & Maaş 2027" ile takip ediyorum. Bordro fark denetçisini mutlaka dene!',
                  'I track my shifts, overtime, and net payroll with Shift & Pay Vault 2027 by Kuzey Studio.',
                );
                Clipboard.setData(ClipboardData(text: inviteTxt));
                SharePlus.instance.share(ShareParams(text: inviteTxt));
                controller.unlockReferralPro7Days();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t(
                      'Davet bağlantısı paylaşıldı — 7 Günlük Ücretsiz PRO hesabınıza tanımlandı.',
                      'Invite shared — 7 Days Free PRO unlocked on your account.',
                    )),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.secondary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.workspace_premium_rounded,
                          size: 18, color: theme.secondary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Arkadaşını Davet Et', 'Invite a Coworker'),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: theme.textPrimary,
                            ),
                          ),
                          Text(
                            t('7 Gün PRO Hediye', 'Earn 7 Days PRO'),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: theme.secondary,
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
        ],
      ),
    );
  }

  Widget _miniAssetBadge({required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _ledgerColumn(String label, String value, {Color? highlight}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: highlight ?? Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartAdvisorCard(
    AppThemePreset theme,
    List<SmartInsightItem> insights,
  ) {
    final t = controller.trEn;
    final idx = controller.advisorIndex % insights.length;
    final item = insights[idx];

    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded,
                  size: 17, color: theme.secondary),
              const SizedBox(width: 7),
              Text(
                '${t("AKILLI FİNANS ÖNERİSİ", "SMART ADVISOR")}  •  ${item.category}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: theme.secondary,
                ),
              ),
              const Spacer(),
              if (insights.length > 1)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => controller.nextSmartInsight(insights.length),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      '${t("Sonraki", "Next")} (${idx + 1}/${insights.length}) →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            item.title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.body,
            style: TextStyle(
              fontSize: 12,
              height: 1.35,
              color: theme.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: () => onNavigateTab(item.targetTabIndex),
              child: Text(
                '${item.actionLabel} →',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: theme.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveChronometerCard(
    BuildContext context,
    AppThemePreset theme,
    bool masked,
  ) {
    final t = controller.trEn;
    final hourlyRate = controller.settings.hourlyNetRate;
    return StyledCard(
      theme: theme,
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Canlı Mesai Hakediş Kronometresi',
                          'Live Overtime Accrual Chronometer'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      masked
                          ? t(
                              'Saatlik birim ücret gizlendi • Katsayı: ${controller.liveMultiplier}x',
                              'Hourly rate masked • Multiplier: ${controller.liveMultiplier}x')
                          : '${t("Birim saat", "Hourly")}: ${formatTL(hourlyRate)} × ${controller.liveMultiplier.toStringAsFixed(2)} = ${formatTL(hourlyRate * controller.liveMultiplier)}/${t("saat", "h")}',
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final (mult, label) in [
                (1.25, t('1.25x Fazla Süre', '1.25x Flex')),
                (1.50, t('1.50x Standart', '1.50x Standard')),
                (2.00, t('2.00x Tatil / UBGT', '2.00x Holiday')),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => controller.setLiveMultiplier(mult),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: controller.liveMultiplier == mult
                            ? theme.primary.withValues(alpha: 0.16)
                            : theme.surfaceAlt,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: controller.liveMultiplier == mult
                              ? theme.primary
                              : theme.cardBorder,
                        ),
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: controller.liveMultiplier == mult
                              ? theme.primary
                              : theme.textSecondary,
                        ),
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
            masked: masked,
            activeLabel: t('SAYAÇ AKTİF', 'RUNNING'),
            idleLabel: t('BAŞLAT', 'START'),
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
                  icon: Icon(
                    controller.isClockRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    size: 18,
                  ),
                  label: Text(
                    controller.isClockRunning
                        ? t('Sayacı Duraklat', 'Pause Timer')
                        : t('Mesai Kaydını Başlat', 'Start Live Overtime'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (controller.liveElapsedSeconds > 0) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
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
                            t(
                              '+${savedHours.toStringAsFixed(2)} saat mesai puantaj hesabına işlendi.',
                              '+${savedHours.toStringAsFixed(2)}h overtime saved to roster.',
                            ),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      t('Hesaba İşle', 'Save Log'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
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

  Widget _buildSavingsPlanAndLeaveRow(
    AppThemePreset theme,
    MonthlySummary summary,
    ({int annualUsed, int sickUsed}) leaveStats,
    bool masked,
  ) {
    final t = controller.trEn;
    final target = controller.settings.goalTargetAmount <= 0
        ? 25000.0
        : controller.settings.goalTargetAmount;
    final progress = (summary.totalExtraEarnings / target).clamp(0.0, 1.0);
    final monthsToTarget = summary.totalExtraEarnings > 200
        ? (target / summary.totalExtraEarnings)
        : 0.0;
    final totalLeave = controller.settings.annualLeaveEntitlement;
    final remainingLeave = (totalLeave - leaveStats.annualUsed).clamp(0, 99);

    return Row(
      children: [
        Expanded(
          child: StyledCard(
            theme: theme,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('BİRİKİM HEDEFİ', 'SAVINGS GOAL'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: theme.textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  controller.settings.goalTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: theme.surfaceAlt,
                    color: theme.primary,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  masked
                      ? '${t("İlerleme", "Progress")}: %${(progress * 100).toStringAsFixed(0)}'
                      : (monthsToTarget > 0
                          ? '%${(progress * 100).toStringAsFixed(0)} • ~${monthsToTarget.toStringAsFixed(1)} ${t("ayda tamamlanır", "mo to goal")}'
                          : t('Ek mesai birikim takibi',
                              'Overtime savings tracker')),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.textSecondary,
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
            onTap: onOpenCalendar,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('YILLIK İZİN HAKKI', 'ANNUAL LEAVE'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: theme.textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$remainingLeave / $totalLeave ${t("Gün", "Days")}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t('2027 köprü izin takvimi →', '2027 bridge holidays →'),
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
      ],
    );
  }

  Widget _buildGaugesRow({
    required AppThemePreset theme,
    required double annualOvertime,
    required int taxBracketPercent,
    required double cumulativeBase,
    required bool masked,
  }) {
    final t = controller.trEn;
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
              title: t('4857 Yıllık 270s Sınırı', 'Annual 270h Legal Cap'),
              centerValue: '${annualOvertime.toStringAsFixed(0)}s',
              subtitle: annualOvertime >= 270
                  ? t('Yasal sınır aşıldı', 'Cap exceeded')
                  : '${t("Kalan", "Remaining")}: ${(270 - annualOvertime).toStringAsFixed(0)}s',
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
              title: t('2027 Vergi Dilimi', '2027 Tax Bracket'),
              centerValue: '%$taxBracketPercent',
              subtitle: masked
                  ? t('Matrah Gizli', 'Tax Base Masked')
                  : '${t("Matrah", "Base")}: ${formatTL(cumulativeBase, decimals: 0)}',
              startColor: theme.primary,
              endColor: theme.secondary,
              theme: theme,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBankingOperationsList(AppThemePreset theme) {
    final t = controller.trEn;
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          _operationTile(
            theme: theme,
            icon: Icons.verified_outlined,
            title: t('Bordro & Maaş Fark Denetimi',
                'Payslip & Underpayment Audit'),
            subtitle: t(
                'Bankaya yatan maaş ile puantaj hakedişinizi karşılaştırın',
                'Compare bank deposit against calculated net & tax brackets'),
            onTap: onOpenAuditor,
          ),
          Divider(height: 14, color: theme.cardBorder),
          _operationTile(
            theme: theme,
            icon: Icons.calendar_month_outlined,
            title: t('Vardiya Planı & WhatsApp Çizelge Aktarımı',
                'Shift Roster & Smart Text Import'),
            subtitle: t(
                'Global vardiya şablonları, metinden içe aktarma ve aile paylaşımı',
                'Continental/DuPont cycles, quick text import, and family share'),
            onTap: onOpenCalendar,
          ),
          Divider(height: 14, color: theme.cardBorder),
          _operationTile(
            theme: theme,
            icon: Icons.description_outlined,
            title: t('Resmi PDF / Excel Puantaj & Hesap Ekstresi',
                'Official PDF / Excel Timesheet & Statement'),
            subtitle: t('İK imzalı puantaj cetveli ve aylık finansal özet kartı',
                'HR-ready printable A4 timesheet and monthly PNG statement'),
            onTap: onOpenStatement,
          ),
        ],
      ),
    );
  }

  Widget _operationTile({
    required AppThemePreset theme,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: theme.surfaceAlt,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: theme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: theme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style:
                        TextStyle(fontSize: 11.5, color: theme.textSecondary),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: theme.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimalSponsoredStrip(AppThemePreset theme) {
    final t = controller.trEn;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.surface.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: theme.surfaceAlt,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              t('REKLAM', 'AD'),
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: theme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: onOpenPaywall,
              child: Text(
                t(
                    'Kuzey Studio PRO ile tüm reklamları kapatın ve Excel çıktısını açın.',
                    'Remove ads and unlock Excel payroll exports with Kuzey Studio PRO.'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: theme.textSecondary,
                ),
              ),
            ),
          ),
          InkWell(
            onTap: controller.dismissSponsoredCard,
            child: Icon(Icons.close_rounded,
                size: 15, color: theme.textSecondary),
          ),
        ],
      ),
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
                'İkinci İş Yeri / Ek Hesap Ekle',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: theme.textPrimary),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Hesap / İş Yeri Adı',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<WorkMode>(
                    initialValue: mode,
                    decoration: const InputDecoration(
                      labelText: 'Çalışma Modeli',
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
                        ? 'Ek Hesap #${controller.settings.workplaces.length}'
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
                  child: const Text('Hesabı Oluştur'),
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final activeTheme = controller.currentTheme;
        final isPro = controller.settings.hasActivePro;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                controller.trEn(
                    'Kurumsal Görünüm Seçimi', 'Executive Theme Selection'),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: activeTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                controller.trEn(
                    'Kuzey Studio tarafından optimize edilmiş 3 seçkin bankacılık ve vardiya arayüzü:',
                    '3 refined banking and shift-work interfaces engineered by Kuzey Studio:'),
                style:
                    TextStyle(fontSize: 12, color: activeTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              for (final preset in AppThemes.presets)
                ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  leading: CircleAvatar(
                    backgroundColor: preset.background,
                    child: Icon(Icons.circle, color: preset.primary, size: 16),
                  ),
                  title: Row(
                    children: [
                      Text(
                        preset.name,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: activeTheme.textPrimary,
                        ),
                      ),
                      if (preset.isProTheme && !isPro) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: activeTheme.secondary.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'PRO',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: activeTheme.secondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    '${preset.inspiredBy} • ${preset.subtitle}',
                    style: TextStyle(
                        fontSize: 11.5, color: activeTheme.textSecondary),
                  ),
                  trailing: controller.settings.themeId == preset.id
                      ? Icon(Icons.check_circle_rounded,
                          color: activeTheme.primary)
                      : null,
                  onTap: () {
                    if (preset.isProTheme && !isPro) {
                      Navigator.pop(ctx);
                      onOpenPaywall();
                      return;
                    }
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
