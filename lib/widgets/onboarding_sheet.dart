import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import '../widgets/animated_effects.dart';

/// 2 Adımlı Sade İlk Açılış Kurulumu:
/// Adım 1: Meslek / Sektör Seç -> Adım 2: Aylık Net veya Brüt Maaş Gir -> "Başla"
void showQuickOnboardingSheet(
  BuildContext context,
  AppController controller, {
  bool isFirstLaunch = false,
}) {
  final theme = controller.currentTheme;
  int step = 0; // 0: Sektör Seç, 1: Net/Brüt Maaş Gir
  OccupationType selectedOcc = controller.settings.occupation;
  bool isGrossInput = false;
  final amountCtrl = TextEditingController(
    text: controller.settings.baseNetSalary.toStringAsFixed(0),
  );

  const sectorChoices = <(OccupationType, String, String)>[
    (
      OccupationType.factory,
      'Fabrika',
      '225s baz • 1.5x mesai • +%10 gece',
    ),
    (
      OccupationType.healthcare,
      'Sağlık / Hemşire',
      'Ayın 15\'i kesim • 24/48 nöbet • +%15 gece',
    ),
    (
      OccupationType.security,
      'Özel Güvenlik 5188',
      '8/12/24 nöbet • UBGT 2.0x • 30dk mola',
    ),
    (
      OccupationType.publicWorker4D,
      '4/D Kamu',
      'Ayın 15\'i kesim • TİS 1.6x • +%20 gece',
    ),
    (
      OccupationType.retail,
      'Market / Mağaza',
      'Esnek vardiya • Resmi tatil 2.0x',
    ),
    (
      OccupationType.whiteCollar,
      'Özel Sektör',
      '195s baz (40s/hafta) • Sabit maaş + mesai',
    ),
  ];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: !isFirstLaunch,
    enableDrag: !isFirstLaunch,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final parsedAmount = double.tryParse(
                amountCtrl.text
                    .trim()
                    .replaceAll('.', '')
                    .replaceAll(',', '.'),
              ) ??
              PayrollEngine2027.minWageNet2027;
          final resolvedNet = isGrossInput
              ? PayrollEngine2027.calculateSingleMonthNetFromGross(
                  parsedAmount.clamp(1000.0, 999999.0),
                  0,
                  0,
                )
              : parsedAmount.clamp(1000.0, 999999.0);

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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          step == 0 ? 'ADIM 1 / 2' : 'ADIM 2 / 2',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            color: theme.primary,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (!isFirstLaunch)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        )
                      else
                        TextButton(
                          onPressed: () {
                            controller.updateSettings(
                              controller.settings
                                  .copyWith(hasCompletedOnboarding: true),
                              protectHistoryOnRaise: false,
                            );
                            Navigator.pop(ctx);
                          },
                          child: Text(
                            'Atla',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: theme.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: step == 0 ? 0.5 : 1.0,
                      minHeight: 5,
                      backgroundColor: theme.surfaceAlt,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (step == 0) ...[
                    Text(
                      'Meslek / Sektörünü Seç',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Saatlik mesai bazın, gece farkın ve hesap kesim günün otomatik ayarlansın.',
                      style:
                          TextStyle(fontSize: 12, color: theme.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: sectorChoices.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.75,
                      ),
                      itemBuilder: (_, idx) {
                        final (occ, label, sub) = sectorChoices[idx];
                        final active = selectedOcc == occ;
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setSheetState(() => selectedOcc = occ);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: active
                                  ? theme.primary.withValues(alpha: 0.12)
                                  : theme.surfaceAlt,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: active ? theme.primary : theme.cardBorder,
                                width: active ? 1.7 : 1.0,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      occ.icon,
                                      size: 17,
                                      color: active
                                          ? theme.primary
                                          : theme.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: active
                                              ? theme.primary
                                              : theme.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  sub,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1.25,
                                    color: theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setSheetState(() => step = 1);
                        },
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: const Text(
                          'Devam Et',
                          style: TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 14.5),
                        ),
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Aylık Maaşını Gir',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Diğer tüm detayları (yan hak, mola, kesim günü) dilediğinde Ayarlar\'dan değiştirebilirsin.',
                      style:
                          TextStyle(fontSize: 12, color: theme.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(
                              child: Text('Aylık Net Maaş',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12)),
                            ),
                            selected: !isGrossInput,
                            onSelected: (_) => setSheetState(() {
                              if (isGrossInput) {
                                isGrossInput = false;
                                amountCtrl.text =
                                    resolvedNet.toStringAsFixed(0);
                              }
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Center(
                              child: Text('Aylık Brüt Maaş',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12)),
                            ),
                            selected: isGrossInput,
                            onSelected: (_) => setSheetState(() {
                              if (!isGrossInput) {
                                isGrossInput = true;
                                amountCtrl.text = PayrollEngine2027
                                    .estimateGrossFromNetJanuary(resolvedNet)
                                    .toStringAsFixed(0);
                              }
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setSheetState(() {}),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: theme.textPrimary,
                      ),
                      decoration: InputDecoration(
                        labelText: isGrossInput
                            ? 'Aylık Brüt Maaş (₺)'
                            : 'Aylık Net Maaş (₺)',
                        suffixText: '₺',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isGrossInput
                                ? '2027 Tahmini Net: ${formatTL(resolvedNet, decimals: 0)}'
                                : 'Saatlik Mesai Bazı (${selectedOcc.defaultMonthlyHours}s): ${formatTL(resolvedNet / selectedOcc.defaultMonthlyHours)}/s',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: theme.primary,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            setSheetState(() {
                              amountCtrl.text = (isGrossInput
                                      ? PayrollEngine2027.minWageGross2027
                                      : PayrollEngine2027.minWageNet2027)
                                  .toStringAsFixed(0);
                            });
                          },
                          child: Text(
                            '2027 Asgari',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: theme.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          onPressed: () => setSheetState(() => step = 0),
                          child: const Text(
                            'Geri',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () {
                              HapticFeedback.heavyImpact();
                              controller.applyOccupationPreset(selectedOcc);
                              controller.completeQuickOnboarding(
                                fullName: controller.settings.fullName,
                                workMode: selectedOcc.defaultWorkMode,
                                baseNetSalary: resolvedNet,
                                dailyWage: resolvedNet / 30.0,
                                payCutoffDay: selectedOcc.defaultCutoffDay,
                                initialRotationPattern: const [],
                              );
                              Navigator.pop(ctx);
                            },
                            icon: const Icon(Icons.check_circle_rounded,
                                size: 18),
                            label: const Text(
                              'Başla',
                              style: TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
