import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../services/platform_bridge.dart';
import '../services/safe_share_helper.dart';
import '../state/app_controller.dart';

/// 5 Yıldız Yorum Kazandıran Akıllı Geri Bildirim Akışı (In-App Review):
/// - Kullanıcıyı ilk gün asla rahatsız etmez.
/// - Yalnızca "mutlu anlarda" (5+ vardiya/mesai kaydı VEYA ilk başarılı PDF/PNG/Excel dışa aktarımı)
///   ve SharedPreferences ile toplamda yalnızca 1 kez gösterilir.
Future<void> maybeShowSmartReviewSheet(
  BuildContext context,
  AppController controller,
) async {
  if (!controller.shouldTriggerSmartReviewPrompt) return;
  if (!context.mounted) return;
  controller.markReviewPromptShown();

  final theme = controller.currentTheme;
  bool showFeedbackForm = false;
  final feedbackCtrl = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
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
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: theme.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  if (!showFeedbackForm) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.star_rounded,
                        color: theme.primary,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Mesai & Maaş 2027 işine yaradı mı?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        color: theme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Görüşün bizim için çok değerli; uygulamayı birlikte Türkiye\'nin en güvenilir puantaj asistanı yapıyoruz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setSheetState(() => showFeedbackForm = true);
                            },
                            icon: const Icon(Icons.edit_note_rounded, size: 18),
                            label: const Text(
                              'Geliştirilmeli',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            onPressed: () async {
                              HapticFeedback.heavyImpact();
                              Navigator.pop(ctx);
                              await PlatformBridge.openPlayStoreReview();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Desteğin için çok teşekkürler! Google Play değerlendirme sayfası açıldı.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.thumb_up_rounded, size: 17),
                            label: const Text(
                              'Çok Beğendim',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Icon(Icons.feedback_outlined,
                            color: theme.primary, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Neyi Geliştirelim?',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: theme.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Eksik gördüğün özelliği veya hatayı doğrudan geliştiriciye yaz; bir sonraki güncellemede çözelim.',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: feedbackCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText:
                            'Örn. Gece vardiyası saatini özelleştirmek istiyorum...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () async {
                          final txt = feedbackCtrl.text.trim();
                          Navigator.pop(ctx);
                          if (txt.isNotEmpty) {
                            await SafeShareHelper.shareText(
                              text:
                                  'Mesai & Maaş 2027 Geri Bildirim:\n$txt\n\nDestek: kuzeysepetci8@gmail.com',
                              subject: 'Mesai & Maaş 2027 — Kullanıcı Önerisi',
                            );
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Geri bildiriminiz alındı, çok teşekkürler!',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.send_rounded, size: 17),
                        label: const Text(
                          'Geliştiriciye Gönder',
                          style: TextStyle(fontWeight: FontWeight.w800),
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
