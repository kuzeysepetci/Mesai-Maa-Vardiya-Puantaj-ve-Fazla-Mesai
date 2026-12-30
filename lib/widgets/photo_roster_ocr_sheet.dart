import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';

/// 1. Görsel (Shift2Cal) birebir uyarlaması:
/// Koyu üst başlık barı + yükselen beyaz yuvarlak sayfa + 3 alt alta ferah dokunmatik kart
/// + gün gün tam düzenlenebilir doğrulama ızgarası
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
    final current = draftDays[index];
    ShiftType tempShift = current.shift;
    double tempOt = current.overtime;

    await showDialog(
      context: ctx,
      builder: (dCtx) {
        return StatefulBuilder(
          builder: (dCtx, setDlgState) {
            return AlertDialog(
              backgroundColor: theme.surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22)),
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
                    t('Bu Güne Fazla Mesai (Saat):', 'Overtime Hours:'),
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
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0B1324),
                    foregroundColor: Colors.white,
                  ),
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
    backgroundColor: const Color(0xFF1D212A),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final sheetBg = theme.isDark ? theme.surface : Colors.white;
          final tileBg = theme.isDark
              ? theme.surfaceAlt
              : const Color(0xFFF4F5F7);
          final tileBorder = theme.isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFEAECEF);

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.88,
            minChildSize: 0.60,
            maxChildSize: 0.95,
            builder: (_, scrollCtrl) {
              return Column(
                children: [
                  // ── SHIFT2CAL KOYU ÜST BAR ──
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    child: Row(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(11),
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(Icons.arrow_back_rounded,
                                color: Colors.white, size: 19),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.2,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text: 'Mesai',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      TextSpan(
                                        text: '2',
                                        style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.50)),
                                      ),
                                      const TextSpan(
                                        text: 'Takvim',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF38BDF8)
                                        .withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFF38BDF8)
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: const Text(
                                    'BETA',
                                    style: TextStyle(
                                      color: Color(0xFFBAE6FD),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 36),
                      ],
                    ),
                  ),
                  // ── YÜKSELEN FERAH BEYAZ SAYFA ──
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: sheetBg,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(30),
                        ),
                      ),
                      child: ListView(
                        controller: scrollCtrl,
                        padding: EdgeInsets.fromLTRB(
                          22,
                          24,
                          22,
                          MediaQuery.of(ctx).viewInsets.bottom + 24,
                        ),
                        children: [
                          Text(
                            t('Harika! Çizelgeni\ntaramaya hazırız',
                                'Perfect! Everything is\nready to get started'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            t('Fotoğraf çek veya çizelge dosyanı seç,\ngerisini biz otomatik yerleştirip halledelim!',
                                'Take a photo or upload your calendar,\nwe\'ll handle the rest!'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.38,
                              color: theme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 1. BÜYÜK ÖNERİLEN KART (Choose your file / Recommended - Shift2Cal 1:1)
                          InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: isScanning
                                ? null
                                : () => runScan(
                                      fromCamera: false,
                                      ctx: ctx,
                                      setSheetState: setSheetState,
                                    ),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 28, horizontal: 18),
                              decoration: BoxDecoration(
                                color: tileBg,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: tileBorder),
                              ),
                              child: Column(
                                children: [
                                  if (isScanning)
                                    const SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2.5),
                                    )
                                  else
                                    Icon(Icons.upload_file_outlined,
                                        size: 28, color: theme.textPrimary),
                                  const SizedBox(height: 10),
                                  Text(
                                    isScanning
                                        ? t('Çizelge otomatik taranıyor...',
                                            'Scanning schedule...')
                                        : t('Çizelge dosyanı / ekran görüntüsünü seç',
                                            'Choose your file'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFDE047),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFFACC15)
                                              .withValues(alpha: 0.45),
                                          blurRadius: 12,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.auto_awesome_rounded,
                                          size: 13.5,
                                          color: Color(0xFF1E293B),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          t('Önerilen', 'Recommended'),
                                          style: const TextStyle(
                                            color: Color(0xFF1E293B),
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 11),

                          // 2. FOTOĞRAF ÇEK KARTI (Take a photo)
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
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
                                  vertical: 19, horizontal: 16),
                              decoration: BoxDecoration(
                                color: tileBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: tileBorder),
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.photo_camera_outlined,
                                      size: 24, color: theme.textPrimary),
                                  const SizedBox(height: 7),
                                  Text(
                                    t('Fotoğraf Çek', 'Take a photo'),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 11),

                          // 3. GALERİDEN SEÇ / ÖRNEK DENE KARTI (Select a photo)
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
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
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 19, horizontal: 16),
                              decoration: BoxDecoration(
                                color: tileBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: tileBorder),
                              ),
                              child: Column(
                                children: [
                                  Icon(Icons.photo_outlined,
                                      size: 24, color: theme.textPrimary),
                                  const SizedBox(height: 7),
                                  Text(
                                    t('Örnek Çizelge ile Hemen Dene',
                                        'Try Sample Roster'),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(
                              t('Taranınca Takvime Otomatik Yerleştir',
                                  'Auto-place directly into calendar'),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: theme.textSecondary,
                              ),
                            ),
                            value: autoPlaceAfterScan,
                            onChanged: (v) =>
                                setSheetState(() => autoPlaceAfterScan = v),
                          ),

                          if (previewBytes != null ||
                              pickedFileName != null) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: tileBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tileBorder),
                              ),
                              child: Row(
                                children: [
                                  if (previewBytes != null)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(
                                        previewBytes!,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  else
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: theme.primary
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(Icons.table_view_rounded,
                                          color: theme.primary),
                                    ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pickedFileName ?? 'Cizelge.png',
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
                                              ? t('Metin okundu • Günlere dokunup düzenleyebilirsin',
                                                  'Scanned • Tap or long-press any day to edit')
                                              : t('Taslak çıkarıldı • İstediğin günü düzeltebilirsin',
                                                  'Draft extracted • Tap any day to customize'),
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

                          if (draftDays.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD97706)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: const Color(0xFFD97706)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded,
                                      size: 15, color: Color(0xFFB45309)),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      t(
                                        'Otomatik okuma sonuçlarını kaydetmeden önce kontrol edin.',
                                        'Please verify auto-scanned results before saving.',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: ocrTextCtrl,
                              maxLines: 2,
                              onChanged: (val) {
                                draftDays =
                                    controller.parseScheduleFromOcrText(val);
                                setSheetState(() {});
                              },
                              decoration: InputDecoration(
                                labelText: t(
                                    'Okunan Çizelge Metni (Düzenlenebilir)',
                                    'Recognized Text (Editable)'),
                                isDense: true,
                              ),
                            ),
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
                                    horizontal: 11, vertical: 8),
                                decoration: BoxDecoration(
                                  color: theme.primary.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Text(
                                  t(
                                    'Otomatik Algılandı: $mCnt Gündüz • $eCnt Akşam • $nCnt Gece/Nöbet • $oCnt İzin',
                                    'Auto-Detected: $mCnt Day • $eCnt Eve • $nCnt Night • $oCnt Off',
                                  ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: theme.primary,
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                            Text(
                              t('$monthName ${controller.selectedYear} Önizleme (Dokun: Vardiya • Uzun Bas: +Mesai)',
                                  '$monthName Review (Tap: Shift • Long-press: +OT)'),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: theme.textPrimary,
                              ),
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
                                    final currIdx =
                                        cycleOrder.indexOf(item.shift);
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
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
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0B1324),
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                onPressed: () {
                                  HapticFeedback.heavyImpact();
                                  controller
                                      .applyVerifiedOcrSchedule(draftDays);
                                  Navigator.pop(ctx);
                                },
                                child: Text(
                                  t('Doğrula ve $monthName Takvimine Aktar',
                                      'Confirm & Import to $monthName'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14),
                                ),
                              ),
                            ),
                          ] else ...[
                            const SizedBox(height: 8),
                            Center(
                              child: TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text(
                                  t('Şimdilik geç', 'Maybe later'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: theme.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}
