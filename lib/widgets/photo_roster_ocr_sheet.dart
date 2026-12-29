import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';

/// Fotoğraftan Vardiya Çizelgesi Okuma (OCR) + Gün Gün Doğrulama ve Onay Ekranı
void showPhotoRosterOcrSheet(BuildContext context, AppController controller) {
  final theme = controller.currentTheme;
  final t = controller.trEn;
  final monthName =
      PayrollEngine2027.turkishMonths[controller.selectedMonth - 1];

  Uint8List? previewBytes;
  String? pickedFileName;
  bool isScanning = false;
  bool usedLiveOcr = false;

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
                              t('WhatsApp / pano çizelge fotoğrafını yükleyin, günleri kontrol edip takvime aktarın.',
                                  'Scan a roster photo, review day-by-day shifts, and apply safely.'),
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
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: isScanning
                              ? null
                              : () async {
                                  setSheetState(() => isScanning = true);
                                  final res = await PlatformBridge
                                      .pickImageAndRunScheduleOcr();
                                  if (!ctx.mounted) return;
                                  if (res != null) {
                                    previewBytes = res.bytes;
                                    pickedFileName = res.fileName;
                                    usedLiveOcr = res.usedLiveOcrEngine;
                                    ocrTextCtrl.text = res.recognizedText;
                                    draftDays =
                                        controller.parseScheduleFromOcrText(
                                      res.recognizedText,
                                    );
                                  }
                                  setSheetState(() => isScanning = false);
                                },
                          icon: isScanning
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.add_a_photo_outlined,
                                  size: 17),
                          label: Text(
                            isScanning
                                ? t('Çizelge Okunuyor...', 'Scanning Photo...')
                                : t('Çizelge Fotoğrafı Seç',
                                    'Select Roster Photo'),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 12.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: isScanning
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                final sample =
                                    controller.settings.occupation ==
                                            OccupationType.healthcare
                                        ? '01 Nöbet 24\n02 İzin\n03 İzin\n04 Nöbet 24 +3\n05 İzin\n06 İzin\n07 Nöbet 24'
                                        : '01 Gündüz 08:00\n02 Gündüz +2\n03 Akşam 16:00\n04 Akşam\n05 Gece 00:00\n06 Gece +3\n07 İzin\n08 İzin';
                                pickedFileName = 'Ornek_Aylik_Vardiya_Listesi.jpg';
                                usedLiveOcr = true;
                                ocrTextCtrl.text = sample;
                                // Tüm aya yayılması için örnek şablonu 31 güne doldur
                                final pattern =
                                    controller.settings.occupation ==
                                            OccupationType.healthcare
                                        ? '24 İ İ 24 İ İ'
                                        : 'G G A A N N İ İ';
                                draftDays = controller
                                    .parseScheduleFromOcrText(pattern);
                                setSheetState(() {});
                              },
                        icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                        label: Text(
                          t('Örnek Dene', 'Try Sample'),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  if (previewBytes != null || pickedFileName != null) ...[
                    const SizedBox(height: 12),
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
                                      ? t('OCR metin taraması tamamlandı • Kaydetmeden önce aşağıdan kontrol edin',
                                          'OCR scan complete • Review & tap any day below to adjust')
                                      : t('Taslak döngü çıkarıldı • Metni veya günleri aşağıdan düzenleyebilirsiniz',
                                          'Draft pattern extracted • Adjust text or tap any day below'),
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: ocrTextCtrl,
                    maxLines: 2,
                    onChanged: (val) {
                      draftDays = controller.parseScheduleFromOcrText(val);
                      setSheetState(() {});
                    },
                    decoration: InputDecoration(
                      labelText: t(
                          'Okunan Çizelge Metni / Kodu (Düzenlenebilir: G G A A N N İ İ veya 01 Gündüz...)',
                          'Recognized Roster Text (Editable)'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  if (draftDays.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          t('$monthName ${controller.selectedYear} Önizleme & Onay (Güne Dokun Değiştir)',
                              '$monthName ${controller.selectedYear} Review & Confirm (Tap Day to Edit)'),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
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
                        childAspectRatio: 1.05,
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
                          child: Container(
                            decoration: BoxDecoration(
                              color: item.shift.badgeColor
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: item.shift.badgeColor
                                    .withValues(alpha: 0.7),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '${item.day}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: theme.textPrimary,
                                  ),
                                ),
                                Text(
                                  item.shift.shortCode,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: item.shift.badgeColor,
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
