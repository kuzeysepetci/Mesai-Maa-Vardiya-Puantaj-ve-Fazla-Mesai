import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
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
  double _calcGrossInput = 58000;
  double _severanceGross = 55000;
  double _severanceYears = 4.5;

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      children: [
        _buildWrappedViralStoryCard(context, theme, summary, monthName),
        const SizedBox(height: 16),
        _buildPdfExportCard(context, theme, summary, monthName),
        const SizedBox(height: 16),
        _buildFreeTimeConverterCard(theme, summary),
        const SizedBox(height: 16),
        _buildGrossToNetToolCard(theme, singleMonthNet),
        const SizedBox(height: 16),
        _buildSeveranceToolCard(theme, sev),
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
    final coffees = (summary.totalExtraEarnings / 135.0).floor();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B0764), Color(0xFF1E1B4B), Color(0xFF064E3B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE879F9), width: 1.3),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD54F)),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Bu ay tam +${summary.overtimeHours.toStringAsFixed(1)} saat fazla mesai yaptın!',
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
              _storyStatPill(
                  '💰 Ek Mesai', '+${formatTL(summary.totalExtraEarnings, decimals: 0)}'),
              _storyStatPill(
                  '💵 Alım Gücü', '\$${usd.toStringAsFixed(0)} USD'),
              _storyStatPill('🌙 Gece Vardiyası', '${summary.nightShiftCount} Kez'),
              _storyStatPill('☕ Kahve Endeksi', '$coffees Bardak'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00E676),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    final shareText =
                        '🔥 $monthName ${ctrl.selectedYear} Mesai Wrapped Özeti!\n'
                        '⏱ Fazla Mesai: +${summary.overtimeHours.toStringAsFixed(1)} Saat\n'
                        '💸 Sadece Ek Kazanç: +${formatTL(summary.totalExtraEarnings, decimals: 0)}\n'
                        '☕ Kahve Karşılığı: $coffees Kahve\n'
                        '📲 Sen de mesaini kuruşu kuruşuna hesapla: Mesai & Maaş 2027';
                    SharePlus.instance.share(ShareParams(text: shareText));
                  },
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text(
                    'Story / WhatsApp Paylaş',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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

  Widget _buildPdfExportCard(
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
              Icon(Icons.picture_as_pdf_rounded, color: theme.danger, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'İK\'ya Hazır İmzalı Resmi Puantaj PDF',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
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
                  isPro ? 'FİLİGRANSIZ PRO' : 'ÜCRETSİZ (FİLİGRANLI)',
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
            'İş yeri muhasebesine veya İK\'ya sunabileceğin imzalı aylık vardiya ve fazla mesai dökümü oluşturur.',
            style: TextStyle(fontSize: 12, color: theme.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      _generateAndPreviewPdf(context, summary, monthName),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text(
                    'PDF Puantaj Oluştur & Yazdır',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if (!isPro) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: widget.onOpenPaywall,
                  child: const Text('Filigranı Kaldır'),
                ),
              ],
            ],
          ),
        ],
      ),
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
          CircleAvatar(
            radius: 22,
            backgroundColor: theme.primary.withValues(alpha: 0.16),
            child:
                Icon(Icons.beach_access_rounded, color: theme.primary, size: 22),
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

  Future<void> _generateAndPreviewPdf(
    BuildContext context,
    MonthlySummary summary,
    String monthName,
  ) async {
    final ctrl = widget.controller;
    final settings = ctrl.settings;
    final doc = pw.Document();

    final prefix =
        '${ctrl.selectedYear}-${ctrl.selectedMonth.toString().padLeft(2, '0')}-';
    final monthEntries = ctrl.entries.values
        .where((e) =>
            e.dateKey.startsWith(prefix) &&
            (e.overtimeHours > 0 || e.shift != ShiftType.none || e.bonusAmount > 0))
        .toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    // ASCII güvenli PDF metin dönüştürücü (varsayılan PDF fontunda Türkçe karakter bozulmasını önler)
    String trSafe(String input) {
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

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context ctx) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  trSafe('AYLIK PUANTAJ VE FAZLA MESAI CETVELI'),
                  style: pw.TextStyle(
                      fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(trSafe('$monthName ${ctrl.selectedYear}')),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(trSafe(
              'Personel: ${settings.fullName} (${settings.jobTitle})')),
          pw.Text(trSafe(
              'Toplam Fazla Mesai: ${summary.overtimeHours.toStringAsFixed(1)} Saat  |  Ek Kazanc: ${summary.totalExtraEarnings.toStringAsFixed(2)} TL  |  Toplam Net: ${summary.netTakeHome.toStringAsFixed(2)} TL')),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headers: ['Tarih', 'Vardiya', 'Mesai (Saat)', 'Katsayi', 'Not'],
            data: [
              for (final e in monthEntries)
                [
                  e.dateKey,
                  trSafe(e.shift.label),
                  e.overtimeHours.toStringAsFixed(1),
                  '${e.multiplier}x',
                  trSafe(e.note),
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
                  pw.Text('Personel Imza:'),
                  pw.SizedBox(height: 28),
                  pw.Text('______________________'),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Birim Amiri / IK Onay:'),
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
              'Olusturan Uygulama: Mesai & Maas: Vardiya, Puantaj Takip 2027 (Ucretsiz Surum)',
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
