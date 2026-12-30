import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/work_models.dart';
import '../services/monetization_service.dart';
import '../services/payroll_engine_2027.dart';
import '../services/smart_advisor_service.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/onboarding_sheet.dart';
import '../widgets/photo_roster_ocr_sheet.dart';
import '../widgets/quick_customize_sheet.dart';
import '../widgets/shift_swap_sheet.dart';
import '../widgets/widget_center_sheet.dart';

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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideBento = constraints.maxWidth >= 760;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1060),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              children: [
                StaggeredReveal(
                  index: 0,
                  child: _buildUnifiedTopControlBar(
                      context, theme, monthTitle),
                ),
                if (controller.shouldShowFlashDiscount) ...[
                  const SizedBox(height: 10),
                  StaggeredReveal(
                    index: 1,
                    child: _buildFlashDiscountCampaignBanner(context, theme),
                  ),
                ] else if (!settings.hasCompletedOnboarding) ...[
                  const SizedBox(height: 10),
                  StaggeredReveal(
                    index: 1,
                    child: _buildQuickSetupBanner(context, theme),
                  ),
                ],
                const SizedBox(height: 12),
                // GLOBAL BENTO SATIR 1: 3B Metalik Kart + Canlı Kasa Kronometresi Yan Yana (Geniş Ekranda)
                if (isWideBento) ...[
                  StaggeredReveal(
                    index: 1,
                    child: _buildGlobalGlanceStatusStrip(context, theme),
                  ),
                  const SizedBox(height: 14),
                  StaggeredReveal(
                    index: 2,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: controller.settings.isWidgetEnabled('chronometer') ? 6 : 11,
                          child: Column(
                            children: [
                              _build3DMetallicPayrollCard(
                                context,
                                theme: theme,
                                netTotal: netPlusLive,
                                summary: summary,
                                usdEquivalent: usdEquivalent,
                                goldEquivalent: goldEquivalent,
                                masked: masked,
                              ),
                              if (controller.settings.isWidgetEnabled('payday_bar')) ...[
                                const SizedBox(height: 14),
                                _buildPaydayVelocityAndQuickActionsCard(
                                    context, theme, masked),
                              ],
                            ],
                          ),
                        ),
                        if (controller.settings.isWidgetEnabled('chronometer')) ...[
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 5,
                            child: _buildLiveChronometerCard(
                                context, theme, masked),
                          ),
                        ],
                      ],
                    ),
                  ),
                ] else ...[
                  // DİKEY TELEFON AKIŞI: Önce Banka Kartı (net maaş odak), ardından Bugün Çalışıyorsun + 2x2 Hızlı İşlemler
                  StaggeredReveal(
                    index: 2,
                    child: _build3DMetallicPayrollCard(
                      context,
                      theme: theme,
                      netTotal: netPlusLive,
                      summary: summary,
                      usdEquivalent: usdEquivalent,
                      goldEquivalent: goldEquivalent,
                      masked: masked,
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredReveal(
                    index: 3,
                    child: _buildGlobalGlanceStatusStrip(context, theme),
                  ),
                  if (controller.settings.isWidgetEnabled('payday_bar')) ...[
                    const SizedBox(height: 12),
                    StaggeredReveal(
                      index: 3,
                      child: _buildPaydayVelocityAndQuickActionsCard(
                          context, theme, masked),
                    ),
                  ],
                  if (controller.settings.isWidgetEnabled('chronometer')) ...[
                    const SizedBox(height: 12),
                    StaggeredReveal(
                      index: 4,
                      child: _buildLiveChronometerCard(context, theme, masked),
                    ),
                  ],
                ],
                if (controller.settings.isWidgetEnabled('week_strip')) ...[
                  const SizedBox(height: 14),
                  StaggeredReveal(
                    index: 4,
                    child: _buildMini7DayShiftStripWidget(context, theme),
                  ),
                ],
                if (controller.settings.isWidgetEnabled('gauges')) ...[
                  const SizedBox(height: 14),
                  // GLOBAL BENTO SATIR 2: 4'lü Modüler Bento Widget Izgarası (Copilot Money / Apple Wallet Stili)
                  StaggeredReveal(
                    index: 5,
                    child: isWideBento
                        ? Row(
                            children: [
                              Expanded(
                                child: _buildOvertimeLimitGaugeTile(
                                    theme, annualOvertime),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildTaxBracketGaugeTile(
                                  theme,
                                  currentTaxMonth.bracketPercent,
                                  currentTaxMonth.cumulativeTaxBase,
                                  masked,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildSavingsGoalTile(
                                    theme, summary, masked),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildLeaveAndLiveAlarmTile(
                                    context, theme, leaveStats),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildOvertimeLimitGaugeTile(
                                        theme, annualOvertime),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildTaxBracketGaugeTile(
                                      theme,
                                      currentTaxMonth.bracketPercent,
                                      currentTaxMonth.cumulativeTaxBase,
                                      masked,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildSavingsGoalTile(
                                        theme, summary, masked),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildLeaveAndLiveAlarmTile(
                                        context, theme, leaveStats),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
                if (controller.settings.isWidgetEnabled('advisor') ||
                    controller.settings.isWidgetEnabled('operations')) ...[
                  const SizedBox(height: 14),
                  // GLOBAL BENTO SATIR 3: Akıllı Finans Asistanı + Hızlı İşlemler & Viral Paylaşım
                  StaggeredReveal(
                    index: 6,
                    child: isWideBento
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (insights.isNotEmpty &&
                                  controller.settings.isWidgetEnabled('advisor'))
                                Expanded(
                                  flex: 5,
                                  child: Column(
                                    children: [
                                      _buildSmartAdvisorCard(theme, insights),
                                      if (controller.settings
                                          .isWidgetEnabled('operations')) ...[
                                        const SizedBox(height: 12),
                                        _buildViralReferralAndFamilyShareCard(
                                            context, theme),
                                      ],
                                    ],
                                  ),
                                ),
                              if (insights.isNotEmpty &&
                                  controller.settings.isWidgetEnabled('advisor') &&
                                  controller.settings.isWidgetEnabled('operations'))
                                const SizedBox(width: 14),
                              if (controller.settings
                                  .isWidgetEnabled('operations'))
                                Expanded(
                                  flex: 5,
                                  child: _buildBankingOperationsList(
                                      context, theme),
                                ),
                            ],
                          )
                        : Column(
                            children: [
                              if (insights.isNotEmpty &&
                                  controller.settings
                                      .isWidgetEnabled('advisor')) ...[
                                _buildSmartAdvisorCard(theme, insights),
                                const SizedBox(height: 12),
                              ],
                              if (controller.settings
                                  .isWidgetEnabled('operations')) ...[
                                _buildViralReferralAndFamilyShareCard(
                                    context, theme),
                                const SizedBox(height: 12),
                                _buildBankingOperationsList(context, theme),
                              ],
                            ],
                          ),
                  ),
                ],
                if (!controller.settings.isWidgetEnabled('chronometer') ||
                    !controller.settings.isWidgetEnabled('gauges')) ...[
                  const SizedBox(height: 12),
                  _buildCollapsibleExtraToolsDrawer(
                    context: context,
                    theme: theme,
                    masked: masked,
                    annualOvertime: annualOvertime,
                    taxBracketPercent: currentTaxMonth.bracketPercent,
                    cumulativeTaxBase: currentTaxMonth.cumulativeTaxBase,
                    summary: summary,
                    leaveStats: leaveStats,
                  ),
                ],
                if (!settings.isAdFree &&
                    !controller.sponsoredCardDismissed) ...[
                  const SizedBox(height: 14),
                  _buildMinimalSponsoredStrip(theme),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// Dikey telefonda ekran kalabalığını önleyen, tek dokunuşla açılır "Canlı Kronometre & Yasal Sınırlar" çekmecesi
  Widget _buildCollapsibleExtraToolsDrawer({
    required BuildContext context,
    required AppThemePreset theme,
    required bool masked,
    required double annualOvertime,
    required int taxBracketPercent,
    required double cumulativeTaxBase,
    required MonthlySummary summary,
    required ({int annualUsed, int sickUsed}) leaveStats,
  }) {
    final t = controller.trEn;
    final showChronoInside =
        !controller.settings.isWidgetEnabled('chronometer');
    final showGaugesInside = !controller.settings.isWidgetEnabled('gauges');

    bool open = controller.isClockRunning;
    return StatefulBuilder(
      builder: (ctx, setLocal) {
        return Column(
          children: [
            StyledCard(
              theme: theme,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () {
                HapticFeedback.selectionClick();
                setLocal(() => open = !open);
              },
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      controller.isClockRunning
                          ? Icons.timer_rounded
                          : Icons.analytics_outlined,
                      size: 18,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t(
                            'Canlı Mesai Sayacı & Yasal Sınırlar',
                            'Live Overtime Timer & Legal Gauges',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                        Text(
                          t(
                            '270s sınır: ${annualOvertime.toStringAsFixed(0)}s • Vergi: %$taxBracketPercent • Kalan izin: ${(controller.settings.annualLeaveEntitlement - leaveStats.annualUsed).clamp(0, 99)}g',
                            '270h cap: ${annualOvertime.toStringAsFixed(0)}h • Tax: $taxBracketPercent%',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    open
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: theme.primary,
                  ),
                ],
              ),
            ),
            if (open) ...[
              if (showChronoInside) ...[
                const SizedBox(height: 12),
                _buildLiveChronometerCard(context, theme, masked),
              ],
              if (showGaugesInside) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child:
                          _buildOvertimeLimitGaugeTile(theme, annualOvertime),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTaxBracketGaugeTile(
                        theme,
                        taxBracketPercent,
                        cumulativeTaxBase,
                        masked,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildSavingsGoalTile(theme, summary, masked),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildLeaveAndLiveAlarmTile(
                          context, theme, leaveStats),
                    ),
                  ],
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  /// Ferah ve sadeleştirilmiş Üst Kontrol Barı (dikey telefonda tek satırda temiz görünüm)
  Widget _buildUnifiedTopControlBar(
    BuildContext context,
    AppThemePreset theme,
    String monthTitle,
  ) {
    final market = controller.market;
    final workplaces = controller.settings.workplaces;
    final activeId = controller.settings.activeWorkplaceId;
    final isPro = controller.settings.hasActivePro;
    final t = controller.trEn;

    return Column(
      children: [
        Row(
          children: [
            // Ay Seçici Kapsülü (360-390px mobil ekranlarda taşmaz)
            Flexible(
              child: Container(
                decoration: BoxDecoration(
                  color: theme.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: theme.cardBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 30, minHeight: 34),
                      icon: const Icon(Icons.chevron_left_rounded, size: 19),
                      onPressed: () {
                        controller.registerUserAction();
                        controller.setSelectedMonth(
                          controller.selectedYear,
                          controller.selectedMonth - 1,
                        );
                      },
                    ),
                    Flexible(
                      child: Text(
                        monthTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 30, minHeight: 34),
                      icon: const Icon(Icons.chevron_right_rounded, size: 19),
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
            ),
            const SizedBox(width: 6),
            OutlinedButton.icon(
              onPressed: () => showWidgetCenterSheet(context, controller),
              icon: Icon(Icons.widgets_outlined,
                  size: 14, color: theme.primary),
              label: Text(
                t('Widget', 'Widgets'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.textPrimary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: theme.surface.withValues(alpha: 0.92),
                side: BorderSide(color: theme.cardBorder),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
              ),
            ),
            const SizedBox(width: 6),
            if (!isPro)
              FilledButton.icon(
                onPressed: onOpenPaywall,
                icon: const Icon(Icons.workspace_premium_rounded, size: 14),
                label: const Text(
                  'PRO',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.secondary,
                  foregroundColor: Colors.white,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 6.5),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.primary),
                ),
                child: Text(
                  'PRO',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                    color: theme.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        // İnce canlı piyasa bilgisi şeridi (dokununca günceller)
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: controller.isSyncingLive
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  controller.refreshLiveInternetData();
                },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: theme.surface.withValues(alpha: 0.85),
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
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'USD ${market.usdTry.toStringAsFixed(2)}₺  •  EUR ${market.eurTry.toStringAsFixed(2)}₺  •  ${t("ALTIN", "GOLD")} ${market.gramGoldTry.toStringAsFixed(0)}₺',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: theme.textSecondary,
                    ),
                  ),
                ),
                Icon(Icons.sync_rounded, size: 14, color: theme.primary),
              ],
            ),
          ),
        ),
        if (workplaces.length > 1) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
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
                                : theme.surface.withValues(alpha: 0.85),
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.add_circle_outline_rounded,
                              size: 13, color: theme.primary),
                          const SizedBox(width: 5),
                          Text(
                            t('İş Yeri Ekle', 'Add Job'),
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
          ),
        ],
      ],
    );
  }

  /// Revolut Metal / Apple Card 3B Eğimli & Fırçalanmış Çipli Ana Maaş Kartı
  Widget _build3DMetallicPayrollCard(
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

    return Metallic3DHeroCard(
      gradientColors: theme.heroGradient,
      borderColor: theme.primary.withValues(alpha: 0.42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MetallicBankChipIcon(),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${controller.settings.occupation.label.toUpperCase()} • ${controller.settings.activeWorkplace.name.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.84),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () => showQuickCustomizeSheet(context, controller),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10E898).withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: const Color(0xFF10E898).withValues(alpha: 0.50)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_circle_outline_rounded,
                          size: 12.5, color: Color(0xFF6EE7B7)),
                      const SizedBox(width: 4),
                      Text(
                        t('Düzenle / Kalem', 'Edit / +Item'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Dönem Sonu Tahmini Net Hakediş',
                          'Projected Net Period Payout'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    RollingCurrencyText(
                      value: netTotal,
                      masked: masked,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 33,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      t('30G İvme', '30d Velocity'),
                      style: TextStyle(
                        color: const Color(0xFF10E898).withValues(alpha: 0.9),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    EarningsSparklineChart(
                      points: sparkPoints,
                      height: 44,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasMultiJobs) ...[
            const SizedBox(height: 4),
            Text(
              '${t("Konsolide Toplam", "Consolidated Total")}: ${formatTL(combinedAll, masked: masked)}',
              style: const TextStyle(
                color: Color(0xFF6EE7B7),
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _miniAssetBadge(
                label: masked
                    ? 'USD ••••'
                    : '\$${usdEquivalent.toStringAsFixed(0)} USD',
              ),
              _miniAssetBadge(
                label: masked
                    ? '${t("ALTIN", "GOLD")} •••'
                    : '${goldEquivalent.toStringAsFixed(1)} gr ${t("Altın", "Gold")}',
              ),
              _miniAssetBadge(
                label:
                    '+${summary.overtimeHours.toStringAsFixed(1)} ${t("Saat Mesai", "h Overtime")}${summary.breakDeductedHours > 0 ? " (-${summary.breakDeductedHours.toStringAsFixed(1)}s Mola)" : ""}',
              ),
              if (controller.settings.customItems.isNotEmpty)
                _miniAssetBadge(
                  label:
                      '${controller.settings.customItems.length} ${t("Özel Kalem", "Custom Items")}',
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ledgerColumn(
                    t('Ana Maaş', 'Base Pay'),
                    formatTL(summary.baseEarnings, decimals: 0, masked: masked),
                  ),
                ),
                Container(
                  width: 1,
                  height: 26,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
                Expanded(
                  child: _ledgerColumn(
                    t('Mesai & UBGT', 'Overtime & Hol.'),
                    '+${formatTL(summary.totalExtraEarnings, decimals: 0, masked: masked)}',
                    highlight: const Color(0xFF10E898),
                  ),
                ),
                Container(
                  width: 1,
                  height: 26,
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

  Widget _buildOvertimeLimitGaugeTile(
      AppThemePreset theme, double annualOvertime) {
    final t = controller.trEn;
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(14),
      child: AnimatedRadialGauge(
        ratio: annualOvertime / PayrollEngine2027.legalAnnualOvertimeLimit,
        title: t('4857 Yıllık 270s Sınırı', 'Annual 270h Legal Cap'),
        centerValue: '${annualOvertime.toStringAsFixed(0)}s',
        subtitle: annualOvertime >= 270
            ? t('Yasal sınır aşıldı', 'Cap exceeded')
            : '${t("Kalan", "Left")}: ${(270 - annualOvertime).toStringAsFixed(0)}s',
        startColor: theme.primary,
        endColor: theme.danger,
        theme: theme,
      ),
    );
  }

  Widget _buildTaxBracketGaugeTile(
    AppThemePreset theme,
    int taxBracketPercent,
    double cumulativeBase,
    bool masked,
  ) {
    final t = controller.trEn;
    return StyledCard(
      theme: theme,
      onTap: onOpenAuditor,
      padding: const EdgeInsets.all(14),
      child: AnimatedRadialGauge(
        ratio: ((taxBracketPercent - 15) / 25.0).clamp(0.15, 1.0),
        title: t('2027 Vergi Dilimi', '2027 Tax Bracket'),
        centerValue: '%$taxBracketPercent',
        subtitle: masked
            ? t('Matrah Gizli', 'Base Masked')
            : '${t("Matrah", "Base")}: ${formatTL(cumulativeBase, decimals: 0)}',
        startColor: theme.primary,
        endColor: theme.secondary,
        theme: theme,
      ),
    );
  }

  Widget _buildSavingsGoalTile(
    AppThemePreset theme,
    MonthlySummary summary,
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

    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(15),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 118),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up_rounded,
                    size: 16, color: theme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t('BİRİKİM HEDEFİ', 'SAVINGS GOAL'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: theme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              controller.settings.goalTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: theme.textPrimary,
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: theme.surfaceAlt,
                color: theme.primary,
              ),
            ),
            Text(
              masked
                  ? '${t("İlerleme", "Progress")}: %${(progress * 100).toStringAsFixed(0)}'
                  : (monthsToTarget > 0
                      ? '%${(progress * 100).toStringAsFixed(0)} • ~${monthsToTarget.toStringAsFixed(1)} ${t("ay kaldı", "mo left")}'
                      : t('Mesai birikim hedefi', 'Overtime goal')),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: theme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveAndLiveAlarmTile(
    BuildContext context,
    AppThemePreset theme,
    ({int annualUsed, int sickUsed}) leaveStats,
  ) {
    final t = controller.trEn;
    final totalLeave = controller.settings.annualLeaveEntitlement;
    final remainingLeave = (totalLeave - leaveStats.annualUsed).clamp(0, 99);

    return StyledCard(
      theme: theme,
      onTap: onOpenCalendar,
      padding: const EdgeInsets.all(15),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 118),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.beach_access_outlined,
                    size: 16, color: theme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t('YILLIK İZİN HAKKI', 'ANNUAL LEAVE'),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: theme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              '$remainingLeave / $totalLeave ${t("Gün", "Days")}',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: theme.textPrimary,
              ),
            ),
            Text(
              leaveStats.sickUsed > 0
                  ? '${t("Raporlu", "Sick")}: ${leaveStats.sickUsed} ${t("gün", "d")}'
                  : t('Takvimden izin işaretle →', 'Mark leave in calendar →'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: theme.primary,
              ),
            ),
          ],
        ),
      ),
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
                  t('Kendi Maaş & Vardiya Hesabınızı Kurun (20 sn)',
                      'Configure Your Salary & Shift Vault (20s)'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: theme.textPrimary,
                  ),
                ),
                Text(
                  t('2027 asgari ücret veya sözleşme maaşınızı tek dokunuşla tanımlayın.',
                      'Set your net salary, cutoff day, and 90-day shift cycle.'),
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

  Widget _buildPaydayVelocityAndQuickActionsCard(
    BuildContext context,
    AppThemePreset theme,
    bool masked,
  ) {
    final t = controller.trEn;
    final velocity = controller.paydayVelocityInfo;

    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(15),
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
                      ? t('Bugün Maaş Hesap Kesim Günü',
                          'Today is Payday Cutoff')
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
                '${t("Hak Edilen", "Accrued")}: ${formatTL(velocity.accruedSoFar, decimals: 0, masked: masked)}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: theme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: velocity.periodProgress,
              minHeight: 6,
              backgroundColor: theme.surfaceAlt,
              color: theme.primary,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _quickActionPill(
                  theme: theme,
                  label: t('+ Kalem / Düzenle', '+ Custom Item'),
                  color: theme.accent,
                  onTap: () => showQuickCustomizeSheet(context, controller),
                ),
                _quickActionPill(
                  theme: theme,
                  label: t('+1s Mesai', '+1h OT'),
                  color: theme.primary,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    controller.quickAddOvertimeToActiveDay(1.0);
                  },
                ),
                _quickActionPill(
                  theme: theme,
                  label: t('+2s Mesai', '+2h OT'),
                  color: theme.primary,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    controller.quickAddOvertimeToActiveDay(2.0);
                  },
                ),
                _quickActionPill(
                  theme: theme,
                  label: t('Fotoğraftan Çizelge', 'Scan Roster'),
                  color: theme.secondary,
                  onTap: () => showPhotoRosterOcrSheet(context, controller),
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
      padding: const EdgeInsets.only(right: 7),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.38)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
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
                'Ay ortasında aldığınız maaş avansı dönem sonu net bakiyenizden düşülür. (Mevcut: ${formatTL(controller.settings.monthlyDeductions, decimals: 0)})',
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
              child: Text(t('Sıfırla', 'Reset'),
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

  /// 2. Görsel (My Work Shift Planner) birebir uyarlaması:
  /// Ferah "Bugün Çalışıyorsun" (canlı bitiş geri sayımı + 3 sütun ince çizgi) + 2×2 tam oval beyaz kapsül "Hızlı İşlemler"
  Widget _buildGlobalGlanceStatusStrip(
      BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    final glance = controller.shiftGlanceSummary;
    final dailyEst = controller.settings.workMode == WorkMode.dailyWage
        ? controller.settings.dailyWage
        : controller.settings.baseNetSalary / 30.0;
    final masked = controller.settings.hideBalances;

    // Canlı "Bitişe Kalan" tahmini geri sayım
    final now = DateTime.now();
    int endHour = 16;
    if (glance.todayShift == ShiftType.evening) endHour = 24;
    if (glance.todayShift == ShiftType.night) endHour = 8;
    final minsLeft = ((endHour * 60) - (now.hour * 60 + now.minute));
    final safeMins = minsLeft > 0 ? minsLeft : (minsLeft + 24 * 60);
    final remH = (safeMins ~/ 60).toString().padLeft(2, '0');
    final remM = (safeMins % 60).toString().padLeft(2, '0');

    Widget quickPillBtn({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: theme.isDark ? theme.surface : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: theme.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A)
                    .withValues(alpha: theme.isDark ? 0.30 : 0.065),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17.5, color: theme.primary),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;

        final workingTodayCard = StyledCard(
          theme: theme,
          onTap: onOpenCalendar,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          glance.todayShift.isWorkingDay
                              ? t('Bugün Çalışıyorsun', 'Working Today')
                              : t('Bugün Dinlenme Günü', 'Day Off Today'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                            color: theme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          glance.todayShift.isWorkingDay
                              ? '${t("Vardiya saati", "Schedule")}: ${glance.todayShift.hoursRange}'
                              : '${glance.greeting} • ${t("İyi dinlenmeler", "Enjoy your rest")}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        glance.todayShift.isWorkingDay
                            ? t('BİTİŞE KALAN', 'ENDS IN')
                            : t('SIRADAKİ', 'NEXT UP'),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: theme.textSecondary,
                        ),
                      ),
                      Container(
                        width: 66,
                        height: 1,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: theme.cardBorder,
                      ),
                      Text(
                        glance.todayShift.isWorkingDay
                            ? '${remH}s ${remM}dk'
                            : glance.nextShiftText,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: theme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(glance.todayShift.icon,
                      size: 23, color: glance.todayShift.badgeColor),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      '${glance.todayShift.label} ${glance.todayShift.isWorkingDay ? t("Vardiyası", "Shift") : ""}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${t("İzin", "Off")}: ${glance.nextOffText}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('İŞ YERİ', 'WORKPLACE'),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: theme.textSecondary,
                          ),
                        ),
                        Container(
                          height: 1,
                          margin: const EdgeInsets.only(top: 4, bottom: 6, right: 10),
                          color: theme.cardBorder,
                        ),
                        Text(
                          controller.settings.activeWorkplace.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('SÜRE', 'LENGTH'),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: theme.textSecondary,
                          ),
                        ),
                        Container(
                          height: 1,
                          margin: const EdgeInsets.only(top: 4, bottom: 6, right: 10),
                          color: theme.cardBorder,
                        ),
                        Text(
                          glance.todayShift == ShiftType.watch24
                              ? '24.0s'
                              : (glance.todayShift.isWorkingDay
                                  ? '7.5s'
                                  : '0s'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: theme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('TAHMİNİ KAZANÇ', 'ESTIMATED PAY'),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: theme.textSecondary,
                          ),
                        ),
                        Container(
                          height: 1,
                          margin: const EdgeInsets.only(top: 4, bottom: 6),
                          color: theme.cardBorder,
                        ),
                        Text(
                          formatTL(dailyEst, decimals: 0, masked: masked),
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: theme.textPrimary,
                          ),
                        ),
                        Text(
                          'TL / ${t("Gün", "Day")}',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        final quickActionsCard = Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: theme.isDark
                ? theme.surface.withValues(alpha: 0.80)
                : const Color(0xFFF3F7FE),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: theme.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE0EBF9),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('Hızlı İşlemler', 'Quick Actions'),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                t('Planlayıcın için tek dokunuşlu kısayollar',
                    'Fast controls for your planner.'),
                style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
              ),
              Divider(height: 20, color: theme.cardBorder),
              Row(
                children: [
                  Expanded(
                    child: quickPillBtn(
                      icon: Icons.add_rounded,
                      label: t('+2s Mesai Ekle', 'Add Shift'),
                      onTap: () =>
                          controller.quickAddOvertimeToActiveDay(2.0),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: quickPillBtn(
                      icon: Icons.document_scanner_outlined,
                      label: t('Fotoğraftan Tara', 'Scan Photo'),
                      onTap: () => showPhotoRosterOcrSheet(context, controller),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: quickPillBtn(
                      icon: Icons.swap_horiz_rounded,
                      label: t('Vardiya Takası', 'Rotation / Swap'),
                      onTap: () => showShiftSwapSheet(context, controller),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: quickPillBtn(
                      icon: Icons.credit_card_outlined,
                      label: t('Maaş & Kalem', 'Pay Setup'),
                      onTap: () => showQuickCustomizeSheet(context, controller),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: workingTodayCard),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: quickActionsCard),
            ],
          );
        }
        return Column(
          children: [
            workingTodayCard,
            const SizedBox(height: 12),
            quickActionsCard,
          ],
        );
      },
    );
  }

  Widget _buildViralReferralAndFamilyShareCard(
      BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    final monthName =
        PayrollEngine2027.turkishMonths[controller.selectedMonth - 1];

    Widget shareAction({
      required IconData icon,
      required Color col,
      required String title,
      required String sub,
      required VoidCallback onTap,
    }) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: col.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: col),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: theme.textPrimary,
                        ),
                      ),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 10, color: theme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          shareAction(
            icon: Icons.ios_share_rounded,
            col: theme.primary,
            title: t('Vardiya Paylaş', 'Share Roster'),
            sub: t('WhatsApp çizelge', 'Formatted text'),
            onTap: () {
              HapticFeedback.selectionClick();
              final rosterTxt = controller.buildFamilyScheduleShareText();
              Clipboard.setData(ClipboardData(text: rosterTxt));
              SharePlus.instance.share(ShareParams(text: rosterTxt));
              controller.dispatchRealNotification(
                title: t('Vardiya Planı Hazır', 'Roster Ready'),
                body: t('Düzenli çizelge kopyalandı ve paylaşıma açıldı.',
                    'Formatted roster copied and ready to share.'),
              );
            },
          ),
          Container(width: 1, height: 32, color: theme.cardBorder),
          const SizedBox(width: 4),
          shareAction(
            icon: Icons.event_available_rounded,
            col: const Color(0xFF059669),
            title: t('Takvime Aktar', 'Calendar .ICS'),
            sub: t('Google / Apple', 'Sync .ics file'),
            onTap: () async {
              HapticFeedback.selectionClick();
              final ok = controller.downloadMonthIcsFile();
              if (!ok) {
                final ics = controller.exportMonthIcsForCalendar();
                final bytes = Uint8List.fromList(utf8.encode(ics));
                await SharePlus.instance.share(
                  ShareParams(
                    files: [
                      XFile.fromData(
                        bytes,
                        mimeType: 'text/calendar',
                        name:
                            'Vardiya_${monthName}_${controller.selectedYear}.ics',
                      ),
                    ],
                    text: '$monthName ${controller.selectedYear} Vardiya (.ics)',
                  ),
                );
              }
              controller.dispatchRealNotification(
                title: t('Takvim Dosyası (.ICS) İndirildi',
                    'Calendar .ICS Exported'),
                body: t(
                  'Google veya Apple Takvim\'de açarak tüm vardiyaları tek tıkla ekleyin.',
                  'Open in Google or Apple Calendar to sync your shifts.',
                ),
              );
            },
          ),
          Container(width: 1, height: 32, color: theme.cardBorder),
          const SizedBox(width: 4),
          shareAction(
            icon: Icons.group_add_outlined,
            col: theme.secondary,
            title: t('Ekibe Öner', 'Invite Team'),
            sub: t('Mağaza linki', 'Copy app link'),
            onTap: () {
              HapticFeedback.mediumImpact();
              final inviteTxt = t(
                'Vardiya, fazla mesai ve 2027 vergi hesabımı Mesai & Maaş 2027 ile takip ediyorum: ${AppController.storeDownloadUrl}',
                'Track your shifts, overtime, and net payroll with Shift & Pay Vault 2027: ${AppController.storeDownloadUrl}',
              );
              Clipboard.setData(ClipboardData(text: inviteTxt));
              SharePlus.instance.share(ShareParams(text: inviteTxt));
            },
          ),
        ],
      ),
    );
  }

  Widget _miniAssetBadge({required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded,
                  size: 17, color: theme.secondary),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${t("AKILLI FİNANS ÖNERİSİ", "SMART ADVISOR")}  •  ${item.category}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: theme.secondary,
                  ),
                ),
              ),
              if (insights.length > 1)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => controller.nextSmartInsight(insights.length),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Text(
                      '${idx + 1}/${insights.length} →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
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
              height: 1.38,
              color: theme.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (item.quickActionId != null &&
                  item.quickActionLabel != null)
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    controller.executeAdvisorQuickAction(item.quickActionId!);
                  },
                  icon: Icon(Icons.auto_fix_high_rounded,
                      size: 14, color: theme.primary),
                  label: Text(
                    item.quickActionLabel!,
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
              InkWell(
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
            ],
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
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.timer_outlined,
                    color: theme.primary, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Canlı Mesai Kronometresi',
                          'Live Overtime Vault Timer'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      masked
                          ? t('Birim ücret gizli • Kalıcı disk korumalı',
                              'Rate masked • Crash-safe persisted')
                          : '${formatTL(hourlyRate * controller.liveMultiplier)}/${t("saat", "h")} • ${t("Kapatılsa da sıfırlanmaz", "Persists on close")}',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final (mult, label) in [
                (1.25, t('1.25x Esnek', '1.25x Flex')),
                (1.50, t('1.50x Mesai', '1.50x OT')),
                (2.00, t('2.00x Tatil', '2.00x Hol.')),
              ])
                InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => controller.setLiveMultiplier(mult),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: controller.liveMultiplier == mult
                          ? theme.primary.withValues(alpha: 0.17)
                          : theme.surfaceAlt,
                      borderRadius: BorderRadius.circular(9),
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
          const SizedBox(height: 16),
          LiquidPulseClockRing(
            isRunning: controller.isClockRunning,
            elapsedSeconds: controller.liveElapsedSeconds,
            liveEarned: controller.liveEarnedAmount,
            masked: masked,
            activeLabel: t('CANLI AKIYOR', 'ACCRUING'),
            idleLabel: t('DOKUN & BAŞLAT', 'TAP TO START'),
            theme: theme,
            onToggle: () {
              HapticFeedback.mediumImpact();
              controller.toggleLiveClock();
            },
          ),
          const SizedBox(height: 16),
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
                        ? t('Duraklat', 'Pause')
                        : t('Sayacı Başlat', 'Start Timer'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (controller.liveElapsedSeconds > 0) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.heavyImpact();
                      final target = DateTime(
                        controller.selectedYear,
                        controller.selectedMonth,
                        DateTime.now().day.clamp(1, 28),
                      );
                      controller.finishAndSaveLiveClockToSelectedDate(target);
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

  Widget _buildMini7DayShiftStripWidget(
      BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    final daysInMonth =
        DateTime(controller.selectedYear, controller.selectedMonth + 1, 0).day;
    final startDay = DateTime.now().day.clamp(1, (daysInMonth - 6).clamp(1, 25));
    final dayNames = controller.isEnglish
        ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        : ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    final masked = controller.settings.hideBalances;
    final summary = controller.currentSummary;
    final weeklyEstPay = summary.netTakeHome / 4.2;

    int weekShiftCount = 0;
    double weekHours = 0;
    for (int i = 0; i < 7; i++) {
      final dNum = (startDay + i).clamp(1, daysInMonth);
      final d = DateTime(controller.selectedYear, controller.selectedMonth, dNum);
      final e = controller.entryForDate(d);
      final eff = e.shift != ShiftType.none
          ? e.shift
          : (d.weekday >= DateTime.saturday ? ShiftType.off : ShiftType.morning);
      if (eff.isWorkingDay) {
        weekShiftCount++;
        weekHours += (eff == ShiftType.watch24 ? 24.0 : 7.5) + e.overtimeHours;
      } else {
        weekHours += e.overtimeHours;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.isDark
            ? theme.surface.withValues(alpha: 0.80)
            : const Color(0xFFF2F8F4),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: theme.isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFDCECE2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('Bu Hafta', 'This Week'),
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      t('Haftalık vardiya, saat ve kazanç özetin',
                          'Your current weekly overview.'),
                      style:
                          TextStyle(fontSize: 11.5, color: theme.textSecondary),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => showPhotoRosterOcrSheet(context, controller),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: theme.isDark ? theme.surfaceAlt : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.document_scanner_outlined,
                          size: 14, color: theme.primary),
                      const SizedBox(width: 5),
                      Text(
                        t('Fotoğraftan Oku', 'Photo OCR'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: theme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 2. Görsel ("This Week": SHIFTS | HOURS | ESTIMATED PAY) 3 sütun
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('VARDİYA', 'SHIFTS'),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$weekShiftCount ${t("Gün", "Days")}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: theme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t('SAAT', 'HOURS'),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${weekHours.toStringAsFixed(1)}s',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: theme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      t('TAHMİNİ KAZANÇ', 'ESTIMATED PAY'),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatTL(weeklyEstPay, decimals: 0, masked: masked),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: theme.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final dNum = (startDay + i).clamp(1, daysInMonth);
                      final d = DateTime(
                          controller.selectedYear, controller.selectedMonth, dNum);
                      final e = controller.entryForDate(d);
                      final effectiveShift = e.shift != ShiftType.none
                          ? e.shift
                          : (d.weekday >= DateTime.saturday
                              ? ShiftType.off
                              : ShiftType.morning);
                      final col = effectiveShift.badgeColor;
                      final isToday = dNum == DateTime.now().day;
                      return GestureDetector(
                        onTap: onOpenCalendar,
                        child: Container(
                          margin: EdgeInsets.only(right: i == 6 ? 0 : 6),
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 3),
                          decoration: BoxDecoration(
                            color: col.withValues(
                                alpha: theme.isDark ? 0.18 : 0.11),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isToday
                                  ? theme.primary
                                  : col.withValues(alpha: 0.48),
                              width: isToday ? 1.6 : 1.0,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                dayNames[d.weekday - 1],
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: theme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$dNum',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: theme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 3, vertical: 2),
                                decoration: BoxDecoration(
                                  color: col,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    effectiveShift == ShiftType.off
                                        ? t('İzin', 'Off')
                                        : (effectiveShift == ShiftType.watch24
                                            ? t('Nöbet', '24h')
                                            : effectiveShift.label),
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBankingOperationsList(
      BuildContext context, AppThemePreset theme) {
    final t = controller.trEn;
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        children: [
          _operationTile(
            theme: theme,
            icon: Icons.edit_note_rounded,
            title: t('Hızlı Maaş, Meslek & Özel Kalem Ekle',
                'Quick Salary, Sector & Custom Items'),
            subtitle: t(
                'Yemek, yol, ikramiye, sendika, BES %3 ve otomatik mola düşümü',
                'Add meal, transit, bonus, union fees, 3% BES, and auto-break'),
            onTap: () => showQuickCustomizeSheet(context, controller),
          ),
          Divider(height: 14, color: theme.cardBorder),
          _operationTile(
            theme: theme,
            icon: Icons.document_scanner_outlined,
            title: t('Fotoğraftan Vardiya Çizelgesi Okuma (OCR)',
                'Photo Schedule OCR Scanner'),
            subtitle: t(
                'Aylık nöbet/vardiya listesi fotoğrafını tarayıp gün gün doğrulayın',
                'Scan monthly shift table photos with day-by-day review'),
            onTap: () => showPhotoRosterOcrSheet(context, controller),
          ),
          Divider(height: 14, color: theme.cardBorder),
          _operationTile(
            theme: theme,
            icon: Icons.widgets_outlined,
            title: t('Ana Ekran & Özet Widget Düzenleyici',
                'Home Screen & Bento Widget Center'),
            subtitle: t(
                '2×2 ve 4×2 telefon widget\'ları ile özet ekranı kutularını yönetin',
                'Pin 2x2 & 4x2 phone widgets and customize dashboard tiles'),
            onTap: () => showWidgetCenterSheet(context, controller),
          ),
          Divider(height: 14, color: theme.cardBorder),
          _operationTile(
            theme: theme,
            icon: Icons.verified_outlined,
            title: t('Bordro & Eksik Maaş Denetçisi',
                'Payslip & Underpayment Audit'),
            subtitle: t(
                'Bankaya yatan maaş ile hakedişinizi karşılaştırıp İK dilekçesi alın',
                'Compare bank deposit vs calculated net & generate HR claim'),
            onTap: onOpenAuditor,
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
                borderRadius: BorderRadius.circular(11),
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
    return RealAdBannerWidget(
      webFallback: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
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
                controller.trEn('İkinci İş Yeri / Ek Hesap Ekle',
                    'Add Second Workplace / Vault'),
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: theme.textPrimary),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText:
                          controller.trEn('Hesap / İş Yeri Adı', 'Account Name'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<WorkMode>(
                    initialValue: mode,
                    decoration: InputDecoration(
                      labelText:
                          controller.trEn('Çalışma Modeli', 'Work Model'),
                      border: const OutlineInputBorder(),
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
                          ? controller.trEn('Günlük Yevmiye (₺)', 'Daily Wage (₺)')
                          : controller.trEn(
                              'Aylık Net Maaş (₺)', 'Monthly Net Pay (₺)'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(controller.trEn('İptal', 'Cancel')),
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
                  child: Text(controller.trEn('Oluştur', 'Create')),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
