import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';

/// Fotoğraftan Vardiya Çizelgesi Okuma (Android Kamera/Galeri ML Kit OCR + Web OCR)
/// + Gün Gün Tam Düzenlenebilir Doğrulama ve Onay Ekranı
void showPhotoRosterOcrSheet(BuildContext context, AppController controller) {
  final theme = controller.currentTheme;
  final t = controller.trEn;
  final monthName =
      PayrollEngine2027.turkishMonths[controller.selectedMonth - 1];

  Uint8List? previewBytes;
  String? pickedFileName;
  bool isScanning = false;
  bool usedLiveOcr = false;
  bool autoPlaceAfterScan = false;

  final ocrTextCtrl = TextEditingController();
  List<({int day, ShiftType shift, double overtime})> draftDays = [];

  const cycleOrder = [
    ShiftType.morning,
    ShiftType.evening,
    ShiftType.night,
    ShiftType.watch24,
    ShiftType.off,
    ShiftType.annualLeave,
  ];

  Future<void> runScan({
    required bool fromCamera,
    required BuildContext ctx,
    required void Function(VoidCallback) setSheetState,
  }) async {
    setSheetState(() => isScanning = true);
    final res = await PlatformBridge.pickImageAndRunScheduleOcr(
      fromCamera: fromCamera,
    );
    if (!ctx.mounted) return;
    if (res != null) {
      previewBytes = res.bytes;
      pickedFileName = res.fileName;
      usedLiveOcr = res.usedLiveOcrEngine;
      ocrTextCtrl.text = res.recognizedText;
      draftDays = controller.parseScheduleFromOcrText(res.recognizedText);
      if (autoPlaceAfterScan && draftDays.isNotEmpty) {
        controller.applyVerifiedOcrSchedule(draftDays);
        Navigator.pop(ctx);
        return;
      }
    }
    setSheetState(() => isScanning = false);
  }

  Future<void> openSingleDayQuickEditor({
    required BuildContext ctx,
    required int index,
    required void Function(VoidCallback) setSheetState,
  }) async {
    var current = draftDays[index];
    ShiftType tempShift = current.shift;
    double tempOt = current.overtime;

    await showDialog(
      context: ctx,
      builder: (dCtx) {
        return StatefulBuilder(
          builder: (dCtx, setDlgState) {
            return AlertDialog(
              backgroundColor: theme.surface,
              title: Text(
                '${current.day} $monthName ${t("Düzenle", "Edit")}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: theme.textPrimary,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('Vardiya Seçin:', 'Select Shift:'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in cycleOrder)
                        ChoiceChip(
                          label: Text(s.label,
                              style: const TextStyle(fontSize: 11.5)),
                          selected: tempShift == s,
                          onSelected: (_) =>
                              setDlgState(() => tempShift = s),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    t('Bu Güne Fazla Mesai (Saat):',
                        'Overtime Hours for This Day:'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final h in [0.0, 1.0, 2.0, 3.0, 4.0, 6.0])
                        ChoiceChip(
                          label: Text(
                            h == 0 ? t('Yok', 'None') : '+${h.toInt()}s',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: tempOt == h,
                          onSelected: (_) => setDlgState(() => tempOt = h),
                        ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dCtx),
                  child: Text(t('İptal', 'Cancel')),
                ),
                FilledButton(
                  onPressed: () {
                    setSheetState(() {
                      draftDays[index] = (
                        day: current.day,
                        shift: tempShift,
                        overtime: tempOt,
                      );
                    });
                    Navigator.pop(dCtx);
                  },
                  child: Text(t('Uygula', 'Apply')),
                ),
              ],
            );
          },
        );
      },
    );
  }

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
              16,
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
                          color: theme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(Icons.document_scanner_outlined,
                            color: theme.primary, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('Fotoğraftan Vardiya Çizelgesi Okuyucu',
                                  'Photo Schedule OCR Scanner'),
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: theme.textPrimary,
                              ),
                            ),
                            Text(
                              t('Panodaki çizelgenin fotoğrafını çek veya WhatsApp\'tan seç — günleri kendin düzenleyip onayla.',
                                  'Capture or pick a roster photo, customize any day, then save cleanly.'),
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
                  // 2. Görsel (Shift2Cal) tarzı ferah, 3 büyük dokunmatik kart + Oto-Yerleştirme
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: isScanning
                        ? null
                        : () => runScan(
                              fromCamera: true,
                              ctx: ctx,
                              setSheetState: setSheetState,
                            ),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 14),
                      decoration: BoxDecoration(
                        color: theme.surfaceAlt,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: theme.primary.withValues(alpha: 0.30)),
                      ),
                      child: Column(
                        children: [
                          isScanning
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5),
                                )
                              : Icon(Icons.photo_camera_outlined,
                                  size: 28, color: theme.primary),
                          const SizedBox(height: 7),
                          Text(
                            isScanning
                                ? t('Çizelge Otomatik Taranıyor...',
                                    'Scanning Roster Automatically...')
                                : t('Çizelge Fotoğrafı Çek (Kamera)',
                                    'Take a Roster Photo'),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDE047),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              t('Önerilen • Çevrimdışı Otomatik Tarama',
                                  'Recommended • Auto OCR'),
                              style: const TextStyle(
                                color: Color(0xFF1E293B),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: isScanning
                              ? null
                              : () => runScan(
                                    fromCamera: false,
                                    ctx: ctx,
                                    setSheetState: setSheetState,
                                  ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 13, horizontal: 10),
                            decoration: BoxDecoration(
                              color: theme.surfaceAlt,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: theme.cardBorder),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.photo_library_outlined,
                                    size: 18, color: theme.primary),
                                const SizedBox(width: 7),
                                Text(
                                  t('Galeriden Seç', 'Select Photo'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: theme.textPrimary,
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
                          borderRadius: BorderRadius.circular(15),
                          onTap: isScanning
                              ? null
                              : () {
                                  HapticFeedback.selectionClick();
                                  final pattern =
                                      controller.settings.occupation ==
                                              OccupationType.healthcare
                                          ? '24 İ İ 24 İ İ'
                                          : 'G G A A N N İ İ';
                                  pickedFileName =
                                      'Ornek_Aylik_Vardiya_Listesi.jpg';
                                  usedLiveOcr = true;
                                  ocrTextCtrl.text = pattern;
                                  draftDays = controller
                                      .parseScheduleFromOcrText(pattern);
                                  setSheetState(() {});
                                },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                vertical: 13, horizontal: 10),
                            decoration: BoxDecoration(
                              color: theme.surfaceAlt,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: theme.cardBorder),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.auto_awesome_outlined,
                                    size: 17, color: theme.secondary),
                                const SizedBox(width: 6),
                                Text(
                                  t('Örnek Dene', 'Try Sample'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: theme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      t('Taranınca Takvime Otomatik Yerleştir',
                          'Auto-Place Directly Into Calendar After Scan'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.textPrimary,
                      ),
                    ),
                    value: autoPlaceAfterScan,
                    onChanged: (v) =>
                        setSheetState(() => autoPlaceAfterScan = v),
                  ),
                  if (previewBytes != null || pickedFileName != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.surfaceAlt,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: theme.cardBorder),
                      ),
                      child: Row(
                        children: [
                          if (previewBytes != null)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                previewBytes!,
                                width: 54,
                                height: 54,
                                fit: BoxFit.cover,
                              ),
                            )
                          else
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: theme.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.table_view_rounded,
                                  color: theme.primary),
                            ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pickedFileName ?? 'Vardiya_Cizelgesi.png',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                Text(
                                  usedLiveOcr
                                      ? t('Metin okundu • Aşağıdaki günleri dilediğin gibi düzenleyebilirsin',
                                          'Text recognized • Tap or long-press any day below to customize')
                                      : t('Fotoğraf bulanıksa aşağıdaki metni veya günleri kendin düzeltebilirsin',
                                          'Blurry photo? Adjust the text or tap any day below directly'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: theme.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: ocrTextCtrl,
                    maxLines: 2,
                    onChanged: (val) {
                      draftDays = controller.parseScheduleFromOcrText(val);
                      setSheetState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: t(
                          'Okunan Çizelge Metni (Kendin Düzenleyebilirsin: G G A A N N İ İ veya 01 Gündüz +2)',
                          'Recognized Roster Text (Fully Editable)'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  if (draftDays.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Builder(builder: (_) {
                      final mCnt = draftDays
                          .where((d) => d.shift == ShiftType.morning)
                          .length;
                      final eCnt = draftDays
                          .where((d) => d.shift == ShiftType.evening)
                          .length;
                      final nCnt = draftDays
                          .where((d) =>
                              d.shift == ShiftType.night ||
                              d.shift == ShiftType.watch24)
                          .length;
                      final oCnt = draftDays
                          .where((d) =>
                              d.shift == ShiftType.off ||
                              d.shift == ShiftType.annualLeave)
                          .length;
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: theme.primary.withValues(alpha: 0.25)),
                        ),
                        child: Text(
                          t(
                            'Otomatik Algılandı: $mCnt Gündüz • $eCnt Akşam • $nCnt Gece/Nöbet • $oCnt İzin',
                            'Auto-Detected: $mCnt Morning • $eCnt Evening • $nCnt Night • $oCnt Off',
                          ),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: theme.primary,
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            t('$monthName ${controller.selectedYear} Önizleme (Dokun: Vardiya Değiş • Uzun Bas: +Mesai)',
                                '$monthName ${controller.selectedYear} Review (Tap: Shift • Long-Press: +OT)'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: theme.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${draftDays.length} ${t("Gün", "Days")}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: theme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: draftDays.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        childAspectRatio: 0.96,
                      ),
                      itemBuilder: (context, i) {
                        final item = draftDays[i];
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            final currIdx = cycleOrder.indexOf(item.shift);
                            final nextShift = cycleOrder[
                                (currIdx + 1) % cycleOrder.length];
                            setSheetState(() {
                              draftDays[i] = (
                                day: item.day,
                                shift: nextShift,
                                overtime: item.overtime,
                              );
                            });
                          },
                          onLongPress: () {
                            HapticFeedback.mediumImpact();
                            openSingleDayQuickEditor(
                              ctx: ctx,
                              index: i,
                              setSheetState: setSheetState,
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: item.shift.badgeColor
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: item.overtime > 0
                                    ? theme.secondary
                                    : item.shift.badgeColor
                                        .withValues(alpha: 0.7),
                                width: item.overtime > 0 ? 1.5 : 1.0,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${item.day}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                Text(
                                  item.shift.shortCode,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: item.shift.badgeColor,
                                  ),
                                ),
                                if (item.overtime > 0)
                                  Text(
                                    '+${item.overtime.toStringAsFixed(item.overtime % 1 == 0 ? 0 : 1)}s',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w900,
                                      color: theme.secondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () {
                          HapticFeedback.heavyImpact();
                          controller.applyVerifiedOcrSchedule(draftDays);
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.check_circle_rounded),
                        label: Text(
                          t('Doğrula ve $monthName Takvimine Aktar',
                              'Confirm & Import to $monthName Calendar'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900, fontSize: 13.5),
                        ),
                      ),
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
