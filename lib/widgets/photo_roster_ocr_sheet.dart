import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';

/// Koyu üst başlık barı + yükselen yuvarlak sayfa + 3 dokunmatik tarama kartı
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
  final rowSearchCtrl = TextEditingController();
  List<({String name, String rawRow})> detectedPersonRows = [];
  String? selectedPersonName;
  List<({int day, ShiftType shift, double overtime, bool uncertain})>
      draftDays = [];

  const cycleOrder = [
    ShiftType.morning,
    ShiftType.evening,
    ShiftType.night,
    ShiftType.watch24,
    ShiftType.off,
    ShiftType.annualLeave,
    ShiftType.sickLeave,
  ];

  void hydrateFromRecognizedText(String rawText) {
    ocrTextCtrl.text = rawText;
    detectedPersonRows = controller.extractRosterRowsFromOcrText(rawText);
    if (detectedPersonRows.length >= 2) {
      selectedPersonName = detectedPersonRows.first.name;
      draftDays =
          controller.parseScheduleFromOcrText(detectedPersonRows.first.rawRow);
    } else {
      selectedPersonName = null;
      draftDays = controller.parseScheduleFromOcrText(rawText);
    }
  }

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
      hydrateFromRecognizedText(res.recognizedText);
      if (autoPlaceAfterScan &&
          draftDays.isNotEmpty &&
          detectedPersonRows.length < 2) {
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
                        uncertain: false,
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
                  // ── KOYU ÜST BAR ──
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
                  // ── YÜKSELEN FERAH SAYFA ──
                  Expanded(
                    child: Material(
                      color: sheetBg,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(30),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SafeArea(
                        top: false,
                        child: ListView(
                          controller: scrollCtrl,
                          padding: EdgeInsets.fromLTRB(
                            22,
                            24,
                            22,
                            MediaQuery.of(ctx).viewInsets.bottom +
                                MediaQuery.of(ctx).viewPadding.bottom +
                                24,
                          ),
                          children: [
                          Text(
                            t('Vardiya Çizelgesini Tara',
                                'Scan Shift Roster'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              height: 1.2,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t('Aylık çizelge fotoğrafını çekin veya galeriden seçin; vardiya ve mesai kayıtlarını otomatik çıkaralım.',
                                'Take a photo or choose a roster image to automatically extract shifts and overtime.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.2,
                              height: 1.38,
                              color: theme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 1. BÜYÜK ÖNERİLEN KART (Dosya / Ekran Görüntüsü Seç)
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
                                        (controller.settings.occupation ==
                                                    OccupationType.healthcare ||
                                                controller
                                                        .settings.occupation ==
                                                    OccupationType.emergency112)
                                            ? 'Ayşe Yılmaz: 24 İ İ 24 İ İ 24 İ İ\nMehmet Kaya: G G A A N N İ İ G'
                                            : 'Ahmet Demir: G G A A N N İ İ\nZeynep Kaya: 08-16 08-16 16-24 16-24 24-08 24-08 HT HT';
                                    pickedFileName =
                                        'Ornek_Aylik_Vardiya_Listesi.jpg';
                                    usedLiveOcr = true;
                                    hydrateFromRecognizedText(pattern);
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
                            if (detectedPersonRows.length >= 2) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: tileBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: tileBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t(
                                        'Çoklu Personel Algılandı — Kendi Satırını Seç:',
                                        'Multiple Staff Detected — Pick Your Row:',
                                      ),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    TextField(
                                      controller: rowSearchCtrl,
                                      onChanged: (_) => setSheetState(() {}),
                                      decoration: InputDecoration(
                                        hintText: t('İsim ara...', 'Search name...'),
                                        prefixIcon:
                                            const Icon(Icons.search_rounded, size: 17),
                                        isDense: true,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final row in detectedPersonRows.where(
                                          (r) => r.name.toLowerCase().contains(
                                                rowSearchCtrl.text
                                                    .trim()
                                                    .toLowerCase(),
                                              ),
                                        ))
                                          ChoiceChip(
                                            label: Text(row.name,
                                                style: const TextStyle(
                                                    fontSize: 11.5)),
                                            selected:
                                                selectedPersonName == row.name,
                                            onSelected: (_) {
                                              HapticFeedback.selectionClick();
                                              setSheetState(() {
                                                selectedPersonName = row.name;
                                                draftDays = controller
                                                    .parseScheduleFromOcrText(
                                                        row.rawRow);
                                              });
                                            },
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            TextField(
                              controller: ocrTextCtrl,
                              maxLines: 2,
                              onChanged: (val) {
                                hydrateFromRecognizedText(val);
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
                              final uncCnt =
                                  draftDays.where((d) => d.uncertain).length;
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
                                    'Özet (${draftDays.length} Gün): $mCnt Gündüz • $eCnt Akşam • $nCnt Gece • $oCnt İzin${uncCnt > 0 ? " • $uncCnt Belirsiz (Sarı)" : ""}',
                                    'Detected (${draftDays.length}d): $mCnt Day • $eCnt Eve • $nCnt Night • $oCnt Off${uncCnt > 0 ? " • $uncCnt Check" : ""}',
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
                                        uncertain: false,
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
                                      color: item.uncertain
                                          ? const Color(0xFFF59E0B)
                                              .withValues(alpha: 0.18)
                                          : item.shift.badgeColor
                                              .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: item.uncertain
                                            ? const Color(0xFFD97706)
                                            : (item.overtime > 0
                                                ? theme.secondary
                                                : item.shift.badgeColor
                                                    .withValues(alpha: 0.7)),
                                        width: (item.uncertain ||
                                                item.overtime > 0)
                                            ? 1.7
                                            : 1.0,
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
