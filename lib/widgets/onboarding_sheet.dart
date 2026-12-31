import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/occupation_matcher.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import '../widgets/animated_effects.dart';

/// 3 Adımlı Hızlı ve Kişisel İlk Açılış Kurulum Sihirbazı (15–20 sn):
/// Adım 1: Mesleğini Seç veya Kendi Mesleğini Yaz (otomatik profil eşleştirme)
/// Adım 2: Maaş (Net / Brüt / Yevmiye), Çalışma Modeli ve Hesap Kesim Günü
/// Adım 3: Kişisel Özet & "Kendi Bordromu Başlat" (köşede opsiyonel "Örnek veriyle göz at")
void showQuickOnboardingSheet(
  BuildContext context,
  AppController controller, {
  bool isFirstLaunch = false,
}) {
  final theme = controller.currentTheme;
  int step = 0; // 0: Meslek, 1: Maaş & Tip, 2: Hazır
  OccupationType selectedOcc = controller.settings.occupation;
  WorkMode selectedMode = controller.settings.workMode;
  int cutoffDay = controller.settings.payCutoffDay;
  bool isGrossInput = false;

  final customJobCtrl = TextEditingController(
    text: controller.settings.customOccupationLabel,
  );
  String? autoMatchNote;
  String? modeConvertNotice;

  final initialPay = controller.settings.workMode == WorkMode.dailyWage
      ? controller.settings.dailyWage
      : controller.settings.baseNetSalary;
  final amountCtrl = TextEditingController(
    text: initialPay > 0 ? initialPay.toStringAsFixed(0) : '',
  );

  const popularSectors = <OccupationType>[
    OccupationType.factory,
    OccupationType.cncTechnician,
    OccupationType.healthcare,
    OccupationType.security,
    OccupationType.publicWorker4D,
    OccupationType.marketCashier,
    OccupationType.cafeBarista,
    OccupationType.whiteCollar,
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
          final rawText = amountCtrl.text
              .trim()
              .replaceAll('.', '')
              .replaceAll(',', '.');
          final parsedAmount = double.tryParse(rawText) ?? 0.0;

          final resolvedNet = selectedMode == WorkMode.dailyWage
              ? (parsedAmount * 26.0)
              : (isGrossInput && parsedAmount > 0
                  ? PayrollEngine2027.calculateSingleMonthNetFromGross(
                      parsedAmount.clamp(0.0, 9999999.0),
                      0,
                      0,
                    )
                  : parsedAmount.clamp(0.0, 9999999.0));
          final resolvedDaily = selectedMode == WorkMode.dailyWage
              ? parsedAmount.clamp(0.0, 999999.0)
              : (resolvedNet / 26.0);
          final previewSummary = PayrollEngine2027.calculatePeriodSummary(
            year: controller.selectedYear,
            month: controller.selectedMonth,
            settings: controller.settings.copyWith(
              occupation: selectedOcc,
              workMode: selectedMode,
              baseNetSalary: resolvedNet,
              dailyWage: resolvedDaily,
              payCutoffDay: cutoffDay,
              monthlyStandardHours: selectedOcc.defaultMonthlyHours,
              weekdayMultiplier: selectedOcc.defaultWeekdayMult,
            ),
            entries: controller.entries,
            remoteHolidays: controller.remoteHolidays,
          );
          final hourlyRate = selectedMode == WorkMode.dailyWage
              ? (resolvedDaily / 7.5)
              : (resolvedNet / selectedOcc.defaultMonthlyHours);
          final isHighDailyWageWarning =
              selectedMode == WorkMode.dailyWage && parsedAmount > 15000.0;
          final displayJob = customJobCtrl.text.trim().isNotEmpty
              ? customJobCtrl.text.trim()
              : selectedOcc.label;

          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.90,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'ADIM ${step + 1} / 3',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: theme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isFirstLaunch)
                        Flexible(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                            ),
                            onPressed: () {
                              controller.loadSampleDemoData();
                              Navigator.pop(ctx);
                            },
                            child: Text(
                              'Örnek veriyle göz at',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.2,
                                fontWeight: FontWeight.w700,
                                color: theme.textSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: (step + 1) / 3.0,
                      minHeight: 5,
                      backgroundColor: theme.surfaceAlt,
                      color: theme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── ADIM 1: MESLEĞİN ──
                  if (step == 0) ...[
                    Text(
                      'Mesleğini Seç veya Yaz',
                      style: TextStyle(
                        fontSize: 19.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Vardiya, gece farkı, fazla mesai ve kesim günü kuralların mesleğine göre otomatik ayarlanır.',
                      style:
                          TextStyle(fontSize: 12, color: theme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: customJobCtrl,
                      onChanged: (val) {
                        if (val.trim().length >= 2) {
                          final matched =
                              OccupationMatcher.matchCustomProfession(val);
                          setSheetState(() {
                            selectedOcc = matched.occupation;
                            selectedMode = matched.occupation.defaultWorkMode;
                            cutoffDay = matched.occupation.defaultCutoffDay;
                            autoMatchNote = matched.reason;
                          });
                        } else {
                          setSheetState(() => autoMatchNote = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Kendi Mesleğini Yaz',
                        hintText: 'Örn. CNC, barista, şoför, aşçı',
                        prefixIcon: const Icon(Icons.search_rounded, size: 19),
                        isDense: true,
                        suffixIcon: customJobCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 17),
                                onPressed: () {
                                  customJobCtrl.clear();
                                  setSheetState(() => autoMatchNote = null);
                                },
                              )
                            : null,
                      ),
                    ),
                    if (autoMatchNote != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: theme.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: theme.accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'Mesleğine göre kurallar otomatik ayarlandı • $autoMatchNote',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: theme.accent,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final occ in popularSectors)
                          ChoiceChip(
                            avatar: Icon(occ.icon, size: 15),
                            label: Text(occ.label,
                                style: const TextStyle(fontSize: 11.5)),
                            selected: customJobCtrl.text.trim().isEmpty &&
                                selectedOcc == occ,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              customJobCtrl.clear();
                              setSheetState(() {
                                selectedOcc = occ;
                                selectedMode = occ.defaultWorkMode;
                                cutoffDay = occ.defaultCutoffDay;
                                autoMatchNote = null;
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
                              fontWeight: FontWeight.w700, fontSize: 14.5),
                        ),
                      ),
                    ),
                  ]
                  // ── ADIM 2: MAAŞ & ÇALIŞMA TİPİ ──
                  else if (step == 1) ...[
                    Text(
                      'Maaş & Çalışma Düzenin',
                      style: TextStyle(
                        fontSize: 19.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sadece gerçek rakamınla başla; dilediğinde Ayarlar\'dan güncelleyebilirsin.',
                      style:
                          TextStyle(fontSize: 12, color: theme.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final mode in WorkMode.values)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(13),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setSheetState(() {
                                    final wasDaily =
                                        selectedMode == WorkMode.dailyWage;
                                    final willBeDaily =
                                        mode == WorkMode.dailyWage;
                                    selectedMode = mode;
                                    modeConvertNotice = null;
                                    if (!wasDaily && willBeDaily) {
                                      isGrossInput = false;
                                      if (parsedAmount > 15000.0) {
                                        final dailySuggested =
                                            (parsedAmount / 26.0).round();
                                        amountCtrl.text = '$dailySuggested';
                                        modeConvertNotice =
                                            'Aylık tutar günlük yevmiye karşılığına (÷26 = $dailySuggested ₺) uyarlandı.';
                                      }
                                    } else if (wasDaily && !willBeDaily) {
                                      if (parsedAmount > 0 &&
                                          parsedAmount <= 15000.0) {
                                        final monthlySuggested =
                                            (parsedAmount * 26.0).round();
                                        amountCtrl.text = '$monthlySuggested';
                                        modeConvertNotice =
                                            'Günlük yevmiye aylık maaş karşılığına (×26 = $monthlySuggested ₺) uyarlandı.';
                                      }
                                    }
                                  });
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 9, horizontal: 6),
                                  decoration: BoxDecoration(
                                    color: selectedMode == mode
                                        ? theme.primary.withValues(alpha: 0.14)
                                        : theme.surfaceAlt,
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                      color: selectedMode == mode
                                          ? theme.primary
                                          : theme.cardBorder,
                                      width: selectedMode == mode ? 1.6 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        mode.icon,
                                        size: 18,
                                        color: selectedMode == mode
                                            ? theme.primary
                                            : theme.textSecondary,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        mode.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: selectedMode == mode
                                              ? theme.primary
                                              : theme.textPrimary,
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
                    if (selectedMode != WorkMode.dailyWage) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(
                                child: Text(
                                  'Aylık Net Maaş',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5),
                                ),
                              ),
                              selected: !isGrossInput,
                              onSelected: (_) =>
                                  setSheetState(() => isGrossInput = false),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(
                                child: Text(
                                  'Aylık Brüt Maaş',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5),
                                ),
                              ),
                              selected: isGrossInput,
                              onSelected: (_) =>
                                  setSheetState(() => isGrossInput = true),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) =>
                          setSheetState(() => modeConvertNotice = null),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: theme.textPrimary,
                      ),
                      decoration: InputDecoration(
                        labelText: selectedMode == WorkMode.dailyWage
                            ? 'Günlük Yevmiye Tutarı (₺)'
                            : (isGrossInput
                                ? 'Aylık Brüt Maaş (₺)'
                                : 'Aylık Net Maaş (₺)'),
                        hintText: selectedMode == WorkMode.dailyWage
                            ? 'Örn: 1850'
                            : 'Örn: 36521',
                        suffixText: '₺',
                      ),
                    ),
                    if (modeConvertNotice != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: theme.primary.withValues(alpha: 0.30)),
                        ),
                        child: Text(
                          modeConvertNotice!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: theme.primary,
                          ),
                        ),
                      ),
                    ],
                    if (isHighDailyWageWarning) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD97706)
                              .withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: const Color(0xFFD97706)
                                  .withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                size: 16, color: Color(0xFFB45309)),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                'Bu tutar günlük yevmiye olarak girildi (Aylık ≈ ${formatTL(previewSummary.baseEarnings, decimals: 0)}). Aylık maaş için \'Maaşlı / Vardiyalı\' seçin.',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            parsedAmount <= 0
                                ? 'Tutar girmeden de sıfırdan başlayabilirsin'
                                : (selectedMode == WorkMode.dailyWage
                                    ? 'Saatlik baz: ${formatTL(hourlyRate)}/s'
                                    : (isGrossInput
                                        ? '2027 Tahmini Net: ${formatTL(resolvedNet, decimals: 0)}'
                                        : 'Saatlik baz (${selectedOcc.defaultMonthlyHours}s): ${formatTL(hourlyRate)}/s')),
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
                              if (selectedMode == WorkMode.dailyWage) {
                                amountCtrl.text =
                                    (PayrollEngine2027.minWageNet2027 / 30.0)
                                        .toStringAsFixed(0);
                              } else {
                                amountCtrl.text = (isGrossInput
                                        ? PayrollEngine2027.minWageGross2027
                                        : PayrollEngine2027.minWageNet2027)
                                    .toStringAsFixed(0);
                              }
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
                    const SizedBox(height: 8),
                    Text(
                      'Maaş Hesap Kesim Günü',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      children: [
                        for (final d in [1, 5, 15, 20])
                          ChoiceChip(
                            label: Text(d == 1 ? 'Ayın 1\'i' : 'Ayın $d\'i',
                                style: const TextStyle(fontSize: 11.5)),
                            selected: cutoffDay == d,
                            onSelected: (_) =>
                                setSheetState(() => cutoffDay = d),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 13),
                          ),
                          onPressed: () => setSheetState(() => step = 0),
                          child: const Text('Geri',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setSheetState(() => step = 2);
                            },
                            icon: const Icon(Icons.arrow_forward_rounded,
                                size: 18),
                            label: const Text(
                              'Özeti Gör',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ]
                  // ── ADIM 3: HAZIR & BAŞLAT ──
                  else ...[
                    Text(
                      'Kişisel Bordron Hazır',
                      style: TextStyle(
                        fontSize: 19.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tertemiz boş takvim ve kendi gerçek parametrelerinle hemen başlayabilirsin.',
                      style:
                          TextStyle(fontSize: 12, color: theme.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.surfaceAlt,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.cardBorder),
                      ),
                      child: Column(
                        children: [
                          _summaryRow('Meslek / Sektör', displayJob, theme),
                          _summaryRow('Çalışma Tipi', selectedMode.title, theme),
                          _summaryRow(
                            selectedMode == WorkMode.dailyWage
                                ? 'Günlük Yevmiye (${previewSummary.workedDays} Fiili Gün)'
                                : 'Aylık Net Baz Maaş',
                            selectedMode == WorkMode.dailyWage
                                ? '${formatTL(resolvedDaily, decimals: 0)}/g → ${formatTL(previewSummary.baseEarnings, decimals: 0)}'
                                : formatTL(previewSummary.baseEarnings,
                                    decimals: 0),
                            theme,
                          ),
                          _summaryRow(
                            'Normal Saatlik (1.0x)',
                            '${formatTL(hourlyRate)}/s',
                            theme,
                          ),
                          _summaryRow(
                            'Fazla Mesai (${selectedOcc.defaultWeekdayMult}x)',
                            '${formatTL(hourlyRate * selectedOcc.defaultWeekdayMult)}/s',
                            theme,
                          ),
                          _summaryRow(
                            'Hesap Kesim Günü',
                            cutoffDay == 1 ? 'Ayın 1\'i' : 'Ayın $cutoffDay\'i',
                            theme,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                          ),
                          onPressed: () => setSheetState(() => step = 1),
                          child: const Text('Geri',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () {
                              HapticFeedback.heavyImpact();
                              if (customJobCtrl.text.trim().isNotEmpty) {
                                controller.applyCustomProfessionText(
                                  customJobCtrl.text.trim(),
                                  notify: false,
                                );
                              } else {
                                controller.applyOccupationPreset(
                                  selectedOcc,
                                  notify: false,
                                );
                              }
                              controller.completeQuickOnboarding(
                                fullName: controller.settings.fullName,
                                workMode: selectedMode,
                                baseNetSalary: resolvedNet,
                                dailyWage: resolvedDaily,
                                payCutoffDay: cutoffDay,
                                initialRotationPattern: const [],
                              );
                              Navigator.pop(ctx);
                            },
                            icon: const Icon(Icons.check_circle_rounded,
                                size: 18),
                            label: const Text(
                              'Kendi Bordromu Başlat',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            ),
            ),
          );
        },
      );
    },
  );
}

Widget _summaryRow(String label, String val, dynamic theme) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.textSecondary as Color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            val,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: theme.textPrimary as Color,
            ),
          ),
        ),
      ],
    ),
  );
}
