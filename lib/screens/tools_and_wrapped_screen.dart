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
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';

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
  final GlobalKey _wrappedCardBoundaryKey = GlobalKey();
  bool _isCapturingStory = false;

  double _calcGrossInput = 58000;
  double _severanceGross = 55000;
  double _severanceYears = 4.5;

  // Faz 2 Ek ASO Araçları: İşsizlik Maaşı & Rapor Parası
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      children: [
        _buildWrappedViralStoryCard(context, theme, summary, monthName),
        const SizedBox(height: 16),
        _buildPdfAndExcelExportCard(context, theme, summary, monthName),
        const SizedBox(height: 16),
        _buildFreeTimeConverterCard(theme, summary),
        const SizedBox(height: 16),
        _buildGrossToNetToolCard(theme, singleMonthNet),
        const SizedBox(height: 16),
        _buildSeveranceToolCard(theme, sev),
        const SizedBox(height: 16),
        _buildUnemploymentToolCard(theme, unemp),
        const SizedBox(height: 16),
        _buildSickLeavePayToolCard(theme, sick),
      ],
    );
  }

  Widget _buildWrappedViralStoryCard(
    BuildContext context,
    AppThemePreset theme,
    MonthlySummary summary,
    String monthName,
  ) {
    final ctrl = widget.controller;
    final usd = ctrl.market.usdTry > 0
        ? summary.netTakeHome / ctrl.market.usdTry
        : 0.0;
    final gold = ctrl.market.gramGoldTry > 0
        ? summary.netTakeHome / ctrl.market.gramGoldTry
        : 0.0;
    final coffees = (summary.totalExtraEarnings / 135.0).floor();

    return Column(
      children: [
        RepaintBoundary(
          key: _wrappedCardBoundaryKey,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF3B0764),
                  Color(0xFF1E1B4B),
                  Color(0xFF064E3B)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE879F9), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFA855F7).withValues(alpha: 0.28),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE879F9).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '🔥 MESAİ WRAPPED • $monthName ${ctrl.selectedYear}'
                            .toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFFF5D0FE),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      'Mesai & Maaş 2027',
                      style: TextStyle(
                        color: Color(0xFF69F0AE),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Bu ay tam +${summary.overtimeHours.toStringAsFixed(1)} saat fazla mesai yaptım!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _storyStatPill('💰 Ek Mesai Kazancı',
                        '+${formatTL(summary.totalExtraEarnings, decimals: 0)}'),
                    _storyStatPill(
                        '💵 Dolar Gücü', '\$${usd.toStringAsFixed(0)} USD'),
                    _storyStatPill(
                        '🪙 Altın Gücü', '${gold.toStringAsFixed(1)} Gr Altın'),
                    _storyStatPill('☕ Kahve Endeksi', '$coffees Bardak'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF00E676),
                  foregroundColor: Colors.black,
                ),
                onPressed: _isCapturingStory
                    ? null
                    : () => _shareWrappedAsPngImage(
                          context,
                          summary: summary,
                          monthName: monthName,
                          coffees: coffees,
                        ),
                icon: _isCapturingStory
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.image_rounded, size: 18),
                label: const Text(
                  'PNG Story Görseli İndir / Paylaş',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _shareWrappedAsPngImage(
    BuildContext context, {
    required MonthlySummary summary,
    required String monthName,
    required int coffees,
  }) async {
    setState(() => _isCapturingStory = true);
    try {
      HapticFeedback.mediumImpact();
      final boundary = _wrappedCardBoundaryKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      final caption =
          '🔥 $monthName ${widget.controller.selectedYear} Mesai Wrapped! '
          '+${summary.overtimeHours.toStringAsFixed(1)} Saat Fazla Mesai = '
          '+${formatTL(summary.totalExtraEarnings, decimals: 0)} ($coffees Kahve ☕) '
          '#MesaiWrapped #MesaiVeMaas2027';

      if (boundary != null) {
        final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final pngBytes = byteData.buffer.asUint8List();
          final xFile = XFile.fromData(
            pngBytes,
            mimeType: 'image/png',
            name:
                'Mesai_Wrapped_${monthName}_${widget.controller.selectedYear}.png',
          );
          await SharePlus.instance.share(
            ShareParams(
              files: [xFile],
              text: caption,
            ),
          );
          setState(() => _isCapturingStory = false);
          return;
        }
      }
      await SharePlus.instance.share(ShareParams(text: caption));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Story özeti paylaşım için hazırlandı!')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturingStory = false);
      }
    }
  }

  Widget _storyStatPill(String title, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            val,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13.5,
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
              Icon(Icons.description_rounded, color: theme.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'İK\'ya Hazır Resmi PDF & Excel (.CSV) Puantaj',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isPro ? theme.primary : theme.secondary)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isPro ? 'FİLİGRANSIZ PRO' : 'ÜCRETSİZ',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: isPro ? theme.primary : theme.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Muhasebe ve İK departmanına teslim edebileceğin Türkçe karakterli imzalı A4 PDF veya doğrudan Excel\'de açılan tablo çıktısı.',
            style: TextStyle(fontSize: 12, color: theme.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      _generateAndPreviewPdf(context, summary, monthName),
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text(
                    'İmzalı PDF İndir',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _exportExcelCsv(context, monthName),
                  icon: const Icon(Icons.table_view_rounded, size: 18),
                  label: const Text(
                    'Excel (.CSV) İndir',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          if (!isPro) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.onOpenPaywall,
                child: const Text(
                  'PDF altındaki uygulama imzasını (filigranı) kaldırmak için PRO\'yu aç →',
                  style: TextStyle(fontSize: 11.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _exportExcelCsv(BuildContext context, String monthName) async {
    HapticFeedback.mediumImpact();
    final csv = widget.controller.exportPeriodCsvForExcel();
    await Clipboard.setData(ClipboardData(text: csv));
    final bytes = Uint8List.fromList(utf8.encode(csv));
    final file = XFile.fromData(
      bytes,
      mimeType: 'text/csv',
      name: 'Puantaj_${monthName}_${widget.controller.selectedYear}.csv',
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        text: '$monthName ${widget.controller.selectedYear} Excel Puantaj Tablosu',
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Excel (.CSV) puantaj tablosu oluşturuldu ve panoya da kopyalandı! 📊'),
        ),
      );
    }
  }

  Widget _buildFreeTimeConverterCard(
      AppThemePreset theme, MonthlySummary summary) {
    final freeHours = summary.freeTimeEquivalentHours;
    final freeDays = freeHours / 7.5;
    return StyledCard(
      theme: theme,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: theme.primary.withValues(alpha: 0.16),
            child: Icon(Icons.beach_access_rounded,
                color: theme.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '4857 m.41 Serbest Zaman Hakkın',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Mesai ücreti yerine zamlı izin istersen: ${freeHours.toStringAsFixed(1)} saat (≈ ${freeDays.toStringAsFixed(1)} tam iş günü) ücretli izin hakkın var.',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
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
            '2027 Brütten Nete Hızlı Maaş Çevirici',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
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
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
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
            '2027 Kıdem & İhbar Tazminatı Hesaplayıcı',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Giydirilmiş Brüt Maaş:',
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
              Text('Çalışma Süresi:',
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
              borderRadius: BorderRadius.circular(14),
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
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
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
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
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
            '2027 İşsizlik Maaşı Hesaplayıcı (İŞKUR Tavan Korumalı)',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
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
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aylık Net İşsizlik Maaşı',
                        style: TextStyle(
                            fontSize: 11, color: theme.textSecondary)),
                    Text(
                      formatTL(unemp.monthlyBenefitNet, decimals: 0),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: theme.primary,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${unemp.durationMonths} Ay Toplam Ödeme',
                        style: TextStyle(
                            fontSize: 11, color: theme.textSecondary)),
                    Text(
                      formatTL(unemp.totalPayout, decimals: 0),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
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
                  '2027 SGK Rapor Parası (İş Göremezlik) Hesabı',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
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
              Text('Brüt Maaş:',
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
              Text('Rapor Süresi (İlk 2 gün SGK ödemez):',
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
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'PTT / Hesaba Yatacak Rapor Parası:',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
                Text(
                  formatTL(sick.totalAllowance, decimals: 0),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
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
                  safeTxt('AYLIK PUANTAJ VE FAZLA MESAİ CETVELİ'),
                  style: pw.TextStyle(
                      fontSize: 15, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(safeTxt('$monthName ${ctrl.selectedYear}')),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(safeTxt(
              'Personel: ${settings.fullName}  |  İş Yeri: ${settings.activeWorkplace.name}')),
          pw.Text(safeTxt(
              'Çalışılan Gün: ${summary.workedDays}  |  Fazla Mesai: +${summary.overtimeHours.toStringAsFixed(1)} Saat  |  Ek Kazanç: ${summary.totalExtraEarnings.toStringAsFixed(2)} TL  |  Toplam Net: ${summary.netTakeHome.toStringAsFixed(2)} TL')),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: [
              safeTxt('Tarih'),
              safeTxt('Vardiya'),
              safeTxt('Mesai (Saat)'),
              safeTxt('Katsayı'),
              safeTxt('Ek Prim'),
              safeTxt('Açıklama / Not'),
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
                  pw.Text(safeTxt('Birim Amiri / İK Onay:')),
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
                  'Bu resmi puantaj tablosu "Mesai & Maaş: Vardiya, Puantaj 2027" uygulaması ile oluşturulmuştur.'),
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
