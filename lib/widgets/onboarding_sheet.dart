import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import '../widgets/animated_effects.dart';

void showQuickOnboardingSheet(BuildContext context, AppController controller) {
  final theme = controller.currentTheme;
  OccupationType selectedOcc = controller.settings.occupation;
  WorkMode selectedMode = controller.settings.workMode;
  int cutoffDay = controller.settings.payCutoffDay;
  int selectedRotationIdx = 0;
  final nameCtrl = TextEditingController(
    text: controller.settings.fullName == 'Çalışan Profili'
        ? ''
        : controller.settings.fullName,
  );
  final salaryCtrl = TextEditingController(
    text: controller.settings.baseNetSalary.toStringAsFixed(0),
  );
  final dailyCtrl = TextEditingController(
    text: controller.settings.dailyWage.toStringAsFixed(0),
  );

  final rotations = <(String, List<ShiftType>)>[
    ('Şimdilik Boş Bırak (Kendim Boyarım)', []),
    (
      '2 Gündüz • 2 Gece • 2 İzin (Fabrika)',
      [
        ShiftType.morning,
        ShiftType.morning,
        ShiftType.night,
        ShiftType.night,
        ShiftType.off,
        ShiftType.off,
      ]
    ),
    (
      '24 / 48 Nöbet (Sağlık & Güvenlik)',
      [ShiftType.watch24, ShiftType.off, ShiftType.off]
    ),
    (
      'Hafta İçi 5 Çalışma • 2 Tatil',
      [
        ...List.filled(5, ShiftType.morning),
        ShiftType.off,
        ShiftType.off,
      ]
    ),
  ];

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
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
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
                          color: theme.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.account_balance_wallet_outlined,
                            color: theme.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Maaş & Vardiya Hesabı Kurulumu',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              '2027 mevzuatına göre saatlik mesai ve vergi radarın hemen hesaplansın.',
                              style: TextStyle(
                                  fontSize: 11.5, color: theme.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '1. Meslek Grubun (Kuralları Otomatik Tanımlar)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final occ in OccupationType.values)
                        ChoiceChip(
                          avatar: Icon(occ.icon, size: 15),
                          label: Text(occ.label,
                              style: const TextStyle(fontSize: 11.5)),
                          selected: selectedOcc == occ,
                          onSelected: (_) => setSheetState(() {
                            selectedOcc = occ;
                            selectedMode = occ.defaultWorkMode;
                            cutoffDay = occ.defaultCutoffDay;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '2. Çalışma Düzenin',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final mode in WorkMode.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () =>
                                  setSheetState(() => selectedMode = mode),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 6),
                                decoration: BoxDecoration(
                                  color: selectedMode == mode
                                      ? theme.primary.withValues(alpha: 0.16)
                                      : theme.surfaceAlt,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selectedMode == mode
                                        ? theme.primary
                                        : theme.cardBorder,
                                    width: selectedMode == mode ? 1.8 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      mode.icon,
                                      size: 20,
                                      color: selectedMode == mode
                                          ? theme.primary
                                          : theme.textSecondary,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      mode.title,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '2. 2027 Net Maaşın / Yevmiyen',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: theme.textPrimary,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          setSheetState(() {
                            salaryCtrl.text = PayrollEngine2027.minWageNet2027
                                .toStringAsFixed(0);
                            dailyCtrl.text = (PayrollEngine2027.minWageNet2027 /
                                    30)
                                .toStringAsFixed(0);
                          });
                        },
                        icon: Icon(Icons.auto_fix_high_rounded,
                            size: 15, color: theme.secondary),
                        label: Text(
                          '2027 Asgari Ücret (${formatTL(PayrollEngine2027.minWageNet2027, decimals: 0)})',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: theme.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Adın (İsteğe bağlı)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: selectedMode == WorkMode.dailyWage
                            ? TextField(
                                controller: dailyCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Günlük Yevmiye (₺)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              )
                            : TextField(
                                controller: salaryCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Aylık Net Maaş (₺)',
                                  border: OutlineInputBorder(),
                                  isDense: true,
                                ),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Maaş Hesap Kesim Günü',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final d in [1, 5, 15, 20])
                        ChoiceChip(
                          label: Text(d == 1 ? 'Ayın 1\'i' : 'Ayın $d\'i'),
                          selected: cutoffDay == d,
                          onSelected: (_) => setSheetState(() => cutoffDay = d),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '3. Otomatik Vardiya Döşensin mi? (90 Gün)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (int i = 0; i < rotations.length; i++)
                        ChoiceChip(
                          label: Text(
                            rotations[i].$1,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: selectedRotationIdx == i,
                          onSelected: (_) =>
                              setSheetState(() => selectedRotationIdx = i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        HapticFeedback.heavyImpact();
                        controller.applyOccupationPreset(selectedOcc);
                        controller.completeQuickOnboarding(
                          fullName: nameCtrl.text,
                          workMode: selectedMode,
                          baseNetSalary: double.tryParse(salaryCtrl.text) ??
                              PayrollEngine2027.minWageNet2027,
                          dailyWage: double.tryParse(dailyCtrl.text) ?? 1850.0,
                          payCutoffDay: cutoffDay,
                          initialRotationPattern:
                              rotations[selectedRotationIdx].$2,
                        );
                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text(
                        'Hesap Parametrelerini Kaydet',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 14.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
