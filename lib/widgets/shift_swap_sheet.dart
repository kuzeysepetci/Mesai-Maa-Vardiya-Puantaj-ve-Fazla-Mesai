import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';

/// 3. Görsel ("Log a swap in seconds") tarzı sade, tek dokunuşlu Vardiya Takası / Devir Kaydetme Ekranı
void showShiftSwapSheet(BuildContext context, AppController controller) {
  final theme = controller.currentTheme;
  final t = controller.trEn;
  final colleagueCtrl = TextEditingController();
  bool isSwapMode = true; // true: Takas, false: Devir/Yerine Bakma
  DateTime selectedDate = DateTime(
    controller.selectedYear,
    controller.selectedMonth,
    DateTime.now().day.clamp(1, 28),
  );
  ShiftType newShiftForYou = ShiftType.morning;
  String status = 'Onaylandı';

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
          final monthName =
              PayrollEngine2027.turkishMonths[selectedDate.month - 1];
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: theme.cardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const SizedBox(width: 40),
                      Expanded(
                        child: Center(
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: const BoxDecoration(
                              color: Color(0xFF1D4ED8),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.swap_horiz_rounded,
                                color: Colors.white, size: 24),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: Icon(Icons.close_rounded,
                            color: theme.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      t('Vardiya Takası & Devir', 'Offer or Swap Shift'),
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Text(
                      t('İş arkadaşıyla değiştirdiğin veya devrettiğin vardiyayı saniyeler içinde takvimine işle.',
                          'Record a shift trade or cover with a teammate in seconds.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t('İŞ ARKADAŞI', 'COLLEAGUE'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: colleagueCtrl,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.person_outline_rounded,
                          size: 19),
                      hintText: t('Örn: Ahmet Yılmaz', 'Colleague name'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    t('DEĞİŞİM TÜRÜ', 'TYPE'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => setSheetState(() => isSwapMode = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: isSwapMode
                                  ? theme.secondary.withValues(alpha: 0.14)
                                  : theme.surfaceAlt,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: isSwapMode
                                    ? theme.secondary
                                    : theme.cardBorder,
                                width: isSwapMode ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.swap_horiz_rounded,
                                    size: 17,
                                    color: isSwapMode
                                        ? theme.secondary
                                        : theme.textSecondary),
                                const SizedBox(width: 6),
                                Text(
                                  t('Takas (Karşılıklı)', 'Swap'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: isSwapMode
                                        ? theme.textPrimary
                                        : theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => setSheetState(() => isSwapMode = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: !isSwapMode
                                  ? theme.primary.withValues(alpha: 0.14)
                                  : theme.surfaceAlt,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: !isSwapMode
                                    ? theme.primary
                                    : theme.cardBorder,
                                width: !isSwapMode ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person_add_alt_1_outlined,
                                    size: 17,
                                    color: !isSwapMode
                                        ? theme.primary
                                        : theme.textSecondary),
                                const SizedBox(width: 6),
                                Text(
                                  t('Devir / Yerine Bak', 'Cover'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: !isSwapMode
                                        ? theme.textPrimary
                                        : theme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: theme.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              t('Tarih', 'Date'),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: theme.textSecondary,
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => setSheetState(() {
                                    selectedDate = selectedDate
                                        .subtract(const Duration(days: 1));
                                  }),
                                  icon: const Icon(Icons.chevron_left_rounded,
                                      size: 18),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: theme.surface,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${selectedDate.day} $monthName ${selectedDate.year}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => setSheetState(() {
                                    selectedDate = selectedDate
                                        .add(const Duration(days: 1));
                                  }),
                                  icon: const Icon(Icons.chevron_right_rounded,
                                      size: 18),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t('Senin Yeni Vardiyan:', 'Your Updated Shift:'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final s in [
                              ShiftType.morning,
                              ShiftType.evening,
                              ShiftType.night,
                              ShiftType.watch24,
                              ShiftType.off,
                            ])
                              ChoiceChip(
                                label: Text(s.label,
                                    style: const TextStyle(fontSize: 11.5)),
                                selected: newShiftForYou == s,
                                onSelected: (_) =>
                                    setSheetState(() => newShiftForYou = s),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t('DURUM', 'STATUS'),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final st in ['Bekliyor', 'Onaylandı', 'Tamamlandı'])
                        ChoiceChip(
                          label: Text(st, style: const TextStyle(fontSize: 11.5)),
                          selected: status == st,
                          onSelected: (_) => setSheetState(() => status = st),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        t('Vazgeç', 'Cancel'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0B1324),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        HapticFeedback.heavyImpact();
                        final colleague = colleagueCtrl.text.trim().isEmpty
                            ? t('İş Arkadaşı', 'Colleague')
                            : colleagueCtrl.text.trim();
                        final existing = controller.entryForDate(selectedDate);
                        final swapNote = isSwapMode
                            ? 'Takas: $colleague ($status)'
                            : 'Devir: $colleague ($status)';
                        controller.upsertEntry(
                          existing.copyWith(
                            shift: newShiftForYou,
                            note: swapNote,
                          ),
                          celebrate: true,
                        );
                        Navigator.pop(ctx);
                        controller.dispatchRealNotification(
                          title: t('Vardiya Takası İşlendi',
                              'Shift Swap Saved'),
                          body:
                              '${selectedDate.day} $monthName → ${newShiftForYou.label} ($swapNote)',
                        );
                      },
                      child: Text(
                        t('Takası Kaydet ve Takvime İşle', 'Save Shift Swap'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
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
