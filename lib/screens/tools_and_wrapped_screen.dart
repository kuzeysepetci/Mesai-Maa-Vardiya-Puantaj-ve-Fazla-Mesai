import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../services/safe_share_helper.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/brand_logo.dart';
import 'settings_and_pro_screen.dart';

class ToolsAndWrappedScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onOpenPaywall;

  const ToolsAndWrappedScreen({
    super.key,
    required this.controller,
    required this.onOpenPaywall,
  });

  @override
  State<ToolsAndWrappedScreen> createState() => _ToolsAndWrappedScreenState();
}

class _ToolsAndWrappedScreenState extends State<ToolsAndWrappedScreen> {
  final GlobalKey _statementCardBoundaryKey = GlobalKey();
  bool _isCapturingStatement = false;
  int _subTab = 0; // 0: Resmi Belge & Paylaş, 1: 2027 Hesaplama Araçları

  double _calcGrossInput = 58000;
  double _severanceGross = 55000;
  double _severanceYears = 4.5;

  double _unempGross = 52000;
  int _unempDays = 900;
  double _sickGross = 48000;
  int _sickReportDays = 7;
  bool _sickInpatient = false;

  double _tediyeGross = 54000;
  int _tediyeTaxBracket = 20;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final summary = ctrl.currentSummary;
    final monthName = PayrollEngine2027.turkishMonths[ctrl.selectedMonth - 1];
    final t = ctrl.trEn;

