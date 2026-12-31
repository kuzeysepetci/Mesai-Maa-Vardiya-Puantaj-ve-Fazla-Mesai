import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../services/platform_bridge.dart';
import '../services/safe_share_helper.dart';
import '../state/app_controller.dart';
import 'app_toast.dart';

/// Kurumsal Fintech 5 Yıldız Değerlendirme & Geri Bildirim Çekmecesi:
/// - Kullanıcıyı ilk gün asla rahatsız etmez (5+ kayıt veya ilk başarılı belge dışa aktarımı sonrası, toplamda 1 kez).
/// - 4-5 yıldız: Resmi Google Play değerlendirme akışı ("Google Play'de Değerlendir").
/// - 1-3 yıldız: Mağazaya yönlendirmeden aynı kart içinde "Neyi iyileştirelim?" geri bildirim kutusu.
Future<void> maybeShowSmartReviewSheet(
  BuildContext context,
  AppController controller,
) async {
  if (!controller.shouldTriggerSmartReviewPrompt) return;
  if (!context.mounted) return;
  controller.markReviewPromptShown();

  final theme = controller.currentTheme;
  int selectedStars = 0;
  final feedbackCtrl = TextEditingController();

  String ratingLabel(int stars) {
    switch (stars) {
      case 1:
        return 'Beklentimi karşılamadı';
      case 2:
        return 'Geliştirilmesi gereken noktalar var';
      case 3:
        return 'İdare eder, iyileştirilebilir';
      case 4:
        return 'Faydalı ve güvenilir';
      case 5:
        return 'Mükemmel — tam aradığım uygulama';
      default:
        return 'Puanınızı seçmek için yıldızlara dokunun';
    }
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isPositive = selectedStars >= 4;
          final isFeedbackMode = selectedStars >= 1 && selectedStars <= 3;

          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                14,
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
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: theme.cardBorder,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hesaplama deneyiminizi puanlayın',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                  color: theme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Mesai & Maaş 2027 bordro, vergi ve puantaj doğruluğumuzu geri bildiriminizle geliştiriyoruz.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.38,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: theme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // 5 Keskin, Dengeli ve Doğrudan Dokunulabilir Yıldız Seçici
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 14),
                      decoration: BoxDecoration(
                        color: theme.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: theme.cardBorder),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              for (int star = 1; star <= 5; star++)
                                Semantics(
                                  button: true,
                                  label: '$star Yıldız',
                                  child: InkWell(
                                    key: ValueKey('review_star_$star'),
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setSheetState(() => selectedStars = star);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Icon(
                                        star <= selectedStars
                                            ? Icons.star_rounded
                                            : Icons.star_outline_rounded,
                                        size: 34,
                                        color: star <= selectedStars
                                            ? const Color(0xFFF59E0B)
                                            : theme.textSecondary
                                                .withValues(alpha: 0.45),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            ratingLabel(selectedStars),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: selectedStars > 0
                                  ? theme.textPrimary
                                  : theme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isFeedbackMode) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Neyi iyileştirelim?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: theme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: feedbackCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText:
                              'Eksik gördüğünüz hesaplama, vardiya veya çıktı detayını yazın...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0F172A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            final txt = feedbackCtrl.text.trim();
                            Navigator.pop(ctx);
                            if (txt.isNotEmpty) {
                              await SafeShareHelper.shareText(
                                text:
                                    'Mesai & Maaş 2027 Geri Bildirim ($selectedStars/5):\n$txt\n\nDestek: kuzeysepetci8@gmail.com',
                                subject: 'Mesai & Maaş 2027 — Geri Bildirim',
                              );
                            }
                            if (context.mounted) {
                              AppToast.show(
                                context,
                                title: 'Geri Bildiriminiz Alındı',
                                message:
                                    'Öneriniz doğrudan geliştirici ekibe iletildi. Teşekkür ederiz.',
                                type: AppToastType.success,
                              );
                            }
                          },
                          child: const Text(
                            'Geri Bildirimi Gönder',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: isPositive
                                ? const Color(0xFF0F172A)
                                : theme.cardBorder,
                            foregroundColor: isPositive
                                ? Colors.white
                                : theme.textSecondary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: !isPositive
                              ? null
                              : () async {
                                  HapticFeedback.heavyImpact();
                                  Navigator.pop(ctx);
                                  await PlatformBridge.openPlayStoreReview();
                                  if (context.mounted) {
                                    AppToast.show(
                                      context,
                                      title: 'Teşekkür Ederiz',
                                      message:
                                          'Google Play değerlendirme sayfası açıldı.',
                                      type: AppToastType.success,
                                    );
                                  }
                                },
                          child: const Text(
                            'Google Play\'de Değerlendir',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
  feedbackCtrl.dispose();
}
