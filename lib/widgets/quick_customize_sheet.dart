import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import 'animated_effects.dart';

/// Özet ekranından tek dokunuşla açılan "Hızlı Düzenle & Özel Kalem Ekle" çekmecesi
void showQuickCustomizeSheet(BuildContext context, AppController controller) {
  final theme = controller.currentTheme;
  final t = controller.trEn;
  final salaryCtrl = TextEditingController(
    text: controller.settings.workMode == WorkMode.dailyWage
        ? controller.settings.dailyWage.toStringAsFixed(0)
        : controller.settings.baseNetSalary.toStringAsFixed(0),
  );
  final itemTitleCtrl = TextEditingController();
  final itemAmountCtrl = TextEditingController();
  bool newItemIsDeduction = false;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final s = controller.settings;
          final monthKey =
              '${controller.selectedYear}-${controller.selectedMonth.toString().padLeft(2, '0')}';
          final isLocked = s.monthlySalaryHistory.containsKey(monthKey);

          final quickPresets = <(String, double, bool)>[
            (t('Yemek Kartı', 'Meal Card'), 4500, false),
            (t('Yol Yardımı', 'Transit'), 2200, false),
            (t('İkramiye / Prim', 'Bonus'), 6000, false),
            (t('Aile / Çocuk', 'Family Perk'), 1600, false),
            (t('Sendika Aidatı', 'Union Fee'), 950, true),
            (t('Maaş Avansı', 'Cash Advance'), 3000, true),
          ];

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom +
                    MediaQuery.of(ctx).viewPadding.bottom +
                    24,
              ),
              child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(Icons.edit_note_rounded,
                            color: theme.primary, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('Hızlı Maaş, Meslek & Özel Kalem Düzenleyici',
                                  'Quick Salary, Sector & Custom Items'),
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              t('İstediğiniz ek gelir veya kesinti kalemini saniyeler içinde ekleyin.',
                                  'Add custom income/deductions, sector rules, and break deductions.'),
                              style: TextStyle(
                                  fontSize: 11.5, color: theme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 1. MESLEK GRUBU ŞERİDİ
                  Text(
                    t('1. Meslek Grubu (Katsayı & Kesim Gününü Otomatik Ayarlar)',
                        '1. Occupation Preset (Auto-configures payroll rules)'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final occ in OccupationType.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: ChoiceChip(
                              avatar: Icon(occ.icon, size: 15),
                              label: Text(occ.label,
                                  style: const TextStyle(fontSize: 11.5)),
                              selected: s.occupation == occ,
                              onSelected: (_) {
                                HapticFeedback.selectionClick();
                                controller.applyOccupationPreset(occ);
                                setSheetState(() {});
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    s.occupation.shortRuleNote,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.primary,
                    ),
                  ),
                  const Divider(height: 22),
                  // 2. ANA MAAŞ & ZAM KORUMASI
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: salaryCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: s.workMode == WorkMode.dailyWage
                                ? t('Günlük Yevmiye (₺)', 'Daily Wage (₺)')
                                : t('Aylık Net Ana Maaş (₺)',
                                    'Monthly Base Net Pay (₺)'),
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () {
                          final val = double.tryParse(
                              salaryCtrl.text.trim().replaceAll(',', '.'));
                          if (val != null && val > 0) {
                            if (s.workMode == WorkMode.dailyWage) {
                              controller.updateSettings(
                                  s.copyWith(dailyWage: val));
                            } else {
                              controller.updateSettings(
                                  s.copyWith(baseNetSalary: val));
                            }
                            setSheetState(() {});
                          }
                        },
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: Text(t('Güncelle', 'Save')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        isLocked
                            ? Icons.lock_rounded
                            : Icons.shield_outlined,
                        size: 14,
                        color: theme.accent,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          isLocked
                              ? t('Bu ayın baz maaşı kilitli (gelecek zamlardan etkilenmez).',
                                  'This month\'s base salary is locked against future raises.')
                              : t('Zam yaptığınızda önceki ayların hesabı otomatik korunur.',
                                  'Updating salary automatically preserves previous months.'),
                          style: TextStyle(
                              fontSize: 11, color: theme.textSecondary),
                        ),
                      ),
                      if (!isLocked)
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            controller.lockSelectedMonthSalary();
                            setSheetState(() {});
                          },
                          child: Text(
                            t('Ayı Sabitle', 'Lock Month'),
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 20),
                  // 3. İSTEDİĞİN ÖZEL KALEMİ EKLE (+ GELİR / - KESİNTİ)
                  Text(
                    t('2. Özel Gelir veya Kesinti Kalemi Ekle (İstediğini Ekle)',
                        '2. Add Any Custom Income or Deduction Item'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (lbl, amt, isDed) in quickPresets)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            isDed
                                ? Icons.remove_circle_outline_rounded
                                : Icons.add_circle_outline_rounded,
                            size: 14,
                            color: isDed ? theme.danger : theme.accent,
                          ),
                          label: Text(
                            '$lbl (${isDed ? "-" : "+"}${amt.toStringAsFixed(0)}₺)',
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            controller.addCustomPayrollItem(
                              title: lbl,
                              amount: amt,
                              isDeduction: isDed,
                            );
                            setSheetState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ChoiceChip(
                        label: Text(t('+ Ek Gelir', '+ Income'),
                            style: const TextStyle(fontSize: 11.5)),
                        selected: !newItemIsDeduction,
                        onSelected: (_) =>
                            setSheetState(() => newItemIsDeduction = false),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: Text(t('- Kesinti', '- Deduct'),
                            style: const TextStyle(fontSize: 11.5)),
                        selected: newItemIsDeduction,
                        onSelected: (_) =>
                            setSheetState(() => newItemIsDeduction = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: itemTitleCtrl,
                          decoration: InputDecoration(
                            labelText: t('Kalem adı', 'Item name'),
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: itemAmountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: t('Tutar (₺)', 'Amount (₺)'),
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final amt = double.tryParse(itemAmountCtrl.text
                              .trim()
                              .replaceAll(',', '.'));
                          if (amt != null &&
                              amt > 0 &&
                              itemTitleCtrl.text.trim().isNotEmpty) {
                            controller.addCustomPayrollItem(
                              title: itemTitleCtrl.text,
                              amount: amt,
                              isDeduction: newItemIsDeduction,
                            );
                            itemTitleCtrl.clear();
                            itemAmountCtrl.clear();
                            setSheetState(() {});
                          }
                        },
                        child: Text(t('Ekle', 'Add')),
                      ),
                    ],
                  ),
                  if (s.customItems.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final item in s.customItems)
                          InputChip(
                            label: Text(
                              '${item.title}: ${item.isDeduction ? "-" : "+"}${formatTL(item.amount, decimals: 0)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: item.isDeduction
                                    ? theme.danger
                                    : theme.accent,
                              ),
                            ),
                            onDeleted: () {
                              controller.removeCustomPayrollItem(item.id);
                              setSheetState(() {});
                            },
                          ),
                      ],
                    ),
                  ],
                  const Divider(height: 22),
                  // 4. OTOMATİK MOLA DÜŞÜMÜ, BES %3 VE ÜCRETSİZ İZİN
                  Text(
                    t('3. Otomatik Bordro Düşümleri (Mola, BES %3, Ücretsiz İzin)',
                        '3. Smart Auto-Deductions (Break, 3% Pension, Unpaid Leave)'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t('3+ Saat Mesaide Otomatik Mola',
                            'Auto Break on 3h+ OT'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final m in [0, 30, 45, 60])
                            ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(m == 0 ? t('Yok', '0') : '${m}dk',
                                  style: const TextStyle(fontSize: 11)),
                              selected: s.autoDeductBreakMinutes == m,
                              onSelected: (_) {
                                controller.updateSettings(
                                  s.copyWith(autoDeductBreakMinutes: m),
                                  protectHistoryOnRaise: false,
                                );
                                setSheetState(() {});
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: s.autoBesDeduction,
                          title: Text(
                            t('BES %3 Otomatik Düş', 'Auto 3% BES'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.textPrimary,
                            ),
                          ),
                          onChanged: (v) {
                            controller.updateSettings(
                              s.copyWith(autoBesDeduction: v ?? false),
                              protectHistoryOnRaise: false,
                            );
                            setSheetState(() {});
                          },
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            t('Ücretsiz İzin:', 'Unpaid Days:'),
                            style: TextStyle(
                                fontSize: 11.5, color: theme.textSecondary),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: s.unpaidLeaveDays <= 0
                                ? null
                                : () {
                                    controller.updateSettings(
                                      s.copyWith(
                                          unpaidLeaveDays:
                                              s.unpaidLeaveDays - 1),
                                      protectHistoryOnRaise: false,
                                    );
                                    setSheetState(() {});
                                  },
                            icon: const Icon(Icons.remove_circle_outline,
                                size: 18),
                          ),
                          Text(
                            '${s.unpaidLeaveDays}G',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: theme.textPrimary,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              controller.updateSettings(
                                s.copyWith(
                                    unpaidLeaveDays: s.unpaidLeaveDays + 1),
                                protectHistoryOnRaise: false,
                              );
                              setSheetState(() {});
                            },
                            icon:
                                const Icon(Icons.add_circle_outline, size: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: theme.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          t('Güncel Tahmini Net Ele Geçen:',
                              'Updated Projected Net Payout:'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                        Text(
                          formatTL(
                            PayrollEngine2027.calculatePeriodSummary(
                              year: controller.selectedYear,
                              month: controller.selectedMonth,
                              settings: controller.settings,
                              entries: controller.entries,
                              remoteHolidays: controller.remoteHolidays,
                            ).netTakeHome,
                          ),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: theme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ),
          );
        },
      );
    },
  );
}
