import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/work_models.dart';
import '../services/monetization_service.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../services/safe_share_helper.dart';
import '../services/xlsx_exporter.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/app_toast.dart';
import '../widgets/brand_logo.dart';
import '../widgets/smart_review_sheet.dart';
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
  void initState() {
    super.initState();
    MonetizationService.instance.ensureRewardedAdPreloaded();
  }

  /// Yapay yer tutucu ("Çalışan Profili" / "Ana İş Yerim") yerine resmi boş çizgi üretir
  static bool _isPlaceholderName(String raw) {
    final v = raw.trim().toLowerCase();
    return v.isEmpty ||
        v == 'çalışan profili' ||
        v == 'calisan profili' ||
        v == 'örnek çalışan';
  }

  static bool _isPlaceholderWorkplace(String raw) {
    final v = raw.trim().toLowerCase();
    return v.isEmpty || v == 'ana iş yerim' || v == 'ana is yerim';
  }

  /// Türk para formatı: 55.555,00 ₺ (unicode destekliyse ₺, yoksa TL)
  static String _fmtTrCurrency(
    double amount, {
    int decimals = 2,
    bool unicode = true,
  }) {
    final safe = (amount.isNaN || amount.isInfinite) ? 0.0 : amount;
    final neg = safe < 0;
    final fixed = safe.abs().toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final fromRight = intPart.length - i;
      if (i > 0 && fromRight % 3 == 0) buf.write('.');
      buf.write(intPart[i]);
    }
    final decPart = decimals > 0 && parts.length > 1 ? ',${parts[1]}' : '';
    final sym = unicode ? '₺' : 'TL';
    return '${neg ? "-" : ""}${buf.toString()}$decPart $sym';
  }

  void _showQuickDocumentIdentityDialog(BuildContext context) {
    final ctrl = widget.controller;
    final s = ctrl.settings;
    final theme = ctrl.currentTheme;
    final nameCtrl = TextEditingController(
      text: _isPlaceholderName(s.fullName) ? '' : s.fullName,
    );
    final wpCtrl = TextEditingController(
      text: _isPlaceholderWorkplace(s.activeWorkplace.name)
          ? ''
          : s.activeWorkplace.name,
    );
    final deptCtrl = TextEditingController(text: s.department);
    final empCtrl = TextEditingController(text: s.employeeId);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(ctx).viewInsets.bottom +
                MediaQuery.of(ctx).viewPadding.bottom +
                16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: theme.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Belgede Görünecek Bilgiler',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'PDF, Excel ve PNG puantaj belgelerinin resmi antetine yansıyacak personel bilgileri.',
                            style: TextStyle(
                              fontSize: 11.8,
                              color: theme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_rounded,
                          size: 20, color: theme.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Ad Soyad',
                    hintText: 'Örn. Ahmet Yılmaz',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: wpCtrl,
                  decoration: const InputDecoration(
                    labelText: 'İş Yeri / Firma Adı',
                    hintText: 'Örn. Anadolu Üretim A.Ş.',
                    prefixIcon: Icon(Icons.business_outlined, size: 19),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: deptCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Departman',
                          prefixIcon:
                              Icon(Icons.apartment_outlined, size: 18),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: empCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Sicil No',
                          prefixIcon: Icon(Icons.badge_outlined, size: 18),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      final nextName = nameCtrl.text.trim();
                      final nextWp = wpCtrl.text.trim();
                      final updatedWorkplaces = s.workplaces.map((w) {
                        if (w.id == s.activeWorkplaceId && nextWp.isNotEmpty) {
                          return WorkplaceProfile(
                            id: w.id,
                            name: nextWp,
                            workMode: w.workMode,
                            baseNetSalary: w.baseNetSalary,
                            dailyWage: w.dailyWage,
                            monthlyAllowances: w.monthlyAllowances,
                          );
                        }
                        return w;
                      }).toList();
                      ctrl.updateSettings(
                        s.copyWith(
                          fullName: nextName,
                          workplaces: updatedWorkplaces,
                          department: deptCtrl.text.trim(),
                          employeeId: empCtrl.text.trim(),
                        ),
                        protectHistoryOnRaise: false,
                      );
                      Navigator.pop(ctx);
                      AppToast.show(
                        context,
                        title: 'Belge Bilgileri Güncellendi',
                        message:
                            'Yeni personel ve iş yeri bilgileri PNG, PDF ve Excel çıktısına uygulandı.',
                        type: AppToastType.success,
                      );
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Kaydet ve Belgeye Uygula',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
              _buildAnnualProReportCard(context, theme),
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
                    t('Vardiya Özeti Paylaş', 'Share Roster Summary'),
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
    final isCleanExport = ctrl.settings.hasActivePro ||
        ctrl.settings.freeWatermarkFreeExports > 0;
    final currentTaxBracket = summary.taxBracketPercent;
    final createdDateStr = PayrollEngine2027.formatTrDate(DateTime.now());
    final periodRangeTr =
        '${PayrollEngine2027.formatTrDate(summary.periodStart)} – ${PayrollEngine2027.formatTrDate(summary.periodEnd)}';
    final deptInfo = [
      if (ctrl.settings.department.trim().isNotEmpty)
        ctrl.settings.department.trim(),
      if (ctrl.settings.employeeId.trim().isNotEmpty)
        'Sicil: ${ctrl.settings.employeeId.trim()}',
    ].join(' • ');
    final docCode =
        'KS-${ctrl.selectedYear}${ctrl.selectedMonth.toString().padLeft(2, "0")}-${summary.workedDays}';

    Widget kpiChip(String label, String value, Color accent) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 8.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget blockHeader(String title) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFF0B4F9F),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF08203E),
                  fontSize: 10.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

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
                            '$monthName ${ctrl.selectedYear}  •  ${ctrl.settings.activeWorkplace.name}  •  ${ctrl.settings.effectiveOccupationLabel}',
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
          const SizedBox(height: 12),
          // Hızlı Belge Kimlik Düzenleme Şeridi (Ad Soyad / İş Yeri tek dokunuş)
          StyledCard(
            theme: theme,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            onTap: () => _showQuickDocumentIdentityDialog(context),
            child: Row(
              children: [
                Icon(Icons.badge_outlined, color: theme.primary, size: 18),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belgede Görünecek Ad Soyad / İş Yeri',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.2,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      Text(
                        _isPlaceholderName(ctrl.settings.fullName)
                            ? 'Boş imza çizgisi (Düzenlemek için dokun)'
                            : '${ctrl.settings.fullName} • ${ctrl.settings.activeWorkplace.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.8,
                          color: theme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Düzenle',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: theme.primary,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded,
                    size: 16, color: theme.primary),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 2. DİKEY, WHATSAPP & TELEFON DOSTU 3x HD KURUMSAL BORDRO & PUANTAJ BELGESİ
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: RepaintBoundary(
                key: _statementCardBoundaryKey,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: const Color(0xFFCBD5E1), width: 1.2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: Stack(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1) KESKİN KURUMSAL ANTRASİT BAŞLIK ŞERİDİ (Kutu içinde kutu yok)
                            Container(
                              padding:
                                  const EdgeInsets.fromLTRB(15, 12, 15, 11),
                              color: const Color(0xFF0F172A),
                              child: Row(
                                children: [
                                  const BrandLogoMark(
                                    size: 26,
                                    primary: Color(0xFF10E898),
                                    secondary: Color(0xFF38BDF8),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            'AYLIK PUANTAJ VE BORDRO ÖZETİ',
                                            maxLines: 1,
                                            softWrap: false,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.2,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 1.5),
                                        Text(
                                          'Dönem: $periodRangeTr',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF94A3B8),
                                            fontSize: 9.6,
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
                                        docCode,
                                        style: const TextStyle(
                                          color: Color(0xFF6EE7B7),
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        createdDateStr,
                                        style: const TextStyle(
                                          color: Color(0xFFCBD5E1),
                                          fontSize: 8.8,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // 1B) 3 SÜTUNLU AÇIK ZEMİNLİ KURUMSAL BİLGİ BANDI (AD SOYAD | MESLEK | İŞ YERİ)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 9),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF8FAFC),
                                border: Border(
                                  bottom: BorderSide(
                                    color: Color(0xFFE2E8F0),
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'AD SOYAD',
                                          style: TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 7.8,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        if (_isPlaceholderName(
                                            ctrl.settings.fullName))
                                          Container(
                                            margin:
                                                const EdgeInsets.only(top: 8),
                                            height: 1,
                                            width: 72,
                                            color: const Color(0xFF94A3B8),
                                          )
                                        else
                                          Text(
                                            ctrl.settings.fullName.trim(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFF0F172A),
                                              fontSize: 10.2,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 26,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'MESLEK / BİRİM',
                                          style: TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 7.8,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          deptInfo.isNotEmpty
                                              ? '${ctrl.settings.effectiveOccupationLabel} • $deptInfo'
                                              : ctrl.settings
                                                  .effectiveOccupationLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF0F172A),
                                            fontSize: 10.0,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 26,
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'İŞ YERİ / FİRMA',
                                          style: TextStyle(
                                            color: Color(0xFF64748B),
                                            fontSize: 7.8,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.4,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        if (_isPlaceholderWorkplace(
                                            ctrl.settings.activeWorkplace.name))
                                          Container(
                                            margin:
                                                const EdgeInsets.only(top: 8),
                                            height: 1,
                                            width: 72,
                                            color: const Color(0xFF94A3B8),
                                          )
                                        else
                                          Text(
                                            ctrl.settings.activeWorkplace.name
                                                .trim(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFF0F172A),
                                              fontSize: 10.0,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // 2) 4'LÜ KPI ÖZET ŞERİDİ (Takvimle %100 Birebir Tutarlı)
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(14, 12, 14, 4),
                              child: Row(
                                children: [
                                  kpiChip('Fiili Gün', '${summary.workedDays}G',
                                      const Color(0xFF08203E)),
                                  const SizedBox(width: 6),
                                  kpiChip(
                                      'Fazla Mesai',
                                      '+${summary.overtimeHours.toStringAsFixed(1)}s',
                                      const Color(0xFF0B4F9F)),
                                  const SizedBox(width: 6),
                                  kpiChip(
                                      'Gece / UBGT',
                                      summary.publicHolidayWorkedCount > 0
                                          ? '${summary.nightShiftCount}G / ${summary.publicHolidayWorkedCount}U'
                                          : '${summary.nightShiftCount}G',
                                      const Color(0xFF6D28D9)),
                                  const SizedBox(width: 6),
                                  kpiChip(
                                      'İzin / Tatil',
                                      '${summary.totalLeaveAndOffDays}G',
                                      const Color(0xFF059669)),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 3),
                              child: Text(
                                'Dağılım: Gündüz ${summary.morningCount}G • Akşam ${summary.eveningCount}G • Gece ${summary.nightShiftCount}G • Tatil/İzin ${summary.totalLeaveAndOffDays}G${summary.publicHolidayOffCount > 0 ? " (${summary.publicHolidayOffCount} Resmi)" : ""}${summary.publicHolidayWorkedCount > 0 ? " • UBGT ${summary.publicHolidayWorkedCount}G" : ""} (Toplam ${summary.totalDaysInPeriod}G)',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 9.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            // 3) ÇİFT BLOKLU FİNANSAL TABLO (Hakedişler + Yasal Kesintiler)
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 10, 16, 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  blockHeader('HAKEDİŞLER'),
                                  _officialVoucherRow(
                                    'Ana Maaş / Baz Hakediş',
                                    formatTL(summary.baseEarnings,
                                        masked: masked),
                                  ),
                                  _officialVoucherRow(
                                    'Fazla Çalışma (${ctrl.settings.weekdayMultiplier}x • +${summary.overtimeHours.toStringAsFixed(1)}s)',
                                    '+${formatTL(summary.overtimePay, masked: masked)}',
                                    valColor: const Color(0xFF0B4F9F),
                                  ),
                                  _officialVoucherRow(
                                    'Resmi Tatil (UBGT ${ctrl.settings.holidayMultiplier}x) & Gece Farkı',
                                    '+${formatTL(summary.holidayExtraPay + summary.nightShiftBonusPay, masked: masked)}',
                                    valColor: const Color(0xFF0B4F9F),
                                  ),
                                  _officialVoucherRow(
                                    'Yol, Yemek, Prim & Özel Eklemeler',
                                    '+${formatTL(summary.allowances + summary.totalBonuses, masked: masked)}',
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Divider(
                                        height: 1, color: Color(0xFFE2E8F0)),
                                  ),
                                  blockHeader(
                                      'YASAL KESİNTİLER & 2027 VERGİ ÖZETİ'),
                                  _officialVoucherRow(
                                    'Tahmini Aylık Brüt Ücret',
                                    formatTL(summary.estimatedGross,
                                        masked: masked),
                                    valColor: const Color(0xFF334155),
                                  ),
                                  _officialVoucherRow(
                                    'SGK İşçi (%14) + İşsizlik (%1)',
                                    formatTL(
                                      summary.sgkWorkerDeduction +
                                          summary.unemploymentDeduction,
                                      masked: masked,
                                    ),
                                    valColor: const Color(0xFF475569),
                                  ),
                                  _officialVoucherRow(
                                    'Gelir Vergisi (%$currentTaxBracket Dilim) + Damga',
                                    formatTL(
                                      summary.incomeTaxAfterExemption +
                                          summary.stampTaxAfterExemption,
                                      masked: masked,
                                    ),
                                    valColor: const Color(0xFF475569),
                                  ),
                                  if (summary.deductions > 0)
                                    _officialVoucherRow(
                                      'BES / Avans & Özel Kesintiler',
                                      '-${formatTL(summary.deductions, masked: masked)}',
                                      valColor: const Color(0xFFE11D48),
                                    ),
                                  const SizedBox(height: 12),
                                  // 4) VURGULU NET ÖDENECEK TOPLAM HAKEDİŞ ŞERİDİ
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF064E3B),
                                          Color(0xFF047857),
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'NET ÖDENECEK\nTOPLAM HAKEDİŞ',
                                            style: TextStyle(
                                              color: Color(0xFFD1FAE5),
                                              fontSize: 10.2,
                                              height: 1.25,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              formatTL(summary.netTakeHome,
                                                  masked: masked),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 19,
                                                fontWeight: FontWeight.w900,
                                                fontFeatures: [
                                                  FontFeature.tabularFigures()
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  // 5) DENGELİ İMZA & ONAY KUTULARI
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.all(9),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color:
                                                    const Color(0xFFE2E8F0)),
                                          ),
                                          child: const Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Çalışan İmzası',
                                                style: TextStyle(
                                                  color: Color(0xFF475569),
                                                  fontSize: 9.2,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              SizedBox(height: 18),
                                              Divider(
                                                  height: 1,
                                                  color: Color(0xFFCBD5E1)),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.all(9),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8FAFC),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color:
                                                    const Color(0xFFE2E8F0)),
                                          ),
                                          child: const Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'İK / Birim Onayı',
                                                style: TextStyle(
                                                  color: Color(0xFF475569),
                                                  fontSize: 9.2,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              SizedBox(height: 18),
                                              Divider(
                                                  height: 1,
                                                  color: Color(0xFFCBD5E1)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 9),
                                  Text(
                                    isCleanExport
                                        ? 'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesine göre farklılık gösterebilir.'
                                        : 'Mesai & Maaş 2027 ile oluşturuldu • Bilgilendirme amaçlı tahmini hesaptır.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 8.8,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // Zarif, düşük opaklıklı çapraz filigran (yalnızca ücretsiz sürümde, kaba uyarı kutusu yok)
                        if (!isCleanExport)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Center(
                                child: Transform.rotate(
                                  angle: -0.36,
                                  child: Text(
                                    'Mesai & Maaş 2027 • Önizleme',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: const Color(0xFF08203E)
                                          .withValues(alpha: 0.055),
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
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
            ),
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
                  onPressed: _isCapturingStatement
                      ? null
                      : () => _exportOfficialStatementPng(
                            context,
                            summary: summary,
                            monthName: monthName,
                            shareInsteadOfDownload: true,
                          ),
                  icon: _isCapturingStatement
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.ios_share_rounded, size: 16),
                  label: const Text(
                    'Paylaş',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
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
                            shareInsteadOfDownload: false,
                          ),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text(
                    'Kaydet (PNG)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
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
      final personLine = ctrl.settings.fullName.trim().isEmpty
          ? ctrl.settings.effectiveOccupationLabel
          : '${ctrl.settings.fullName.trim()} • ${ctrl.settings.activeWorkplace.name}';
      final caption =
          'RESMİ AYLIK HAKEDİŞ & PUANTAJ BELGESİ ($monthName ${ctrl.selectedYear})\n'
          'Personel: $personLine\n'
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
            final savedRes = await PlatformBridge.saveBytesToDevice(
              bytes: pngBytes,
              fileName: fname,
              mimeType: 'image/png',
            );
            String msg = savedRes.message;
            if (!savedRes.saved) {
              final res = await SafeShareHelper.shareBytes(
                bytes: pngBytes,
                fileName: fname,
                mimeType: 'image/png',
                subject: fname,
              );
              msg = res.message;
            }
            ctrl.markExportSucceeded();
            ctrl.dispatchRealNotification(
              title: usedOneTimeCredit
                  ? 'Filigransız Resmi PNG Kaydedildi'
                  : 'Resmi PNG Belge Kaydedildi',
              body: msg,
            );
            if (context.mounted) {
              AppToast.show(
                context,
                title: usedOneTimeCredit
                    ? 'Filigransız PNG Kaydedildi'
                    : 'PNG Belge Kaydedildi',
                message: msg,
                type: AppToastType.success,
              );
              await maybeShowSmartReviewSheet(context, ctrl);
            }
          } else {
            final res = await SafeShareHelper.shareBytes(
              bytes: pngBytes,
              fileName: fname,
              mimeType: 'image/png',
              text: caption,
              subject: fname,
            );
            ctrl.markExportSucceeded();
            ctrl.dispatchRealNotification(
              title: usedOneTimeCredit
                  ? 'Filigransız Paylaşım'
                  : 'Belge Paylaşımı',
              body: res.message,
            );
            if (context.mounted) {
              AppToast.show(
                context,
                title: 'Belge Paylaşımı',
                message: res.message,
                type: res.shared ? AppToastType.success : AppToastType.info,
              );
              if (res.shared) {
                await maybeShowSmartReviewSheet(context, ctrl);
              }
            }
          }
          return;
        }
      }
      await SafeShareHelper.shareText(text: caption);
    } catch (_) {
      if (context.mounted) {
        AppToast.show(
          context,
          title: 'Belge Hazırlandı',
          message: 'Resmi hesap belgesi dışa aktarıma hazırlandı.',
          type: AppToastType.info,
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
                ? 'PRO lisansınız aktif: Sınırsız filigransız kurumsal A4 PDF (gün gün puantajlı), 2 sekmeli gerçek Excel (.xlsx) ve 3x HD Dikey PNG hazır.'
                : (credits > 0
                    ? '$credits adet tek seferlik filigransız çıktı hakkınız aktif! Bir sonraki PDF, Excel (.xlsx) veya PNG paylaşımınız tamamen filigransız alınacaktır.'
                    : 'Standart sürümde belgelerde zarif önizleme filigranı bulunur. Tek seferlik filigransız çıktı için kısa ödüllü video izleyebilir veya PRO ile sınırsız kaldırabilirsiniz.'),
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
                  onPressed: () => _generateAndPreviewPdf(
                    context,
                    summary,
                    monthName,
                    shareDirectly: false,
                  ),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text(
                    'Resmi A4 PDF',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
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
                  onPressed: () => _exportExcelXlsx(
                    context,
                    summary,
                    monthName,
                    shareInsteadOfSave: false,
                  ),
                  icon: Icon(
                    Icons.table_chart_outlined,
                    size: 16,
                    color: theme.primary,
                  ),
                  label: const Text(
                    'Excel (.xlsx)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 9),
                  ),
                  onPressed: () => _generateAndPreviewPdf(
                    context,
                    summary,
                    monthName,
                    shareDirectly: true,
                  ),
                  icon: const Icon(Icons.ios_share_rounded, size: 14),
                  label: const Text(
                    'PDF Paylaş',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 9),
                  ),
                  onPressed: () => _exportExcelXlsx(
                    context,
                    summary,
                    monthName,
                    shareInsteadOfSave: true,
                  ),
                  icon: const Icon(Icons.ios_share_rounded, size: 14),
                  label: const Text(
                    'Excel Paylaş',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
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

  /// PRO Özellik: Tek Tıkla 12 Aylık Yıllık Toplu Özet Raporu (PDF & Excel)
  Widget _buildAnnualProReportCard(
    BuildContext context,
    AppThemePreset theme,
  ) {
    final ctrl = widget.controller;
    final isPro = ctrl.settings.hasActivePro;
    return StyledCard(
      theme: theme,
      borderColor: theme.secondary.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_rounded,
                  color: theme.secondary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${ctrl.selectedYear} Yıllık Toplu Özet Raporu (12 Ay)',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: theme.secondary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPro ? 'PRO AKTİF' : 'PRO',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: theme.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Ocak–Aralık arası tüm 12 ayın fiili gün, fazla mesai, vergi dilimi ve toplam net kazancını tek belgede İK veya muhasebe için üretin.',
            style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 11),
                  ),
                  onPressed: () {
                    if (!isPro) {
                      showProPaywallModal(
                        context,
                        ctrl,
                        contextTitle: '12 Aylık Yıllık Toplu Rapor (PRO)',
                        contextBenefit:
                            'Tüm yılın bordro, fazla mesai ve vergi dökümünü tek tıkla kurumsal A4 PDF ve Excel (.xlsx) olarak çıkar.',
                      );
                      return;
                    }
                    _generateAnnual12MonthPdf(context);
                  },
                  icon: Icon(
                    isPro ? Icons.picture_as_pdf_rounded : Icons.lock_outline,
                    size: 15,
                  ),
                  label: const Text(
                    '12 Aylık PDF',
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
                        horizontal: 10, vertical: 11),
                  ),
                  onPressed: () {
                    if (!isPro) {
                      showProPaywallModal(
                        context,
                        ctrl,
                        contextTitle: '12 Aylık Yıllık Toplu Rapor (PRO)',
                        contextBenefit:
                            'Tüm yılın bordro, fazla mesai ve vergi dökümünü tek tıkla kurumsal A4 PDF ve Excel (.xlsx) olarak çıkar.',
                      );
                      return;
                    }
                    _exportAnnual12MonthXlsx(context);
                  },
                  icon: Icon(
                    isPro ? Icons.table_view_rounded : Icons.lock_outline,
                    size: 15,
                    color: theme.primary,
                  ),
                  label: const Text(
                    '12 Aylık Excel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _exportExcelXlsx(
    BuildContext context,
    MonthlySummary summary,
    String monthName, {
    required bool shareInsteadOfSave,
  }) async {
    HapticFeedback.mediumImpact();
    final ctrl = widget.controller;
    final bool cleanExport =
        ctrl.settings.hasActivePro || ctrl.consumeWatermarkFreeExportIfAvailable();
    final xlsxBytes = XlsxExporter.buildMonthlyPuantajXlsx(
      year: ctrl.selectedYear,
      month: ctrl.selectedMonth,
      settings: ctrl.settings,
      summary: summary,
      entries: ctrl.entries,
      remoteHolidays: ctrl.remoteHolidays,
      isCleanExport: cleanExport,
    );
    final fname = 'Puantaj_${monthName}_${ctrl.selectedYear}.xlsx';
    const xlsxMime =
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

    String msg;
    if (!shareInsteadOfSave) {
      final saved = await PlatformBridge.saveBytesToDevice(
        bytes: xlsxBytes,
        fileName: fname,
        mimeType: xlsxMime,
      );
      msg = saved.message;
      if (!saved.saved) {
        final res = await SafeShareHelper.shareBytes(
          bytes: xlsxBytes,
          fileName: fname,
          mimeType: xlsxMime,
          text: '$monthName ${ctrl.selectedYear} Resmi 2 Sekmeli Excel Puantaj (.xlsx)',
        );
        msg = res.message;
      }
    } else {
      final res = await SafeShareHelper.shareBytes(
        bytes: xlsxBytes,
        fileName: fname,
        mimeType: xlsxMime,
        text: '$monthName ${ctrl.selectedYear} Resmi 2 Sekmeli Excel Puantaj (.xlsx)',
        subject: fname,
      );
      msg = res.message;
    }

    ctrl.markExportSucceeded();
    ctrl.dispatchRealNotification(
      title: ctrl.trEn('Excel (.xlsx) Hazır', 'Excel (.xlsx) Ready'),
      body: msg,
    );
    if (context.mounted) {
      AppToast.show(
        context,
        title: 'Excel (.xlsx) Hazır',
        message: msg,
        type: AppToastType.success,
      );
      await maybeShowSmartReviewSheet(context, ctrl);
    }
  }

  Future<void> _exportAnnual12MonthXlsx(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final ctrl = widget.controller;
    final annual = ctrl.calculateAnnualSummaries(ctrl.selectedYear);
    final bytes = XlsxExporter.buildAnnual12MonthXlsx(
      year: ctrl.selectedYear,
      settings: ctrl.settings,
      annualSummaries: annual,
    );
    final fname = 'Yillik_Bordro_Ozeti_${ctrl.selectedYear}.xlsx';
    const xlsxMime =
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    final saved = await PlatformBridge.saveBytesToDevice(
      bytes: bytes,
      fileName: fname,
      mimeType: xlsxMime,
    );
    String msg = saved.message;
    if (!saved.saved) {
      final res = await SafeShareHelper.shareBytes(
        bytes: bytes,
        fileName: fname,
        mimeType: xlsxMime,
        text: '${ctrl.selectedYear} Yıllık Toplu Bordro & Puantaj Raporu (.xlsx)',
      );
      msg = res.message;
    }
    ctrl.markExportSucceeded();
    if (context.mounted) {
      AppToast.show(
        context,
        title: '12 Aylık Excel Hazır',
        message: msg,
        type: AppToastType.success,
      );
      await maybeShowSmartReviewSheet(context, ctrl);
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
    String monthName, {
    bool shareDirectly = false,
  }) async {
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

    final pdfTheme = unicodeReady
        ? pw.ThemeData.withFont(base: regularFont, bold: boldFont)
        : null;
    const charcoalDark = PdfColor.fromInt(0xFF0F172A);
    const royalBlue = PdfColor.fromInt(0xFF0B4F9F);
    const mintGreen = PdfColor.fromInt(0xFF059669);
    const lightTint = PdfColor.fromInt(0xFFF8FAFC);
    const borderCol = PdfColor.fromInt(0xFFE2E8F0);
    final bool isCleanPdf =
        settings.hasActivePro || ctrl.consumeWatermarkFreeExportIfAvailable();
    final periodRangeTr =
        '${PayrollEngine2027.formatTrDate(summary.periodStart)} – ${PayrollEngine2027.formatTrDate(summary.periodEnd)}';
    final createdTr = PayrollEngine2027.formatTrDate(DateTime.now());
    final docCode =
        'KS-${ctrl.selectedYear}${ctrl.selectedMonth.toString().padLeft(2, "0")}-${summary.workedDays}';
    final hourlyRate = settings.workMode == WorkMode.dailyWage
        ? (settings.dailyWage / 7.5)
        : settings.hourlyNetRateForSalary(
            settings.effectiveBaseSalaryForMonth(
                ctrl.selectedYear, ctrl.selectedMonth),
          );
    final hasPersonName = !_isPlaceholderName(settings.fullName);
    final hasWorkplaceName =
        !_isPlaceholderWorkplace(settings.activeWorkplace.name);
    final formalPerson = hasPersonName ? settings.fullName.trim() : '';
    final formalWp = hasWorkplaceName ? settings.activeWorkplace.name.trim() : '';
    final deptAndId = [
      if (settings.department.trim().isNotEmpty) settings.department.trim(),
      if (settings.employeeId.trim().isNotEmpty)
        'Sicil: ${settings.employeeId.trim()}',
    ].join(' • ');
    final roleLine = deptAndId.isEmpty
        ? settings.effectiveOccupationLabel
        : '${settings.effectiveOccupationLabel} ($deptAndId)';
    String fm(double v, {int decimals = 2}) =>
        _fmtTrCurrency(v, decimals: decimals, unicode: unicodeReady);

    // Dönemin 1'inden son gününe kadar eksiksiz Gün Gün Puantaj Satırları + TOPLAM
    final dayTableRows = <pw.TableRow>[];
    dayTableRows.add(
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: royalBlue),
        children: [
          for (final h in [
            'Tarih',
            'Gün',
            'Vardiya',
            'Normal (s)',
            'Fazla Mesai',
            'Açıklama / Not',
          ])
            pw.Padding(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              child: pw.Text(
                safeTxt(h),
                style: pw.TextStyle(
                  fontSize: 6.9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
        ],
      ),
    );

    double totalNormalHours = 0;
    double totalRawOtHours = 0;
    DateTime cursor = summary.periodStart;
    int rowIdx = 0;
    while (!cursor.isAfter(summary.periodEnd)) {
      final key = PayrollEngine2027.formatDateKey(cursor);
      final e = ctrl.entries[key];
      final effShift = PayrollEngine2027.resolveEffectiveShift(
        cursor,
        e,
        settings.workMode,
        remoteHolidays: ctrl.remoteHolidays,
      );
      final holiday = PayrollEngine2027.getHoliday(cursor, ctrl.remoteHolidays);
      final isPublicHolidayOff = effShift == ShiftType.off &&
          holiday != null &&
          !holiday.isHalfDay &&
          (e == null || e.shift == ShiftType.none);
      final normalH = effShift.isWorkingDay
          ? (effShift == ShiftType.watch24 ? 24.0 : 7.5)
          : 0.0;
      totalNormalHours += normalH;
      final otVal = e?.overtimeHours ?? 0.0;
      totalRawOtHours += otVal;
      final otText = otVal > 0
          ? '+${otVal.toStringAsFixed(1)}s (${e!.multiplier}x)'
          : '-';
      final notes = <String>[
        if (holiday != null) holiday.name,
        if (e != null && e.bonusAmount > 0)
          'Prim: ${fm(e.bonusAmount, decimals: 0)}',
        if (e != null && e.note.trim().isNotEmpty) e.note.trim(),
      ];

      final cells = [
        PayrollEngine2027.formatTrDate(cursor),
        safeTxt(PayrollEngine2027.turkishWeekdaysShort[cursor.weekday - 1]),
        safeTxt(isPublicHolidayOff ? 'Resmi Tatil' : effShift.label),
        normalH.toStringAsFixed(1),
        safeTxt(otText),
        safeTxt(notes.isEmpty ? '-' : notes.join(' • ')),
      ];

      dayTableRows.add(
        pw.TableRow(
          decoration: rowIdx.isOdd
              ? const pw.BoxDecoration(color: lightTint)
              : null,
          children: [
            for (final c in cells)
              pw.Padding(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 1.7),
                child: pw.Text(
                  c,
                  maxLines: 1,
                  style: const pw.TextStyle(fontSize: 6.6, color: charcoalDark),
                ),
              ),
          ],
        ),
      );
      cursor = cursor.add(const Duration(days: 1));
      rowIdx++;
    }

    // Koyu vurgulu TOPLAM satırı
    dayTableRows.add(
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: charcoalDark),
        children: [
          for (final tCell in [
            safeTxt('TOPLAM'),
            '${summary.totalDaysInPeriod}G',
            safeTxt(
                'Fiili: ${summary.workedDays}G • İzin: ${summary.totalLeaveAndOffDays}G'),
            '${totalNormalHours.toStringAsFixed(1)}s',
            '${(summary.overtimeHours > 0 ? summary.overtimeHours : totalRawOtHours).toStringAsFixed(1)}s',
            safeTxt(
                'G:${summary.morningCount} A:${summary.eveningCount} N:${summary.nightShiftCount} İZ:${summary.offCount} Yİ:${summary.annualLeaveUsed} R:${summary.sickDays}'),
          ])
            pw.Padding(
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3.2),
              child: pw.Text(
                tCell,
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: 6.7,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ),
        ],
      ),
    );

    pw.Widget pdfKpiBox(String label, String val, PdfColor accent) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 5.5),
          decoration: pw.BoxDecoration(
            color: lightTint,
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
            border: pw.Border.all(color: borderCol, width: 0.6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                safeTxt(label),
                style:
                    const pw.TextStyle(fontSize: 6.4, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 1.5),
              pw.Text(
                safeTxt(val),
                style: pw.TextStyle(
                  fontSize: 9.2,
                  fontWeight: pw.FontWeight.bold,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // KESİN TEK A4 SAYFASI (1/1): Üst Antet + 4 KPI + Mevzuat Şeridi + 31 Gün Tablo + TOPLAM + İmzalar
    doc.addPage(
      pw.Page(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(20, 14, 20, 14),
          theme: pdfTheme,
          buildBackground: (pw.Context ctx) {
            if (isCleanPdf) return pw.SizedBox();
            return pw.FullPage(
              ignoreMargins: true,
              child: pw.Center(
                child: pw.Transform.rotate(
                  angle: -0.48,
                  child: pw.Opacity(
                    opacity: 0.055,
                    child: pw.Text(
                      safeTxt('Mesai & Maaş 2027 • Önizleme'),
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: charcoalDark,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // 1) Kurumsal Tek Satır Antrasit Antet + 3 Sütunlu Kimlik Bandı
            pw.Container(
              decoration: pw.BoxDecoration(
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                border: pw.Border.all(color: borderCol, width: 0.6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    decoration: const pw.BoxDecoration(
                      color: charcoalDark,
                      borderRadius: pw.BorderRadius.vertical(
                        top: pw.Radius.circular(5.5),
                      ),
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          safeTxt('AYLIK PUANTAJ VE BORDRO ÖZETİ'),
                          style: pw.TextStyle(
                            fontSize: 10.5,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                        pw.Row(
                          children: [
                            pw.Text(
                              safeTxt('$monthName ${ctrl.selectedYear}'),
                              style: pw.TextStyle(
                                fontSize: 8.6,
                                fontWeight: pw.FontWeight.bold,
                                color: const PdfColor.fromInt(0xFF6EE7B7),
                              ),
                            ),
                            pw.SizedBox(width: 8),
                            pw.Text(
                              safeTxt('$docCode • $createdTr'),
                              style: const pw.TextStyle(
                                fontSize: 6.8,
                                color: PdfColor.fromInt(0xFFCBD5E1),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    color: lightTint,
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5.5),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                safeTxt('AD SOYAD'),
                                style: pw.TextStyle(
                                  fontSize: 5.8,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey600,
                                ),
                              ),
                              pw.SizedBox(height: 2),
                              if (hasPersonName)
                                pw.Text(
                                  safeTxt(formalPerson),
                                  style: pw.TextStyle(
                                    fontSize: 8,
                                    fontWeight: pw.FontWeight.bold,
                                    color: charcoalDark,
                                  ),
                                )
                              else
                                pw.Container(
                                  margin: const pw.EdgeInsets.only(top: 6),
                                  height: 0.7,
                                  width: 115,
                                  color: const PdfColor.fromInt(0xFF94A3B8),
                                ),
                            ],
                          ),
                        ),
                        pw.Container(
                          width: 0.6,
                          height: 18,
                          color: borderCol,
                          margin: const pw.EdgeInsets.symmetric(horizontal: 8),
                        ),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                safeTxt('MESLEK / BİRİM'),
                                style: pw.TextStyle(
                                  fontSize: 5.8,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey600,
                                ),
                              ),
                              pw.SizedBox(height: 2),
                              pw.Text(
                                safeTxt(roleLine),
                                style: pw.TextStyle(
                                  fontSize: 7.6,
                                  fontWeight: pw.FontWeight.bold,
                                  color: charcoalDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        pw.Container(
                          width: 0.6,
                          height: 18,
                          color: borderCol,
                          margin: const pw.EdgeInsets.symmetric(horizontal: 8),
                        ),
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                safeTxt('İŞ YERİ / FİRMA'),
                                style: pw.TextStyle(
                                  fontSize: 5.8,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey600,
                                ),
                              ),
                              pw.SizedBox(height: 2),
                              if (hasWorkplaceName)
                                pw.Text(
                                  safeTxt(formalWp),
                                  style: pw.TextStyle(
                                    fontSize: 8,
                                    fontWeight: pw.FontWeight.bold,
                                    color: charcoalDark,
                                  ),
                                )
                              else
                                pw.Container(
                                  margin: const pw.EdgeInsets.only(top: 6),
                                  height: 0.7,
                                  width: 115,
                                  color: const PdfColor.fromInt(0xFF94A3B8),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 5),
            // 2) 4'lü Finansal Özet Kartları (Türk Para Formatı)
            pw.Row(
              children: [
                pdfKpiBox(
                  'Ana Maaş / Baz (${summary.workedDays}G)',
                  fm(summary.baseEarnings),
                  charcoalDark,
                ),
                pw.SizedBox(width: 6),
                pdfKpiBox(
                  'Mesai & UBGT (+${summary.overtimeHours.toStringAsFixed(1)}s)',
                  '+${fm(summary.totalExtraEarnings)}',
                  royalBlue,
                ),
                pw.SizedBox(width: 6),
                pdfKpiBox(
                  'Yan Hak - Kesintiler',
                  fm(summary.allowances - summary.deductions),
                  charcoalDark,
                ),
                pw.SizedBox(width: 6),
                pdfKpiBox(
                  'NET ÖDENECEK TOPLAM',
                  fm(summary.netTakeHome),
                  mintGreen,
                ),
              ],
            ),
            pw.SizedBox(height: 5),
            // 3) Saatlik Baz, 4857 Çarpan & 2027 Vergi Özeti Şeridi
            pw.Container(
              width: double.infinity,
              padding:
                  const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
              decoration: pw.BoxDecoration(
                color: lightTint,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                border: pw.Border.all(color: borderCol, width: 0.5),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    safeTxt(
                      'Dönem: $periodRangeTr  |  Saatlik 1.0x: ${fm(hourlyRate)}/s  |  4857 FM ${settings.weekdayMultiplier}x / UBGT ${settings.holidayMultiplier}x  |  Gece +%${settings.nightShiftBonusPercent.toStringAsFixed(0)}  |  2027 Dilim: %${summary.taxBracketPercent}',
                    ),
                    style: pw.TextStyle(
                      fontSize: 6.7,
                      fontWeight: pw.FontWeight.bold,
                      color: charcoalDark,
                    ),
                  ),
                  pw.SizedBox(height: 1.5),
                  pw.Text(
                    safeTxt(
                      'Tahmini Brüt: ${fm(summary.estimatedGross, decimals: 0)}  |  SGK %14: ${fm(summary.sgkWorkerDeduction, decimals: 0)}  |  İşsizlik %1: ${fm(summary.unemploymentDeduction, decimals: 0)}  |  Gelir V.: ${fm(summary.incomeTaxAfterExemption, decimals: 0)}  |  Damga V.: ${fm(summary.stampTaxAfterExemption, decimals: 0)}',
                    ),
                    style: const pw.TextStyle(
                        fontSize: 6.5, color: PdfColors.grey700),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 5),
            // 4) Gün Gün 31 Günlük Puantaj Tablosu + TOPLAM Satırı
            pw.Table(
              border: pw.TableBorder.all(color: borderCol, width: 0.35),
              columnWidths: const {
                0: pw.FlexColumnWidth(1.45),
                1: pw.FlexColumnWidth(0.68),
                2: pw.FlexColumnWidth(1.65),
                3: pw.FlexColumnWidth(0.95),
                4: pw.FlexColumnWidth(1.35),
                5: pw.FlexColumnWidth(2.45),
              },
              children: dayTableRows,
            ),
            pw.Spacer(),
            // 5) Resmi İmza & Onay Blokları (Kesinlikle Sayfa 1'de!)
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6.5),
                    decoration: pw.BoxDecoration(
                      color: lightTint,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(5)),
                      border: pw.Border.all(color: borderCol, width: 0.5),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          safeTxt('Çalışan İmzası'),
                          style: pw.TextStyle(
                              fontSize: 7.6,
                              fontWeight: pw.FontWeight.bold,
                              color: charcoalDark),
                        ),
                        if (hasPersonName)
                          pw.Text(
                            safeTxt(formalPerson),
                            style: const pw.TextStyle(
                                fontSize: 7.0, color: PdfColors.grey700),
                          )
                        else
                          pw.Container(
                            margin: const pw.EdgeInsets.only(top: 7, bottom: 2),
                            height: 0.6,
                            width: 110,
                            color: const PdfColor.fromInt(0xFF94A3B8),
                          ),
                        pw.SizedBox(height: 14),
                        pw.Divider(height: 1, color: borderCol),
                      ],
                    ),
                  ),
                ),
                pw.SizedBox(width: 16),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6.5),
                    decoration: pw.BoxDecoration(
                      color: lightTint,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(5)),
                      border: pw.Border.all(color: borderCol, width: 0.5),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          safeTxt('İK / Birim Onayı'),
                          style: pw.TextStyle(
                              fontSize: 7.6,
                              fontWeight: pw.FontWeight.bold,
                              color: charcoalDark),
                        ),
                        if (hasWorkplaceName)
                          pw.Text(
                            safeTxt(formalWp),
                            style: const pw.TextStyle(
                                fontSize: 7.0, color: PdfColors.grey700),
                          )
                        else
                          pw.Container(
                            margin: const pw.EdgeInsets.only(top: 7, bottom: 2),
                            height: 0.6,
                            width: 110,
                            color: const PdfColor.fromInt(0xFF94A3B8),
                          ),
                        pw.SizedBox(height: 14),
                        pw.Divider(height: 1, color: borderCol),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 6),
            // 6) Alt Bilgi Şeridi (Sayfa 1 / 1)
            pw.Container(
              padding: const pw.EdgeInsets.only(top: 4),
              decoration: const pw.BoxDecoration(
                border:
                    pw.Border(top: pw.BorderSide(color: borderCol, width: 0.5)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      safeTxt(
                        isCleanPdf
                            ? 'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesine göre farklılık gösterebilir. • No: $docCode'
                            : 'Mesai & Maaş 2027 ile oluşturuldu • Bilgilendirme amaçlı tahmini hesaptır. • No: $docCode',
                      ),
                      style: const pw.TextStyle(
                          fontSize: 6.5, color: PdfColors.grey700),
                    ),
                  ),
                  pw.Text(
                    safeTxt('Sayfa 1 / 1'),
                    style: pw.TextStyle(
                      fontSize: 6.8,
                      fontWeight: pw.FontWeight.bold,
                      color: charcoalDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final pdfBytes = await doc.save();
    final fname = 'Puantaj_${monthName}_${ctrl.selectedYear}.pdf';

    if (shareDirectly) {
      final res = await SafeShareHelper.shareBytes(
        bytes: pdfBytes,
        fileName: fname,
        mimeType: 'application/pdf',
        text: '$monthName ${ctrl.selectedYear} Resmi A4 Puantaj ve Bordro Özeti',
        subject: fname,
      );
      ctrl.markExportSucceeded();
      if (context.mounted) {
        AppToast.show(
          context,
          title: 'PDF Paylaşımı',
          message: res.message,
          type: res.shared ? AppToastType.success : AppToastType.info,
        );
        if (res.shared) {
          await maybeShowSmartReviewSheet(context, ctrl);
        }
      }
      return;
    }

    await Printing.layoutPdf(
      onLayout: (_) async => pdfBytes,
      name: fname,
    );
    ctrl.markExportSucceeded();
    if (context.mounted) {
      await maybeShowSmartReviewSheet(context, ctrl);
    }
  }

  /// PRO: 12 Aylık Yıllık Toplu Özet A4 PDF Raporu
  Future<void> _generateAnnual12MonthPdf(BuildContext context) async {
    final ctrl = widget.controller;
    final settings = ctrl.settings;
    final annual = ctrl.calculateAnnualSummaries(ctrl.selectedYear);
    final doc = pw.Document();

    pw.Font? regularFont;
    pw.Font? boldFont;
    bool unicodeReady = false;
    try {
      regularFont = await PdfGoogleFonts.nunitoRegular();
      boldFont = await PdfGoogleFonts.nunitoBold();
      unicodeReady = true;
    } catch (_) {}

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

    const navyDark = PdfColor.fromInt(0xFF08203E);
    const royalBlue = PdfColor.fromInt(0xFF0B4F9F);
    const lightTint = PdfColor.fromInt(0xFFF1F5FB);
    const borderCol = PdfColor.fromInt(0xFFCBD5E1);

    String fm(double v) =>
        _fmtTrCurrency(v, decimals: 0, unicode: unicodeReady);

    int totalDays = 0;
    double totalOt = 0, totalBase = 0, totalExtra = 0, totalNet = 0;
    final rows = <List<String>>[];
    for (final item in annual) {
      final s = item.summary;
      totalDays += s.workedDays;
      totalOt += s.overtimeHours;
      totalBase += s.baseEarnings;
      totalExtra += s.totalExtraEarnings;
      totalNet += s.netTakeHome;
      rows.add([
        safeTxt('${item.monthName} ${ctrl.selectedYear}'),
        '${s.workedDays}G',
        '${s.overtimeHours.toStringAsFixed(1)}s',
        fm(s.baseEarnings),
        '+${fm(s.totalExtraEarnings)}',
        '%${s.taxBracketPercent}',
        fm(s.netTakeHome),
      ]);
    }
    rows.add([
      safeTxt('YILLIK TOPLAM'),
      '${totalDays}G',
      '${totalOt.toStringAsFixed(1)}s',
      fm(totalBase),
      '+${fm(totalExtra)}',
      '2027',
      fm(totalNet),
    ]);

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          theme: unicodeReady
              ? pw.ThemeData.withFont(base: regularFont, bold: boldFont)
              : null,
        ),
        build: (_) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: const pw.BoxDecoration(
              color: navyDark,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  safeTxt('${ctrl.selectedYear} YILLIK TOPLU BORDRO & PUANTAJ RAPORU'),
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  safeTxt(
                    [
                      if (!_isPlaceholderName(settings.fullName))
                        settings.fullName.trim(),
                      settings.effectiveOccupationLabel,
                      if (!_isPlaceholderWorkplace(settings.activeWorkplace.name))
                        settings.activeWorkplace.name.trim(),
                    ].join(' • '),
                  ),
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: PdfColor.fromInt(0xFFCBD5E1),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(color: royalBlue),
            cellStyle: const pw.TextStyle(fontSize: 8, color: navyDark),
            oddRowDecoration: const pw.BoxDecoration(color: lightTint),
            cellPadding:
                const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            border: pw.TableBorder.all(color: borderCol, width: 0.5),
            headers: [
              safeTxt('Dönem'),
              safeTxt('Fiili Gün'),
              safeTxt('Mesai'),
              safeTxt('Ana Maaş'),
              safeTxt('Mesai & Ek'),
              safeTxt('Vergi'),
              safeTxt('Net Hakediş'),
            ],
            data: rows,
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'Yillik_Bordro_Ozeti_${ctrl.selectedYear}.pdf',
    );
    ctrl.markExportSucceeded();
    if (context.mounted) {
      await maybeShowSmartReviewSheet(context, ctrl);
    }
  }
}
