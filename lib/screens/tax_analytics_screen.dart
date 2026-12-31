import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/safe_share_helper.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/app_toast.dart';
import 'settings_and_pro_screen.dart';

class TaxAnalyticsScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onOpenPaywall;

  const TaxAnalyticsScreen({
    super.key,
    required this.controller,
    required this.onOpenPaywall,
  });

  @override
  State<TaxAnalyticsScreen> createState() => _TaxAnalyticsScreenState();
}

class _TaxAnalyticsScreenState extends State<TaxAnalyticsScreen> {
  int _selectedInspectMonth = 1;
  final TextEditingController _bankDepositCtrl = TextEditingController();
  PayslipAuditResult? _auditResult;

  @override
  void initState() {
    super.initState();
    _selectedInspectMonth = widget.controller.selectedMonth;
  }

  @override
  void dispose() {
    _bankDepositCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final summary = ctrl.currentSummary;
    final isPro = ctrl.settings.hasActivePro;
    final masked = ctrl.settings.hideBalances;

    final estMonthlyGross = summary.estimatedGross;
    final months = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: estMonthlyGross,
    );
    final inspected = months[(_selectedInspectMonth - 1).clamp(0, 11)];
    final janNet = months.first.netTakeHome;
    final decNet = months.last.netTakeHome;
    final yearEndTaxErosion = (janNet - decNet).clamp(0.0, double.infinity);
    final isLockedTaxMonth = !isPro && _selectedInspectMonth > 5;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1060),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
        StaggeredReveal(
          index: 0,
          child: _buildSmartPayslipAuditorCard(context, theme, summary, isPro),
        ),
        const SizedBox(height: 14),
        StaggeredReveal(
          index: 1,
          child: Metallic3DHeroCard(
            gradientColors: theme.heroGradient,
            borderColor: const Color(0xFF10E898).withValues(alpha: 0.42),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const MetallicBankChipIcon(),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        '2027 Kümülatif Gelir Vergisi & İstisna Radarı',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Brüt ≈ ${formatTL(estMonthlyGross, decimals: 0, masked: masked)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  yearEndTaxErosion <= 50
                      ? '2027 asgari ücret gelir ve damga vergisi istisnası korumasındasınız. Yıl içinde vergi dilimi kaynaklı net ana maaş azalması öngörülmemektedir.'
                      : 'Projeksiyon Notu: Kümülatif matrah artışı sebebiyle yılın son çeyreğinde Ocak ayına kıyasla aylık yaklaşık ${formatTL(yearEndTaxErosion, decimals: 0, masked: masked)} ek gelir vergisi kesintisi oluşacaktır.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '2027 Yemek: ${PayrollEngine2027.dailyMealTaxExemption2027.toStringAsFixed(0)} ₺ + KDV (${PayrollEngine2027.dailyMealTaxExemptionInclKdv2027.toStringAsFixed(0)} ₺) • Yol: ${PayrollEngine2027.dailyCommuteTaxExemption2027.toStringAsFixed(0)} ₺',
                        style: const TextStyle(
                          color: Color(0xFF6EE7B7),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '2027 Kıdem Tavanı: ${formatTL(PayrollEngine2027.severanceCeiling2027, decimals: 0)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '12 Aylık Vergi Dilimi Geçiş Tablosu',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                  if (!isPro)
                    Text(
                      'Haziran–Aralık: PRO',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: theme.secondary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 170,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final m in months)
                      Expanded(
                        child: _buildMonthBar(m, janNet, theme, isPro),
                      ),
                  ],
                ),
              ),
              const Divider(height: 24),
              if (isLockedTaxMonth)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: theme.secondary.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          color: theme.secondary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${inspected.monthName} 2027 Vergi Kırılımı (PRO)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              'Yılın 2. ve 3. dilim (%20 / %27) net maaş etkisini görmek için lansman indirimli PRO pakete geçin.',
                              style: TextStyle(
                                  fontSize: 11.5, color: theme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => showProPaywallModal(
                          context,
                          ctrl,
                          contextTitle: '12 Aylık 2027 Vergi Radarı',
                          contextBenefit:
                              'Haziran–Aralık aylarındaki %20 ve %27 vergi dilimi maaş düşüşünü önceden gör ve sürpriz kesinti yaşama.',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.secondary,
                          foregroundColor: Colors.black,
                        ),
                        child: const Text(
                          'Aç',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${inspected.monthName} 2027 Dönem Detayı',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: _bracketColor(inspected.bracketPercent, theme)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        inspected.isTransitionMonth
                            ? '%${inspected.bracketPercent} Geçiş Ayı'
                            : '%${inspected.bracketPercent} Dilim',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                          color: _bracketColor(inspected.bracketPercent, theme),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _kvRow(
                  'Kümülatif Vergi Matrahı',
                  formatTL(inspected.cumulativeTaxBase, masked: masked),
                  theme,
                ),
                _kvRow(
                  'İstisna Sonrası Aylık Gelir Vergisi',
                  '-${formatTL(inspected.incomeTaxAfterExemption, masked: masked)}',
                  theme,
                  valueColor: theme.danger,
                ),
                _kvRow(
                  'Tahmini Net Ana Maaş',
                  formatTL(inspected.netTakeHome, masked: masked),
                  theme,
                  valueColor: theme.primary,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Dönem Bordro & Hakediş Özeti (${PayrollEngine2027.turkishMonths[ctrl.selectedMonth - 1]})',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _kvRow('Aktif Hesap / Meslek Grubu',
                  '${ctrl.settings.activeWorkplace.name} • ${ctrl.settings.occupation.label}', theme),
              if (summary.usesHistoricalSalaryLock)
                _kvRow('Zam Geçmişi Koruması',
                    'Bu dönem eski maaşla sabitlendi (Korumalı)', theme,
                    valueColor: theme.accent),
              _kvRow(
                  'Fiili Çalışma / Gece Vardiyası',
                  '${summary.workedDays} Gün / ${summary.nightShiftCount} Gece',
                  theme),
              _kvRow(
                  'Ana Maaş / Yevmiye Hakedişi',
                  formatTL(summary.baseEarnings, masked: masked),
                  theme),
              _kvRow(
                  'Fazla Çalışma (+${summary.overtimeHours.toStringAsFixed(1)}s${summary.breakDeductedHours > 0 ? " • -${summary.breakDeductedHours.toStringAsFixed(1)}s Mola" : ""})',
                  '+${formatTL(summary.overtimePay, masked: masked)}',
                  theme,
                  valueColor: theme.primary),
              _kvRow(
                  'Resmi Tatil (4857 UBGT) Hakedişi',
                  '+${formatTL(summary.holidayExtraPay, masked: masked)}',
                  theme,
                  valueColor: theme.secondary),
              _kvRow(
                  'Gece Vardiyası Farkı & Primler',
                  '+${formatTL(summary.nightShiftBonusPay + summary.totalBonuses, masked: masked)}',
                  theme,
                  valueColor: theme.secondary),
              _kvRow(
                  'Yol, Yemek & Özel Ek Kalemler',
                  '+${formatTL(summary.allowances, masked: masked)}',
                  theme),
              if (summary.besDeductionAmount > 0)
                _kvRow(
                    '2027 Otomatik BES (%3 OKS)',
                    '-${formatTL(summary.besDeductionAmount, masked: masked)}',
                    theme,
                    valueColor: theme.danger),
              if (summary.unpaidLeaveDeductionAmount > 0)
                _kvRow(
                    'Ücretsiz İzin Kesintisi (${ctrl.settings.unpaidLeaveDays} Gün)',
                    '-${formatTL(summary.unpaidLeaveDeductionAmount, masked: masked)}',
                    theme,
                    valueColor: theme.danger),
              if (summary.deductions - summary.besDeductionAmount - summary.unpaidLeaveDeductionAmount > 0)
                _kvRow(
                    'Avans & Özel Kesintiler',
                    '-${formatTL(summary.deductions - summary.besDeductionAmount - summary.unpaidLeaveDeductionAmount, masked: masked)}',
                    theme,
                    valueColor: theme.danger),
              const Divider(height: 20),
              _kvRow(
                ctrl.trEn('NET ÖDENECEK TOPLAM', 'NET PAYABLE TOTAL'),
                formatTL(summary.netTakeHome, masked: masked),
                theme,
                valueColor: theme.primary,
                bold: true,
              ),
            ],
          ),
        ),
      ],
    ),
      ),
    );
  }

  Widget _buildSmartPayslipAuditorCard(
    BuildContext context,
    AppThemePreset theme,
    MonthlySummary summary,
    bool isPro,
  ) {
    final ctrl = widget.controller;
    return StyledCard(
      theme: theme,
      borderColor: theme.primary.withValues(alpha: 0.40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child:
                    Icon(Icons.verified_rounded, color: theme.primary, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ctrl.trEn('Bordro & Maaş Fark Denetçisi',
                          'Payslip & Underpayment Auditor'),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      ctrl.trEn(
                          'Bankaya yatan maaş ile puantaj hakedişinizi vergi dilimi etkisini ayrıştırarak denetler.',
                          'Separates progressive tax-bracket drops from actual unpaid overtime.'),
                      style:
                          TextStyle(fontSize: 11.5, color: theme.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _bankDepositCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Bankaya Yatan Net Maaş (₺)',
                    hintText:
                        'Örn: ${(summary.netTakeHome - 1850).clamp(0, 999999).toStringAsFixed(0)}',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  ctrl.registerUserAction();
                  final raw = _bankDepositCtrl.text
                      .trim()
                      .replaceAll('.', '')
                      .replaceAll(',', '.');
                  final deposited = double.tryParse(raw);
                  final effectiveDeposit = (deposited == null || deposited <= 0)
                      ? (summary.netTakeHome - 1450).clamp(1000.0, 9999999.0)
                      : deposited;
                  _bankDepositCtrl.text = effectiveDeposit.toStringAsFixed(0);
                  setState(() {
                    _auditResult = PayrollEngine2027.auditBankDepositVsApp(
                      month: ctrl.selectedMonth,
                      year: ctrl.selectedYear,
                      summary: summary,
                      settings: ctrl.settings,
                      bankDepositedAmount: effectiveDeposit,
                    );
                  });
                },
                icon: const Icon(Icons.search_rounded, size: 17),
                label: const Text(
                  'Denetle',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (_auditResult != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: (_auditResult!.hasUnderpayment
                        ? theme.danger
                        : theme.primary)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: (_auditResult!.hasUnderpayment
                          ? theme.danger
                          : theme.primary)
                      .withValues(alpha: 0.65),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _auditResult!.verdictTitle
                        .replaceAll('🚨', '')
                        .replaceAll('✅', '')
                        .replaceAll('⚠️', '')
                        .trim(),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: _auditResult!.hasUnderpayment
                          ? theme.danger
                          : theme.primary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _auditResult!.verdictDetail,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: theme.textPrimary,
                    ),
                  ),
                  if (_auditResult!.hasUnderpayment &&
                      _auditResult!.hrObjectionDraft.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    if (isPro)
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            Clipboard.setData(ClipboardData(
                                text: _auditResult!.hrObjectionDraft));
                            final res = await SafeShareHelper.shareText(
                              text: _auditResult!.hrObjectionDraft,
                              subject: 'Resmi İK Bordro İnceleme Dilekçesi',
                            );
                            if (context.mounted) {
                              AppToast.show(
                                context,
                                title: 'İK Dilekçesi',
                                message: res.message,
                                type: AppToastType.success,
                              );
                            }
                          },
                          icon: const Icon(Icons.send_rounded, size: 15),
                          label: const Text(
                            'Resmi İK İnceleme Dilekçesini Kopyala & Gönder',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.secondary,
                            foregroundColor: Colors.black,
                          ),
                          onPressed: () => showProPaywallModal(
                            context,
                            ctrl,
                            contextTitle: 'Resmi İK İnceleme Dilekçesi',
                            contextBenefit:
                                'Eksik yatan mesaini ve vergi farkını saniyede resmi İK inceleme dilekçesine dönüştürüp paylaş.',
                          ),
                          icon: const Icon(Icons.lock_open_rounded, size: 16),
                          label: const Text(
                            'Resmi İK Dilekçesini Oluştur (PRO)',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ),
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
            ),
          ],
          const SizedBox(height: 10),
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

  Color _bracketColor(int bracket, AppThemePreset theme) {
    if (bracket <= 15) return theme.primary;
    if (bracket <= 20) return theme.secondary;
    return theme.danger;
  }

  Widget _buildMonthBar(
    TaxMonthProjection m,
    double maxNet,
    AppThemePreset theme,
    bool isPro,
  ) {
    final isSelected = m.month == _selectedInspectMonth;
    final locked = !isPro && m.month > 5;
    final ratio = maxNet > 0 ? (m.netTakeHome / maxNet).clamp(0.35, 1.0) : 0.7;
    final barColor = _bracketColor(m.bracketPercent, theme);
    final barFillColor = locked
        ? theme.surfaceAlt
        : (isSelected
            ? barColor
            : (m.isTransitionMonth
                ? barColor.withValues(alpha: 0.78)
                : barColor.withValues(alpha: 0.45)));

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedInspectMonth = m.month);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1.5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            locked
                ? Icon(Icons.lock_outline_rounded,
                    size: 10, color: theme.textSecondary)
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '%${m.bracketPercent}',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: barColor,
                      ),
                    ),
                  ),
            const SizedBox(height: 3),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 102 * ratio),
              duration: Duration(milliseconds: 400 + m.month * 30),
              curve: Curves.easeOutCubic,
              builder: (context, h, _) {
                return Container(
                  height: h,
                  decoration: BoxDecoration(
                    color: barFillColor,
                    borderRadius: BorderRadius.circular(6),
                    border: isSelected
                        ? Border.all(color: theme.textPrimary, width: 1.4)
                        : (m.isTransitionMonth && !locked
                            ? Border.all(color: barColor, width: 1.2)
                            : Border.all(color: theme.cardBorder, width: 0.7)),
                  ),
                );
              },
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                m.monthName.substring(0, 3),
                maxLines: 1,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? theme.textPrimary : theme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kvRow(
    String label,
    String value,
    AppThemePreset theme, {
    Color? valueColor,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: bold ? 13 : 12,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: bold ? theme.textPrimary : theme.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: bold ? 15 : 12.5,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: valueColor ?? theme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
