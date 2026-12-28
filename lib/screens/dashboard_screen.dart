import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: theme.surface,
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
              'PİYASA & MEVZUAT  •  USD ${market.usdTry.toStringAsFixed(2)} ₺  |  EUR ${market.eurTry.toStringAsFixed(2)} ₺  |  GR ALTIN ${market.gramGoldTry.toStringAsFixed(0)} ₺',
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
                'Görünüm',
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
                  'PRO HESAP',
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
                  // Çoklu iş yeri ekleme: 2. iş yeri PRO özelliğidir!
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
                        'Ek İş / İkinci Hesap',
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
                  'Maaş & Vardiya Hesabınızı Tanımlayın',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  '2027 asgari ücret veya özel sözleşme parametrelerinizi 20 saniyede girin.',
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
              '%60 İNDİRİM',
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
                  '2027 Lansman Kampanyası • Yıllık PRO 159,99 ₺',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  '399 ₺ yerine aylık 13,30 ₺\'ye tam bordro denetimi, Excel ve çoklu hesap.',
                  style: TextStyle(fontSize: 11, color: theme.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Kapat',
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
    final hasMultiJobs = controller.settings.workplaces.length > 1;
    final combinedAll = controller.combinedAllWorkplacesNetTakeHome +
        controller.liveEarnedAmount;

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
                  'MAAŞ & PUANTAJ HESABI  •  ${controller.settings.activeWorkplace.name.toUpperCase()}',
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
                  child: const Row(
                    children: [
                      Icon(Icons.receipt_long_rounded,
                          size: 13, color: Color(0xFFD4AF37)),
                      SizedBox(width: 5),
                      Text(
                        'Ekstre',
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
            'Dönem Sonu Tahmini Net Bakiye',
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
              fontSize: 33,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          if (hasMultiJobs) ...[
            const SizedBox(height: 4),
            Text(
              'Tüm Hesaplar Konsolide Toplam: ${formatTL(combinedAll, masked: masked)}',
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
                    : 'USD Karşılığı: \$${usdEquivalent.toStringAsFixed(0)}',
              ),
              _miniAssetBadge(
                label: masked
                    ? 'ALTIN: •••'
                    : 'Altın Değeri: ${goldEquivalent.toStringAsFixed(1)} gr',
              ),
              _miniAssetBadge(
                label:
                    'Fazla Çalışma: +${summary.overtimeHours.toStringAsFixed(1)} Saat',
              ),
            ],
          ),
          const SizedBox(height: 18),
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
                    'Ana Hakediş',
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
                    'Mesai & UBGT',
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
                    'Yan Hak / Kesinti',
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
                'AKILLI FİNANS ÖNERİSİ  •  ${item.category}',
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
                      'Sonraki (${idx + 1}/${insights.length}) →',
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
                      'Canlı Mesai Hakediş Kronometresi',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      masked
                          ? 'Saatlik birim ücret gizlendi • Katsayı: ${controller.liveMultiplier}x'
                          : 'Birim saat: ${formatTL(hourlyRate)} × ${controller.liveMultiplier.toStringAsFixed(2)} = ${formatTL(hourlyRate * controller.liveMultiplier)}/saat',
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
                (1.25, '1.25x Fazla Süre'),
                (1.50, '1.50x Standart'),
                (2.00, '2.00x Tatil / UBGT'),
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
                        ? 'Sayacı Duraklat'
                        : 'Mesai Kaydını Başlat',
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
                            '+${savedHours.toStringAsFixed(2)} saat mesai puantaj hesabına işlendi.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Hesaba İşle',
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

  Widget _buildSavingsPlanAndLeaveRow(
    AppThemePreset theme,
    MonthlySummary summary,
    ({int annualUsed, int sickUsed}) leaveStats,
    bool masked,
  ) {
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
                  'BİRİKİM HEDEFİ',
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
                      ? 'İlerleme: %${(progress * 100).toStringAsFixed(0)}'
                      : (monthsToTarget > 0
                          ? '%${(progress * 100).toStringAsFixed(0)} • ~${monthsToTarget.toStringAsFixed(1)} ayda tamamlanır'
                          : 'Ek mesai ile birikim takibi'),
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
                  'YILLIK İZİN HAKKI',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: theme.textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$remainingLeave / $totalLeave Gün',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '2027 köprü izin takvimi →',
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
                  ? 'Yasal sınır aşıldı'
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
              subtitle: masked
                  ? 'Kümülatif Matrah Gizli'
                  : 'Matrah: ${formatTL(cumulativeBase, decimals: 0)}',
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
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          _operationTile(
            theme: theme,
            icon: Icons.verified_outlined,
            title: 'Bordro & Maaş Fark Denetimi',
            subtitle:
                'Bankaya yatan maaş ile puantaj hakedişinizi karşılaştırın',
            onTap: onOpenAuditor,
          ),
          Divider(height: 14, color: theme.cardBorder),
          _operationTile(
            theme: theme,
            icon: Icons.calendar_month_outlined,
            title: 'Vardiya Planı & Puantaj Girişi',
            subtitle: 'Aylık vardiya döngüsü ve resmi tatil çalışmaları',
            onTap: onOpenCalendar,
          ),
          Divider(height: 14, color: theme.cardBorder),
          _operationTile(
            theme: theme,
            icon: Icons.description_outlined,
            title: 'Resmi PDF / Excel Puantaj & Hesap Ekstresi',
            subtitle: 'İK imzalı puantaj cetveli ve aylık finansal özet kartı',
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
              'REKLAM',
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
                'Kuzey Studio PRO ile tüm reklamları kapatın ve Excel çıktısını açın.',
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
                'Kurumsal Görünüm Seçimi',
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: activeTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kuzey Studio tarafından optimize edilmiş 3 seçkin bankacılık ve vardiya arayüzü:',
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