    final singleMonthNet = PayrollEngine2027.calculateSingleMonthNetFromGross(
      _calcGrossInput,
      0,
      0,
    );
    final sev = PayrollEngine2027.calculateSeveranceAndNotice(
      monthlyGross: _severanceGross,
      yearsWorked: _severanceYears,
    );
    final unemp = PayrollEngine2027.calculateUnemploymentBenefit2027(
      monthlyGross: _unempGross,
      insuredDaysLast3Years: _unempDays,
    );
    final sick = PayrollEngine2027.calculateSickLeavePay2027(
      monthlyGross: _sickGross,
      reportDays: _sickReportDays,
      isInpatient: _sickInpatient,
    );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1060),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 168),
          children: [
            // Telefonda kaybolmayı önleyen 2'li Segmented Alt Sekme Seçici
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSubTabPill(
                      index: 0,
                      icon: Icons.verified_outlined,
                      label: t('Resmi Belge & Paylaş', 'Official Export'),
                      theme: theme,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _buildSubTabPill(
                      index: 1,
                      icon: Icons.calculate_outlined,
                      label: t('2027 Hesaplayıcılar', '2027 Calculators'),
                      theme: theme,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_subTab == 0) ...[
              _buildExecutiveStatementCard(context, theme, summary, monthName),
              const SizedBox(height: 14),
              _buildPdfAndExcelExportCard(context, theme, summary, monthName),
              const SizedBox(height: 14),
              _buildCleanRosterTextShareCard(context, theme, monthName),
            ] else ...[
              _buildCalculatorHelperBanner(theme),
              const SizedBox(height: 12),
              _buildPublic4DTediyeCard(theme),
              const SizedBox(height: 14),
              _buildFreeTimeConverterCard(theme, summary),
              const SizedBox(height: 14),
              _buildGrossToNetToolCard(theme, singleMonthNet),
              const SizedBox(height: 14),
              _buildSeveranceToolCard(theme, sev),
              const SizedBox(height: 14),
              _buildUnemploymentToolCard(theme, unemp),
              const SizedBox(height: 14),
              _buildSickLeavePayToolCard(theme, sick),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSubTabPill({
    required int index,
    required IconData icon,
    required String label,
    required AppThemePreset theme,
  }) {
    final selected = _subTab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _subTab = index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? theme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : theme.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : theme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCleanRosterTextShareCard(
    BuildContext context,
    AppThemePreset theme,
    String monthName,
  ) {
    final ctrl = widget.controller;
    final t = ctrl.trEn;
    final isPro = ctrl.settings.hasActivePro;
    final credits = ctrl.settings.freeWatermarkFreeExports;
    final cleanReady = isPro || credits > 0;

    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  color: theme.accent, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t('WhatsApp & Ekip Vardiya Özeti Paylaşımı',
                      'WhatsApp & Team Roster Text Share'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            cleanReady
                ? t(
                    'Aylık vardiya ve mesai özetiniz reklamsız ve filigransız düz metin olarak paylaşıma hazır.',
                    'Your monthly roster summary will be shared watermark-free.',
                  )
                : t(
                    'Standart paylaşımda mesaj altında Kuzey Studio filigranı yer alır. Ödüllü video izleyerek tek seferlik filigransız paylaşabilirsiniz.',
                    'Standard text share includes a Kuzey Studio footer. Watch a short video for a watermark-free share.',
                  ),
            style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 11),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    final usedCredit = !isPro &&
                        ctrl.consumeWatermarkFreeExportIfAvailable();
                    final txt = ctrl.buildFamilyScheduleShareText(
                      forceWatermarkFree: isPro || usedCredit,
                    );
                    Clipboard.setData(ClipboardData(text: txt));
                    SafeShareHelper.shareText(
                      text: txt,
                      subject: '$monthName ${ctrl.selectedYear} Vardiya Planı',
                    ).then((res) {
                      ctrl.dispatchRealNotification(
                        title: usedCredit
                            ? t('Filigransız Çizelge Paylaşıldı',
                                'Clean Roster Shared')
                            : t('Vardiya Özeti Hazır', 'Roster Ready'),
                        body: res.message,
                      );
                    });
                  },
                  icon: Icon(Icons.send_rounded, size: 15, color: theme.primary),
                  label: Text(
                    cleanReady
                        ? t('Filigransız Çizelge Paylaş', 'Share Clean Roster')
                        : t('Çizelge Paylaş (Filigranlı)', 'Share Roster'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ),
              if (!isPro && credits == 0) ...[
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 11),
                  ),
                  onPressed: () =>
                      showRewardedWatermarkFreeAd(context, ctrl),
                  icon: Icon(Icons.play_circle_outline_rounded,
                      size: 15, color: theme.primary),
                  label: const Text(
                    '+1 Hak',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorHelperBanner(AppThemePreset theme) {
    final t = widget.controller.trEn;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.primary.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded,
              color: theme.primary, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t(
                '2027 güncel mevzuat simülatörleri: Kıdem tavanı (79.500 ₺), 4/D kamu 52 günlük tediye, İŞKUR işsizlik ve SGK rapor kesintilerini saniyeler içinde hesaplayın.',
                '2027 statutory calculators for public bonuses, severance ceiling, unemployment, and sick pay.',
              ),
              style: TextStyle(
                fontSize: 11.5,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: theme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 600.000+ 4/D Kamu İşçisi için 6772 Sayılı Kanun 52 Günlük İlave Tediye (4×13 Gün) Hesaplayıcı
  Widget _buildPublic4DTediyeCard(AppThemePreset theme) {
    final dailyGross = _tediyeGross / 30.0;
    final installment13Gross = dailyGross * 13.0;
    final sgkAndUnemp = installment13Gross * 0.15; // %14 SGK + %1 İşsizlik
    final taxableBase = installment13Gross - sgkAndUnemp;
    final incomeTax = taxableBase * (_tediyeTaxBracket / 100.0);
    final stampTax = installment13Gross * 0.00759;
    final singleInstallmentNet =
        (installment13Gross - sgkAndUnemp - incomeTax - stampTax)
            .clamp(0.0, double.infinity);
    final annual52DaysNet = singleInstallmentNet * 4.0;

    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_rounded,
                  color: theme.primary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '4/D Kamu İşçisi 52 Günlük İlave Tediye (2027)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '6772 sayılı Kanun kapsamında yılda 4 taksit (4 × 13 gün = 52 gün) çıplak brüt ücret üzerinden ödenen devlet ikramiyesi.',
            style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Aylık Çıplak Brüt Maaş:',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(formatTL(_tediyeGross, decimals: 0),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: theme.textPrimary)),
            ],
          ),
          Slider(
            value: _tediyeGross.clamp(42966.0, 160000.0),
            min: 42966.0,
            max: 160000.0,
            onChanged: (v) => setState(() => _tediyeGross = v),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final b in [15, 20, 27])
                ChoiceChip(
                  label: Text('%$b Vergi Dilimi',
                      style: const TextStyle(fontSize: 11.5)),
                  selected: _tediyeTaxBracket == b,
                  onSelected: (_) => setState(() => _tediyeTaxBracket = b),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('1 Taksit Net (13 Gün)',
                          style: TextStyle(
                              fontSize: 11, color: theme.textSecondary)),
                      Text(
                        formatTL(singleInstallmentNet, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: theme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Yıllık Toplam (52 Gün)',
                          style: TextStyle(
                              fontSize: 11, color: theme.textSecondary)),
                      Text(
                        formatTL(annual52DaysNet, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: theme.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutiveStatementCard(
    BuildContext context,
    AppThemePreset theme,
    MonthlySummary summary,
    String monthName,
  ) {
    final ctrl = widget.controller;
    final masked = ctrl.settings.hideBalances;
    final sparkPoints = ctrl.currentPeriodSparkline;
    final glance = ctrl.shiftGlanceSummary;
    final isCleanExport = ctrl.settings.hasActivePro ||
        ctrl.settings.freeWatermarkFreeExports > 0;
    final estGross = PayrollEngine2027.estimateGrossFromNetJanuary(
      ctrl.settings.baseNetSalary,
    );
    final taxProjection = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: estGross,
    );
    final currentTaxBracket =
        taxProjection[(ctrl.selectedMonth - 1).clamp(0, 11)].bracketPercent;
    final now = DateTime.now();
    final createdDateStr =
        '${now.day.toString().padLeft(2, "0")}.${now.month.toString().padLeft(2, "0")}.${now.year}';
    final deptInfo = [
      if (ctrl.settings.department.trim().isNotEmpty)
        ctrl.settings.department.trim(),
      if (ctrl.settings.employeeId.trim().isNotEmpty)
        'Sicil: ${ctrl.settings.employeeId.trim()}',
    ].join(' • ');
    final docCode =
        'KS-${ctrl.selectedYear}${ctrl.selectedMonth.toString().padLeft(2, "0")}-${summary.workedDays}';

    return StaggeredReveal(
      index: 0,
      child: Column(
        children: [
          // 1. Ekranda canlı duran interaktif 3B Banka Özet Kartı
          Metallic3DHeroCard(
            gradientColors: theme.heroGradient,
            borderColor: const Color(0xFF10E898).withValues(alpha: 0.45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const MetallicBankChipIcon(),
                    const SizedBox(width: 10),
                    const BrandLogoMark(
                      size: 32,
                      primary: Color(0xFF10E898),
                      secondary: Color(0xFF38BDF8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AYLIK HAKEDİŞ & PUANTAJ EKSTRESİ',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                          Text(
                            '$monthName ${ctrl.selectedYear}  •  ${ctrl.settings.activeWorkplace.name}  •  ${ctrl.settings.occupation.label}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Toplam Net Hakediş',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.74),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          RollingCurrencyText(
                            value: summary.netTakeHome,
                            masked: masked,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 31,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '30G Akış',
                            style: TextStyle(
                              color: const Color(0xFF6EE7B7)
                                  .withValues(alpha: 0.9),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          EarningsSparklineChart(
                            points: sparkPoints,
                            height: 42,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _statementMetricBox('Fazla Çalışma',
                        '+${summary.overtimeHours.toStringAsFixed(1)} Saat'),
                    _statementMetricBox(
                        'Ek Mesai & UBGT',
                        '+${formatTL(summary.totalExtraEarnings, decimals: 0, masked: masked)}'),
                    _statementMetricBox(
                        'Fiili Çalışma Günü', '${summary.workedDays} Gün'),
                    _statementMetricBox(
                        'Güncel Vergi Dilimi', '%$currentTaxBracket Dilim'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // 2. DÜZ, EĞİMSİZ, GÖLGESİZ, KURUMSAL RESMİ PNG BORDRO & PUANTAJ BELGESİ
          //    (3.0x Yüksek Çözünürlüklü PNG İndirme ve İK / WhatsApp Paylaşımı İçin)
          RepaintBoundary(
            key: _statementCardBoundaryKey,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Kurumsal Lacivert Antet
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 14),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF08203E), Color(0xFF0D4177)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                          child: Row(
                            children: [
                              const BrandLogoMark(
                                size: 34,
                                primary: Color(0xFF10E898),
                                secondary: Color(0xFF38BDF8),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'AYLIK PUANTAJ VE BORDRO ÖZETİ',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${ctrl.settings.fullName} • ${ctrl.settings.activeWorkplace.name}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF93C5FD),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (deptInfo.isNotEmpty)
                                      Text(
                                        deptInfo,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.78),
                                          fontSize: 9.8,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '$monthName ${ctrl.selectedYear}',
                                    style: const TextStyle(
                                      color: Color(0xFF6EE7B7),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    'Tarih: $createdDateStr',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.78),
                                      fontSize: 9.2,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'No: $docCode',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.62),
                                      fontSize: 8.8,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Vardiya Dağılım Özeti Şeridi
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 9),
                          color: const Color(0xFFF1F5FB),
                          child: Wrap(
                            spacing: 14,
                            runSpacing: 4,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Text(
                                'Dönem: ${PayrollEngine2027.formatDateKey(summary.periodStart)} / ${PayrollEngine2027.formatDateKey(summary.periodEnd)}',
                                style: const TextStyle(
                                  color: Color(0xFF334155),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Fiili: ${summary.workedDays}G  |  Gündüz: ${glance.morningCount}  |  Akşam: ${glance.eveningCount}  |  Gece/Nöbet: ${glance.nightCount}  |  İzin: ${glance.offCount}',
                                style: const TextStyle(
                                  color: Color(0xFF0B4F9F),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Resmi Bordro Kalemleri Tablosu
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                          child: Column(
                            children: [
                              _officialVoucherRow(
                                'Ana Maaş / Baz Hakediş',
                                formatTL(summary.baseEarnings, masked: masked),
                              ),
                              _officialVoucherRow(
                                'Fazla Çalışma (+${summary.overtimeHours.toStringAsFixed(1)} Saat)',
                                '+${formatTL(summary.overtimePay, masked: masked)}',
                                valColor: const Color(0xFF0B4F9F),
                              ),
                              _officialVoucherRow(
                                'Resmi Tatil (4857 UBGT), Gece Farkı & Prim',
                                '+${formatTL(summary.holidayExtraPay + summary.nightShiftBonusPay + summary.totalBonuses, masked: masked)}',
                                valColor: const Color(0xFF0B4F9F),
                              ),
                              _officialVoucherRow(
                                'Yol, Yemek & Özel Ek Kalemler',
                                '+${formatTL(summary.allowances, masked: masked)}',
                              ),
                              if (summary.deductions > 0)
                                _officialVoucherRow(
                                  'Kesintiler (Avans / BES / İzin)',
                                  '-${formatTL(summary.deductions, masked: masked)}',
                                  valColor: const Color(0xFFE11D48),
                                ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: Divider(
                                    height: 1, color: Color(0xFFCBD5E1)),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Expanded(
                                    child: Text(
                                      'NET ÖDENECEK TOPLAM HAKEDİŞ',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Color(0xFF08203E),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    formatTL(summary.netTakeHome,
                                        masked: masked),
                                    style: const TextStyle(
                                      color: Color(0xFF059669),
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w900,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Kurumsal İmza Alanı
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Çalışan İmzası',
                                          style: TextStyle(
                                            color: Color(0xFF475569),
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          height: 1,
                                          color: const Color(0xFFCBD5E1),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'İK / Birim Onayı',
                                          style: TextStyle(
                                            color: Color(0xFF475569),
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Container(
                                          height: 1,
                                          color: const Color(0xFFCBD5E1),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: const Color(0xFFE2E8F0)),
                                ),
                                child: Text(
                                  isCleanExport
                                      ? 'Bilgilendirme amaçlı tahmini hesaptır • 4857 İş Kanunu Uyumlu Resmi Özet'
                                      : 'Mesai & Maaş 2027 • Ücretsiz Önizleme (Filigranı +1 Video veya PRO ile Kaldırın)',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isCleanExport
                                        ? const Color(0xFF64748B)
                                        : const Color(0xFFB45309),
                                    fontSize: 9.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    // Zarif Yarı Saydam Çapraz Filigran (Yalnızca Ücretsiz Önizlemede)
                    if (!isCleanExport)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Center(
                            child: Transform.rotate(
                              angle: -0.34,
                              child: Text(
                                'Mesai & Maaş 2027 • Ücretsiz Önizleme',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: const Color(0xFF08203E)
                                      .withValues(alpha: 0.08),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                  ),
                  onPressed: _isCapturingStatement
                      ? null
                      : () => _exportOfficialStatementPng(
                            context,
                            summary: summary,
                            monthName: monthName,
                            shareInsteadOfDownload: false,
                          ),
                  icon: _isCapturingStatement
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.download_rounded, size: 16),
                  label: const Text(
                    'Resmi Belge İndir (.PNG)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                  ),
                  onPressed: _isCapturingStatement
                      ? null
                      : () => _exportOfficialStatementPng(
                            context,
                            summary: summary,
                            monthName: monthName,
                            shareInsteadOfDownload: true,
                          ),
                  icon: const Icon(Icons.ios_share_rounded, size: 16),
                  label: const Text(
                    'WhatsApp / İK Paylaş',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesi ve özel kesintilere göre farklılık gösterebilir.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: theme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _officialVoucherRow(String label, String val, {Color? valColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            val,
            style: TextStyle(
              color: valColor ?? const Color(0xFF0F172A),
              fontSize: 12,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportOfficialStatementPng(
    BuildContext context, {
    required MonthlySummary summary,
    required String monthName,
    required bool shareInsteadOfDownload,
  }) async {
    setState(() => _isCapturingStatement = true);
    try {
      HapticFeedback.mediumImpact();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final boundary = _statementCardBoundaryKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      final ctrl = widget.controller;
      final caption =
          'RESMİ AYLIK HAKEDİŞ & PUANTAJ BELGESİ ($monthName ${ctrl.selectedYear})\n'
          'Personel: ${ctrl.settings.fullName} • ${ctrl.settings.activeWorkplace.name}\n'
          'Fiili Çalışma: ${summary.workedDays} Gün • Fazla Mesai: +${summary.overtimeHours.toStringAsFixed(1)} Saat\n'
          'Net Ödenecek Toplam: ${formatTL(summary.netTakeHome)}';

      if (boundary != null) {
        final bool usedOneTimeCredit = !ctrl.settings.hasActivePro &&
            ctrl.settings.freeWatermarkFreeExports > 0;
        final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final pngBytes = byteData.buffer.asUint8List();
          final fname =
              'Resmi_Hakedis_Belgesi_${monthName}_${ctrl.selectedYear}.png';
          if (usedOneTimeCredit) {
            ctrl.consumeWatermarkFreeExportIfAvailable();
          }

          if (!shareInsteadOfDownload) {
            final directSaved = PlatformBridge.downloadBytesAsFile(
              bytes: pngBytes,
              fileName: fname,
              mimeType: 'image/png',
            );
            String msg = '$fname yüksek çözünürlüklü (3x HD) olarak kaydedildi.';
            if (!directSaved) {
              final res = await SafeShareHelper.shareBytes(
                bytes: pngBytes,
                fileName: fname,
                mimeType: 'image/png',
                subject: fname,
              );
              msg = res.message;
            }
            ctrl.dispatchRealNotification(
              title: usedOneTimeCredit
                  ? 'Filigransız Resmi PNG Belge Hazır'
                  : 'Resmi PNG Belge Hazır',
              body: msg,
            );
          } else {
            final res = await SafeShareHelper.shareBytes(
              bytes: pngBytes,
              fileName: fname,
              mimeType: 'image/png',
              text: caption,
              subject: fname,
            );
            ctrl.dispatchRealNotification(
              title: usedOneTimeCredit
                  ? 'Filigransız Paylaşım'
                  : 'Belge Paylaşımı',
              body: res.message,
            );
          }
          return;
        }
      }
      await SafeShareHelper.shareText(text: caption);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Resmi hesap belgesi dışa aktarıma hazırlandı.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturingStatement = false);
      }
    }
  }

  Widget _statementMetricBox(String title, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            val,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPdfAndExcelExportCard(
    BuildContext context,
    AppThemePreset theme,
    MonthlySummary summary,
    String monthName,
  ) {
    final isPro = widget.controller.settings.hasActivePro;
    final credits = widget.controller.settings.freeWatermarkFreeExports;
    final hasCleanAccess = isPro || credits > 0;
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description_outlined, color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Resmi İK Puantaj Cetveli (PDF & Excel)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isPro
                          ? theme.primary
                          : (credits > 0 ? theme.accent : theme.secondary))
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPro
                      ? 'KURUMSAL PRO'
                      : (credits > 0 ? '$credits FİLİGRANSIZ HAK' : 'STANDART'),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: isPro
                        ? theme.primary
                        : (credits > 0 ? theme.accent : theme.secondary),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isPro
                ? 'PRO lisansınız aktif: Sınırsız filigransız kurumsal A4 PDF, muhasebe Excel (.CSV) ve 3x HD Resmi PNG belge hazır.'
                : (credits > 0
                    ? '$credits adet tek seferlik filigransız çıktı hakkınız aktif! Bir sonraki PDF, Excel veya Resmi PNG paylaşımınız tamamen filigransız alınacaktır.'
                    : 'Standart sürümde çıktılarda Kuzey Studio filigranı bulunur. Tek seferlik filigransız paylaşım için kısa ödüllü video izleyebilir veya PRO ile sınırsız kaldırabilirsiniz.'),
            style: TextStyle(fontSize: 12, color: theme.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                  ),
                  onPressed: () =>
                      _generateAndPreviewPdf(context, summary, monthName),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: Text(
                    hasCleanAccess ? 'Filigransız A4 PDF' : 'A4 PDF (Filigranlı)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                  ),
                  onPressed: () => _exportExcelCsv(context, monthName),
                  icon: Icon(
                    Icons.table_chart_outlined,
                    size: 16,
                    color: theme.primary,
                  ),
                  label: Text(
                    hasCleanAccess ? 'Filigransız Excel' : 'Excel (Filigranlı)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
          if (!isPro) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                    ),
                    onPressed: () => showRewardedWatermarkFreeAd(
                      context,
                      widget.controller,
                    ),
                    icon: Icon(Icons.play_circle_outline_rounded,
                        size: 16, color: theme.primary),
                    label: const Text(
                      'Reklam İzle: +1 Filigransız',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                  ),
                  onPressed: () => showProPaywallModal(
                    context,
                    widget.controller,
                    contextTitle: 'Sınırsız Filigransız Resmi Çıktı',
                    contextBenefit:
                        'Her ay sınırsız sayıda filigransız, kurumsal antetli A4 PDF, Excel ve 3x HD PNG puantaj belgesi üret.',
                  ),
                  icon: Icon(Icons.workspace_premium_rounded,
                      size: 15, color: theme.secondary),
                  label: Text(
                    'PRO Sınırsız',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: theme.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesi ve özel kesintilere göre farklılık gösterebilir.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: theme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportExcelCsv(BuildContext context, String monthName) async {
    HapticFeedback.mediumImpact();
    final ctrl = widget.controller;
    final bool cleanExport =
        ctrl.settings.hasActivePro || ctrl.consumeWatermarkFreeExportIfAvailable();
    final csv = ctrl.exportPeriodCsvForExcel(forceWatermarkFree: cleanExport);
    await Clipboard.setData(ClipboardData(text: csv));
    final bytes = Uint8List.fromList(utf8.encode(csv));
    final fname = 'Puantaj_${monthName}_${ctrl.selectedYear}.csv';
    final directDownloaded = PlatformBridge.downloadBytesAsFile(
      bytes: bytes,
      fileName: fname,
      mimeType: 'text/csv;charset=utf-8',
    );
    String shareMsg = fname;
    if (!directDownloaded) {
      final res = await SafeShareHelper.shareBytes(
        bytes: bytes,
        fileName: fname,
        mimeType: 'text/csv',
        text: '$monthName ${ctrl.selectedYear} Resmi Excel Puantaj Tablosu',
      );
      shareMsg = res.message;
    }
    ctrl.dispatchRealNotification(
      title: ctrl.trEn('Excel Puantaj Hazır', 'Excel Timesheet Ready'),
      body: shareMsg,
    );
  }

  Widget _buildFreeTimeConverterCard(
      AppThemePreset theme, MonthlySummary summary) {
    final freeHours = summary.freeTimeEquivalentHours;
    final freeDays = freeHours / 7.5;
    return StyledCard(
      theme: theme,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.event_available_rounded,
                color: theme.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '4857 m.41 Serbest Zaman Karşılığı',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Fazla çalışma ücreti yerine zamlı izin talep ederseniz ${freeHours.toStringAsFixed(1)} saat (${freeDays.toStringAsFixed(1)} iş günü) ücretli izin hakkınız doğar.',
                  style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrossToNetToolCard(AppThemePreset theme, double netResult) {
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '2027 Brütten Nete Maaş Hesaplama',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Brüt: ${formatTL(_calcGrossInput, decimals: 0)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Net: ${formatTL(netResult, decimals: 0)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                  color: theme.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: _calcGrossInput.clamp(42966.0, 250000.0),
            min: 42966.0,
            max: 250000.0,
            divisions: 207,
            onChanged: (v) => setState(() => _calcGrossInput = v),
          ),
        ],
      ),
    );
  }

  Widget _buildSeveranceToolCard(
    AppThemePreset theme,
    ({
      double severanceGross,
      double severanceStampTax,
      double severanceNet,
      int noticeWeeks,
      double noticeNet,
    }) sev,
  ) {
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '2027 Kıdem & İhbar Tazminatı (Tavan: ${formatTL(PayrollEngine2027.severanceCeiling2027, decimals: 0)})',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Giydirilmiş Brüt Ücret:',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(formatTL(_severanceGross, decimals: 0),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: theme.textPrimary)),
            ],
          ),
          Slider(
            value: _severanceGross.clamp(42966.0, 180000.0),
            min: 42966.0,
            max: 180000.0,
            onChanged: (v) => setState(() => _severanceGross = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Hizmet Süresi:',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text('${_severanceYears.toStringAsFixed(1)} Yıl',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: theme.textPrimary)),
            ],
          ),
          Slider(
            value: _severanceYears.clamp(1.0, 25.0),
            min: 1.0,
            max: 25.0,
            divisions: 48,
            onChanged: (v) => setState(() => _severanceYears = v),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Net Kıdem Tazminatı',
                          style: TextStyle(
                              fontSize: 11, color: theme.textSecondary)),
                      Text(
                        formatTL(sev.severanceNet, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: theme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Net İhbar (${sev.noticeWeeks} Hafta)',
                          style: TextStyle(
                              fontSize: 11, color: theme.textSecondary)),
                      Text(
                        formatTL(sev.noticeNet, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: theme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnemploymentToolCard(
    AppThemePreset theme,
    ({
      double monthlyBenefitNet,
      int durationMonths,
      double totalPayout,
    }) unemp,
  ) {
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '2027 İşsizlik Ödeneği Hesaplama (İŞKUR)',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Son 4 Ay Ortalama Brüt:',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(formatTL(_unempGross, decimals: 0),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: theme.textPrimary)),
            ],
          ),
          Slider(
            value: _unempGross.clamp(42966.0, 160000.0),
            min: 42966.0,
            max: 160000.0,
            onChanged: (v) => setState(() => _unempGross = v),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final (days, lbl) in [
                (600, '600 Gün (6 Ay)'),
                (900, '900 Gün (8 Ay)'),
                (1080, '1080 Gün (10 Ay)'),
              ])
                ChoiceChip(
                  label: Text(lbl, style: const TextStyle(fontSize: 11.5)),
                  selected: _unempDays == days,
                  onSelected: (_) => setState(() => _unempDays = days),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Aylık Net Ödenek',
                          style: TextStyle(
                              fontSize: 11, color: theme.textSecondary)),
                      Text(
                        formatTL(unemp.monthlyBenefitNet, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: theme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${unemp.durationMonths} Ay Toplam Ödenek',
                          style: TextStyle(
                              fontSize: 11, color: theme.textSecondary)),
                      Text(
                        formatTL(unemp.totalPayout, decimals: 0),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          color: theme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSickLeavePayToolCard(
    AppThemePreset theme,
    ({
      int payableDays,
      double totalAllowance,
      double salaryDeductionEstimate,
    }) sick,
  ) {
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '2027 SGK İş Göremezlik (Rapor) Ödeneği',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Switch(
                value: _sickInpatient,
                onChanged: (v) => setState(() => _sickInpatient = v),
              ),
              Text(
                _sickInpatient ? 'Yatarak' : 'Ayakta',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Brüt Ücret:',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(formatTL(_sickGross, decimals: 0),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: theme.textPrimary)),
            ],
          ),
          Slider(
            value: _sickGross.clamp(42966.0, 160000.0),
            min: 42966.0,
            max: 160000.0,
            onChanged: (v) => setState(() => _sickGross = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Rapor Süresi (İlk 2 gün hariç):',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$_sickReportDays Gün (${sick.payableDays}g ödenir)',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: theme.textPrimary),
              ),
            ],
          ),
          Slider(
            value: _sickReportDays.toDouble(),
            min: 3,
            max: 30,
            divisions: 27,
            onChanged: (v) => setState(() => _sickReportDays = v.round()),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Tahmini SGK Rapor Ödeneği:',
                    style: TextStyle(fontSize: 12, color: theme.textSecondary),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatTL(sick.totalAllowance, decimals: 0),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: theme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _generateAndPreviewPdf(
    BuildContext context,
    MonthlySummary summary,
    String monthName,
  ) async {
    final ctrl = widget.controller;
    final settings = ctrl.settings;
    final doc = pw.Document();

    pw.Font? regularFont;
    pw.Font? boldFont;
    bool unicodeReady = false;
    try {
      regularFont = await PdfGoogleFonts.nunitoRegular();
      boldFont = await PdfGoogleFonts.nunitoBold();
      unicodeReady = true;
    } catch (_) {
      unicodeReady = false;
    }

    String safeTxt(String input) {
      if (unicodeReady) return input;
      return input
          .replaceAll('İ', 'I')
          .replaceAll('ı', 'i')
          .replaceAll('Ş', 'S')
          .replaceAll('ş', 's')
          .replaceAll('Ğ', 'G')
          .replaceAll('ğ', 'g')
          .replaceAll('Ü', 'U')
          .replaceAll('ü', 'u')
          .replaceAll('Ö', 'O')
          .replaceAll('ö', 'o')
          .replaceAll('Ç', 'C')
          .replaceAll('ç', 'c')
          .replaceAll('₺', 'TL');
    }

    final prefix =
        '${ctrl.selectedYear}-${ctrl.selectedMonth.toString().padLeft(2, '0')}-';
    final monthEntries = ctrl.entries.values
        .where((e) => e.dateKey.startsWith(prefix) && e.hasAnyActivity)
        .toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    final pdfTheme = unicodeReady
        ? pw.ThemeData.withFont(base: regularFont, bold: boldFont)
        : null;
    final hourly = settings.hourlyNetRateForSalary(
      settings.effectiveBaseSalaryForMonth(
        ctrl.selectedYear,
        ctrl.selectedMonth,
      ),
    );
    const navyDark = PdfColor.fromInt(0xFF08203E);
    const royalBlue = PdfColor.fromInt(0xFF0B4F9F);
    const mintGreen = PdfColor.fromInt(0xFF059669);
    const lightTint = PdfColor.fromInt(0xFFF1F5FB);
    const borderCol = PdfColor.fromInt(0xFFCBD5E1);
    final bool isCleanPdf =
        settings.hasActivePro || ctrl.consumeWatermarkFreeExportIfAvailable();

    pw.Widget pdfKpiBox(String label, String val, PdfColor accent) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(9),
          decoration: pw.BoxDecoration(
            color: lightTint,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            border: pw.Border.all(color: borderCol, width: 0.7),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                safeTxt(label),
                style: const pw.TextStyle(
                    fontSize: 7.5, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                safeTxt(val),
                style: pw.TextStyle(
                  fontSize: 11.5,
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          theme: pdfTheme,
          buildBackground: (pw.Context ctx) {
            if (isCleanPdf) return pw.SizedBox();
            // ÜCRETSİZ ÖNİZLEME ZARİF YARI SAYDAM ÇAPRAZ FİLİGRAN
            return pw.FullPage(
              ignoreMargins: true,
              child: pw.Center(
                child: pw.Transform.rotate(
                  angle: -0.48,
                  child: pw.Opacity(
                    opacity: 0.09,
                    child: pw.Text(
                      safeTxt('Mesai & Maaş 2027 • Ücretsiz Önizleme'),
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: navyDark,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        footer: (pw.Context ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: borderCol, width: 0.6)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    safeTxt(
                      isCleanPdf
                          ? 'Resmi Aylık Puantaj ve Bordro Cetveli • $monthName ${ctrl.selectedYear}'
                          : 'Kuzey Studio Standart Sürüm (Filigranlı) • Filigransız İK belgesi için PRO',
                    ),
                    style:
                        const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                  ),
                  pw.Text(
                    safeTxt('Sayfa ${ctx.pageNumber} / ${ctx.pagesCount}'),
                    style:
                        const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                safeTxt(
                    'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesi ve özel kesintilere göre farklılık gösterebilir.'),
                style:
                    const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
              ),
            ],
          ),
        ),
        build: (pw.Context ctx) => [
          // Kurumsal Antet Başlık
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: const pw.BoxDecoration(
              color: navyDark,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      safeTxt('AYLIK PUANTAJ VE BORDRO ÖZETİ'),
                      style: pw.TextStyle(
                        fontSize: 13.5,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      safeTxt(
                        'Ad Soyad: ${settings.fullName}  •  İş Yeri: ${settings.activeWorkplace.name}${settings.department.trim().isNotEmpty ? "  •  Dept: ${settings.department.trim()}" : ""}${settings.employeeId.trim().isNotEmpty ? "  •  Sicil: ${settings.employeeId.trim()}" : ""}',
                      ),
                      style: const pw.TextStyle(
                        fontSize: 8.8,
                        color: PdfColor.fromInt(0xFFCBD5E1),
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      safeTxt('$monthName ${ctrl.selectedYear}'),
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor.fromInt(0xFF6EE7B7),
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      safeTxt(
                          '${PayrollEngine2027.formatDateKey(summary.periodStart)} / ${PayrollEngine2027.formatDateKey(summary.periodEnd)}'),
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColor.fromInt(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          // 4'lü Kurumsal Özet Kartları
          pw.Row(
            children: [
              pdfKpiBox(
                'Ana Maaş / Baz Hakediş',
                '${summary.baseEarnings.toStringAsFixed(2)} TL',
                navyDark,
              ),
              pw.SizedBox(width: 8),
              pdfKpiBox(
                'Fazla Çalışma (+${summary.overtimeHours.toStringAsFixed(1)}s)',
                '+${summary.totalExtraEarnings.toStringAsFixed(2)} TL',
                royalBlue,
              ),
              pw.SizedBox(width: 8),
              pdfKpiBox(
                'Yan Hak - Kesintiler',
                '${(summary.allowances - summary.deductions).toStringAsFixed(2)} TL',
                navyDark,
              ),
              pw.SizedBox(width: 8),
              pdfKpiBox(
                'NET ÖDENECEK TOPLAM',
                '${summary.netTakeHome.toStringAsFixed(2)} TL',
                mintGreen,
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          // Zebra Çizgili Resmi Puantaj Tablosu
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: royalBlue),
            cellStyle: const pw.TextStyle(fontSize: 8.5, color: navyDark),
            oddRowDecoration: const pw.BoxDecoration(color: lightTint),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            border: pw.TableBorder.all(color: borderCol, width: 0.5),
            headers: [
              safeTxt('Tarih'),
              safeTxt('Vardiya'),
              safeTxt('Mesai (s)'),
              safeTxt('Katsayı'),
              safeTxt('Mesai Tutarı'),
              safeTxt('Prim'),
              safeTxt('Açıklama / Not'),
            ],
            data: monthEntries.isEmpty
                ? [
                    [
                      '-',
                      safeTxt('Standart Dönem'),
                      '0.0',
                      '-',
                      '0 TL',
                      '-',
                      safeTxt('Bu ay için ek kayıt girilmedi'),
                    ]
                  ]
                : [
                    for (final e in monthEntries)
                      [
                        e.dateKey,
                        safeTxt(e.shift.label),
                        e.overtimeHours.toStringAsFixed(1),
                        '${e.multiplier}x',
                        '${(e.overtimeHours * hourly * e.multiplier).toStringAsFixed(0)} TL',
                        e.bonusAmount > 0
                            ? '${e.bonusAmount.toStringAsFixed(0)} TL'
                            : '-',
                        safeTxt(e.note.isEmpty ? '-' : e.note),
                      ],
                  ],
          ),
          pw.SizedBox(height: 14),
          // Kesinti / Özel Kalem Özeti
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: lightTint,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              border: pw.Border.all(color: borderCol, width: 0.6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  safeTxt(
                      'Fiili Çalışma: ${summary.workedDays} Gün  |  Gece Vardiyası: ${summary.nightShiftCount}  |  Yıllık İzin: ${summary.annualLeaveUsed} Gün  |  Otomatik Mola Düşümü: ${summary.breakDeductedHours.toStringAsFixed(1)}s'),
                  style: const pw.TextStyle(fontSize: 8.5, color: navyDark),
                ),
                if (summary.besDeductionAmount > 0 ||
                    summary.unpaidLeaveDeductionAmount > 0 ||
                    settings.customItems.isNotEmpty) ...[
                  pw.SizedBox(height: 4),
                  pw.Text(
                    safeTxt(
                        'Özel Kalemler: +${summary.customAdditionsTotal.toStringAsFixed(0)} TL / -${summary.customDeductionsTotal.toStringAsFixed(0)} TL  |  BES %3: -${summary.besDeductionAmount.toStringAsFixed(0)} TL  |  Ücretsiz İzin: -${summary.unpaidLeaveDeductionAmount.toStringAsFixed(0)} TL'),
                    style: const pw.TextStyle(
                        fontSize: 8, color: PdfColors.grey700),
                  ),
                ],
              ],
            ),
          ),
          pw.SizedBox(height: 28),
          // Resmi İmza & Kaşe Alanı
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    safeTxt('Çalışan İmzası'),
                    style: pw.TextStyle(
                        fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(safeTxt(settings.fullName),
                      style: const pw.TextStyle(fontSize: 8.5)),
                  pw.SizedBox(height: 24),
                  pw.Text('__________________________'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    safeTxt('İK / Birim Onayı'),
                    style: pw.TextStyle(
                        fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(safeTxt(settings.activeWorkplace.name),
                      style: const pw.TextStyle(fontSize: 8.5)),
                  pw.SizedBox(height: 24),
                  pw.Text('__________________________'),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      name: 'Puantaj_${monthName}_${ctrl.selectedYear}.pdf',
    );
  }
}
