import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';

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
    final estMonthlyGross = PayrollEngine2027.estimateGrossFromNetJanuary(
      ctrl.settings.baseNetSalary + summary.totalExtraEarnings * 0.5,
    );
    final months = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: estMonthlyGross,
    );
    final inspected = months[(_selectedInspectMonth - 1).clamp(0, 11)];
    final janNet = months.first.netTakeHome;
    final decNet = months.last.netTakeHome;
    final yearEndTaxErosion = (janNet - decNet).clamp(0.0, double.infinity);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      children: [
        _buildSmartPayslipAuditorCard(context, theme, summary),
        const SizedBox(height: 16),
        StyledCard(
          theme: theme,
          gradient: theme.heroGradient,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.radar_rounded,
                      color: Color(0xFF69F0AE), size: 22),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '2027 Kümülatif Vergi Dilimi Radarı',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Brüt ≈ ${formatTL(estMonthlyGross, decimals: 0)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                yearEndTaxErosion <= 50
                    ? 'Asgari ücret vergi istisnası korumasındasın! Yıl boyunca vergi dilimi kaynaklı net maaş erimesi yaşanmaz.'
                    : 'Dikkat: Vergi dilimi geçişi nedeniyle Aralık ayında Ocak ayına göre aylık yaklaşık ${formatTL(yearEndTaxErosion, decimals: 0)} daha fazla gelir vergisi kesilecek.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.86),
                  fontSize: 12.5,
                ),
              ),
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
                '12 Aylık Net Maaş & Vergi Dilimi Geçiş Grafiği (Aya Dokun)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 175,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final m in months)
                      Expanded(
                        child: _buildMonthBar(m, janNet, theme),
                      ),
                  ],
                ),
              ),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${inspected.monthName} 2027 Detayı',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: theme.textPrimary,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _bracketColor(inspected.bracketPercent, theme)
                          .withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '%${inspected.bracketPercent} Vergi Dilimi',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: _bracketColor(inspected.bracketPercent, theme),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _kvRow('Kümülatif Vergi Matrahı',
                  formatTL(inspected.cumulativeTaxBase), theme),
              _kvRow('İstisna Sonrası Aylık Gelir Vergisi',
                  '-${formatTL(inspected.incomeTaxAfterExemption)}', theme,
                  valueColor: theme.danger),
              _kvRow('Tahmini Net Ana Maaş', formatTL(inspected.netTakeHome),
                  theme,
                  valueColor: theme.primary),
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
                'Seçili Ay Bordro & Kazanç Kırılımı (${PayrollEngine2027.turkishMonths[ctrl.selectedMonth - 1]})',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _kvRow('Aktif İş Yeri', ctrl.settings.activeWorkplace.name, theme),
              _kvRow(
                  'Çalışılan Gün / Gece Vardiyası',
                  '${summary.workedDays} Gün / ${summary.nightShiftCount} Gece',
                  theme),
              _kvRow('Ana Maaş / Yevmiye Kazancı',
                  formatTL(summary.baseEarnings), theme),
              _kvRow(
                  'Fazla Mesai (+${summary.overtimeHours.toStringAsFixed(1)} saat)',
                  '+${formatTL(summary.overtimePay)}',
                  theme,
                  valueColor: theme.primary),
              _kvRow('Resmi Tatil (UBGT) Ek Kazancı',
                  '+${formatTL(summary.holidayExtraPay)}', theme,
                  valueColor: theme.secondary),
              _kvRow(
                  'Gece Vardiyası & Ek Primler',
                  '+${formatTL(summary.nightShiftBonusPay + summary.totalBonuses)}',
                  theme,
                  valueColor: theme.secondary),
              _kvRow('Yol & Yemek Yan Hakları',
                  '+${formatTL(summary.allowances)}', theme),
              if (summary.deductions > 0)
                _kvRow('Avans / BES / Kesintiler',
                    '-${formatTL(summary.deductions)}', theme,
                    valueColor: theme.danger),
              const Divider(height: 20),
              _kvRow(
                'TOPLAM NET ELE GEÇEN',
                formatTL(summary.netTakeHome),
                theme,
                valueColor: theme.primary,
                bold: true,
              ),
            ],
          ),
        ),
        if (!ctrl.settings.hasActivePro) ...[
          const SizedBox(height: 14),
          StyledCard(
            theme: theme,
            onTap: widget.onOpenPaywall,
            borderColor: theme.secondary.withValues(alpha: 0.5),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.secondary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.workspace_premium_rounded,
                      color: theme.secondary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sponsorlu / PRO Avantajı',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: theme.secondary,
                        ),
                      ),
                      Text(
                        'Reklamsız kullanım, filigransız İK PDF/Excel raporu ve tüm Pro temaları aç!',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,
                    size: 15, color: theme.textSecondary),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSmartPayslipAuditorCard(
    BuildContext context,
    AppThemePreset theme,
    MonthlySummary summary,
  ) {
    final ctrl = widget.controller;
    return StyledCard(
      theme: theme,
      borderColor: theme.primary.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.fact_check_rounded,
                    color: theme.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Akıllı Bordro & Eksik Mesai Dedektörü',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      'Bankaya yatan maaşı yaz; fark vergi diliminden mi yoksa eksik yatmış mesaiden mi anında bul!',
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
                    labelText: 'Bankaya Yatan Net Tutar (₺)',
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
                  final raw = _bankDepositCtrl.text
                      .trim()
                      .replaceAll('.', '')
                      .replaceAll(',', '.');
                  final deposited = double.tryParse(raw);
                  if (deposited == null || deposited <= 0) {
                    // Hızlı örnek denetim (kullanıcı boş basarsa örnek eksik ödeme senaryosunu gösterir)
                    final sampleDeposit =
                        (summary.netTakeHome - 1450).clamp(1000.0, 9999999.0);
                    _bankDepositCtrl.text = sampleDeposit.toStringAsFixed(0);
                    setState(() {
                      _auditResult = PayrollEngine2027.auditBankDepositVsApp(
                        month: ctrl.selectedMonth,
                        year: ctrl.selectedYear,
                        summary: summary,
                        settings: ctrl.settings,
                        bankDepositedAmount: sampleDeposit,
                      );
                    });
                    return;
                  }
                  setState(() {
                    _auditResult = PayrollEngine2027.auditBankDepositVsApp(
                      month: ctrl.selectedMonth,
                      year: ctrl.selectedYear,
                      summary: summary,
                      settings: ctrl.settings,
                      bankDepositedAmount: deposited,
                    );
                  });
                },
                icon: const Icon(Icons.troubleshoot_rounded, size: 18),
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
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _auditResult!.hasUnderpayment
                      ? theme.danger
                      : theme.primary,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _auditResult!.verdictTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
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
                      color: theme.textPrimary,
                    ),
                  ),
                  if (_auditResult!.hasUnderpayment &&
                      _auditResult!.hrObjectionDraft.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(
                                  text: _auditResult!.hrObjectionDraft));
                              SharePlus.instance.share(
                                ShareParams(
                                    text: _auditResult!.hrObjectionDraft),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'İK / Muhasebe bilgi dilekçesi kopyalandı! 📋'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.send_rounded, size: 16),
                            label: const Text(
                              'Hazır İK İtiraz Metnini Kopyala & Gönder',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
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
  ) {
    final isSelected = m.month == _selectedInspectMonth;
    final ratio = maxNet > 0 ? (m.netTakeHome / maxNet).clamp(0.35, 1.0) : 0.7;
    final barColor = _bracketColor(m.bracketPercent, theme);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedInspectMonth = m.month);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '%${m.bracketPercent}',
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                color: barColor,
              ),
            ),
            const SizedBox(height: 4),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 118 * ratio),
              duration: Duration(milliseconds: 450 + m.month * 35),
              curve: Curves.easeOutCubic,
              builder: (context, h, _) {
                return Container(
                  height: h,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? barColor
                        : barColor.withValues(alpha: 0.48),
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected
                        ? Border.all(color: theme.textPrimary, width: 1.5)
                        : null,
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Text(
              m.monthName.substring(0, 3),
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                color: isSelected ? theme.textPrimary : theme.textSecondary,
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
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 13.5 : 12.5,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
              color: bold ? theme.textPrimary : theme.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 15.5 : 13,
              fontWeight: FontWeight.w800,
              color: valueColor ?? theme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
