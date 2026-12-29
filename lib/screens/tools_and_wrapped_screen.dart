import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/brand_logo.dart';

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

  double _calcGrossInput = 58000;
  double _severanceGross = 55000;
  double _severanceYears = 4.5;

  double _unempGross = 52000;
  int _unempDays = 900;
  double _sickGross = 48000;
  int _sickReportDays = 7;
  bool _sickInpatient = false;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final summary = ctrl.currentSummary;
    final monthName = PayrollEngine2027.turkishMonths[ctrl.selectedMonth - 1];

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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
        _buildExecutiveStatementCard(context, theme, summary, monthName),
        const SizedBox(height: 14),
        _buildPdfAndExcelExportCard(context, theme, summary, monthName),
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
    ),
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
    final usd = ctrl.market.usdTry > 0
        ? summary.netTakeHome / ctrl.market.usdTry
        : 0.0;
    final gold = ctrl.market.gramGoldTry > 0
        ? summary.netTakeHome / ctrl.market.gramGoldTry
        : 0.0;
    final sparkPoints = ctrl.currentPeriodSparkline;

    return StaggeredReveal(
      index: 0,
      child: Column(
        children: [
          RepaintBoundary(
            key: _statementCardBoundaryKey,
            child: Metallic3DHeroCard(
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'KUZEY STUDIO',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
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
                  const SizedBox(height: 16),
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
                          'Döviz Karşılığı',
                          masked ? '••••' : '\$${usd.toStringAsFixed(0)} USD'),
                      _statementMetricBox(
                          'Altın Karşılığı',
                          masked ? '•••' : '${gold.toStringAsFixed(1)} Gr'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: _isCapturingStatement
                  ? null
                  : () => _shareStatementAsPngImage(
                        context,
                        summary: summary,
                        monthName: monthName,
                      ),
              icon: _isCapturingStatement
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.ios_share_rounded, size: 17),
              label: const Text(
                'Aylık Hesap Özeti Kartını (PNG) İndir / Paylaş',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareStatementAsPngImage(
    BuildContext context, {
    required MonthlySummary summary,
    required String monthName,
  }) async {
    setState(() => _isCapturingStatement = true);
    try {
      HapticFeedback.mediumImpact();
      final boundary = _statementCardBoundaryKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      final caption =
          '$monthName ${widget.controller.selectedYear} Maaş & Puantaj Hesap Özeti • '
          'Fazla Çalışma: +${summary.overtimeHours.toStringAsFixed(1)} Saat • '
          'Ek Hakediş: +${formatTL(summary.totalExtraEarnings, decimals: 0)} '
          '(Kuzey Studio • Mesai & Maaş 2027)';

      if (boundary != null) {
        final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final pngBytes = byteData.buffer.asUint8List();
          final fname =
              'Hesap_Ozeti_${monthName}_${widget.controller.selectedYear}.png';
          PlatformBridge.downloadBytesAsFile(
            bytes: pngBytes,
            fileName: fname,
            mimeType: 'image/png',
          );
          final xFile = XFile.fromData(
            pngBytes,
            mimeType: 'image/png',
            name: fname,
          );
          await SharePlus.instance.share(
            ShareParams(files: [xFile], text: caption),
          );
          setState(() => _isCapturingStatement = false);
          return;
        }
      }
      await SharePlus.instance.share(ShareParams(text: caption));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hesap özeti paylaşım için hazırlandı.')),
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
                  color: (isPro ? theme.primary : theme.secondary)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPro ? 'KURUMSAL PRO' : 'STANDART',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: isPro ? theme.primary : theme.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'İnsan Kaynakları ve muhasebe departmanlarına ibraz edilebilecek Türkçe karakterli, imza alanlı resmi A4 cetvel ve Excel tablosu.',
            style: TextStyle(fontSize: 12, color: theme.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      _generateAndPreviewPdf(context, summary, monthName),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 17),
                  label: const Text(
                    'A4 PDF Puantaj',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (!isPro) {
                      widget.onOpenPaywall();
                      return;
                    }
                    _exportExcelCsv(context, monthName);
                  },
                  icon: Icon(
                    isPro
                        ? Icons.table_chart_outlined
                        : Icons.lock_outline_rounded,
                    size: 16,
                    color: isPro ? theme.primary : theme.secondary,
                  ),
                  label: Text(
                    isPro ? 'Excel (.CSV)' : 'Excel (PRO)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _exportExcelCsv(BuildContext context, String monthName) async {
    HapticFeedback.mediumImpact();
    final csv = widget.controller.exportPeriodCsvForExcel();
    await Clipboard.setData(ClipboardData(text: csv));
    final bytes = Uint8List.fromList(utf8.encode(csv));
    final fname = 'Puantaj_${monthName}_${widget.controller.selectedYear}.csv';
    final directDownloaded = PlatformBridge.downloadBytesAsFile(
      bytes: bytes,
      fileName: fname,
      mimeType: 'text/csv;charset=utf-8',
    );
    if (!directDownloaded) {
      final file = XFile.fromData(
        bytes,
        mimeType: 'text/csv',
        name: fname,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          text:
              '$monthName ${widget.controller.selectedYear} Resmi Excel Puantaj Tablosu',
        ),
      );
    }
    widget.controller.dispatchRealNotification(
      title: widget.controller
          .trEn('Excel Puantaj İndirildi', 'Excel Timesheet Downloaded'),
      body: fname,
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
              Text(
                'Brüt: ${formatTL(_calcGrossInput, decimals: 0)}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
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
              Text('Giydirilmiş Brüt Ücret:',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary)),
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
              Text('Hizmet Süresi:',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary)),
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
                Column(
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
                Column(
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
              Text('Son 4 Ay Ortalama Brüt:',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary)),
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
                Column(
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
                Column(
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
              Text('Brüt Ücret:',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary)),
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
              Text('Rapor Süresi (İlk 2 gün hariç):',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary)),
              Text('$_sickReportDays Gün (${sick.payableDays} gün ödenir)',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: theme.textPrimary)),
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
                Text(
                  'Tahmini SGK Rapor Ödeneği:',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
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

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pdfTheme,
        build: (pw.Context ctx) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  safeTxt('AYLIK PUANTAJ VE FAZLA ÇALIŞMA EKSTRESİ'),
                  style: pw.TextStyle(
                      fontSize: 15, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(safeTxt('$monthName ${ctrl.selectedYear}')),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(safeTxt(
              'Personel: ${settings.fullName}  |  Hesap / İş Yeri: ${settings.activeWorkplace.name}')),
          pw.Text(safeTxt(
              'Fiili Gün: ${summary.workedDays}  |  Fazla Çalışma: +${summary.overtimeHours.toStringAsFixed(1)} Saat  |  Ek Hakediş: ${summary.totalExtraEarnings.toStringAsFixed(2)} TL  |  Net Toplam: ${summary.netTakeHome.toStringAsFixed(2)} TL')),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: [
              safeTxt('Tarih'),
              safeTxt('Vardiya'),
              safeTxt('Mesai (Saat)'),
              safeTxt('Katsayı'),
              safeTxt('Ek Prim'),
              safeTxt('Açıklama'),
            ],
            data: [
              for (final e in monthEntries)
                [
                  e.dateKey,
                  safeTxt(e.shift.label),
                  e.overtimeHours.toStringAsFixed(1),
                  '${e.multiplier}x',
                  e.bonusAmount > 0
                      ? '${e.bonusAmount.toStringAsFixed(0)} TL'
                      : '-',
                  safeTxt(e.note),
                ],
            ],
          ),
          pw.SizedBox(height: 32),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(safeTxt('Personel İmza:')),
                  pw.SizedBox(height: 28),
                  pw.Text('______________________'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(safeTxt('Birim Yöneticisi / İK Onay:')),
                  pw.SizedBox(height: 28),
                  pw.Text('______________________'),
                ],
              ),
            ],
          ),
          if (!settings.hasActivePro) ...[
            pw.SizedBox(height: 24),
            pw.Divider(),
            pw.Text(
              safeTxt(
                  'Kuzey Studio Finansal Teknolojiler • Mesai & Maaş 2027 sistemi ile oluşturulmuştur.'),
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (_) async => doc.save(),
      name: 'Puantaj_${monthName}_${ctrl.selectedYear}.pdf',
    );
  }
}
