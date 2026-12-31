import 'dart:async';
import 'package:material_ui/material_ui.dart';

enum AppToastType {
  success,
  error,
  warning,
  info,
}

/// Kurumsal Fintech Pastel Üst Bildirim Sistemi:
/// - Koyu/siyah SnackBar yerine 4 pastel ton (Yeşil/Kırmızı/Amber/Mavi)
/// - Solda beyaz dairesel ikon rozeti, sağda tek dokunuş × kapatma tuşu
/// - SafeArea ile çentik/durum çubuğuna çarpmadan yumuşak kayarak açılır
class AppToast {
  AppToast._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static AppToastType inferTypeFromText(String title, [String body = '']) {
    final s = '$title $body'.toLowerCase();
    if (s.contains('-₺') ||
        s.contains('kesinti') ||
        s.contains('avans') ||
        s.contains('hata') ||
        s.contains('geçersiz') ||
        s.contains('silindi') ||
        s.contains('iptal')) {
      return AppToastType.error;
    }
    if (s.contains('uyarı') ||
        s.contains('izin eksik') ||
        s.contains('kapalı') ||
        s.contains('hazırlanıyor') ||
        s.contains('yalnızca google play')) {
      return AppToastType.warning;
    }
    if (s.contains('+₺') ||
        s.contains('kaydedildi') ||
        s.contains('hazır') ||
        s.contains('paylaşıldı') ||
        s.contains('başarı') ||
        s.contains('tanımlandı') ||
        s.contains('işlendi') ||
        s.contains('uygulandı') ||
        s.contains('etkinleştirildi') ||
        s.contains('teşekkür')) {
      return AppToastType.success;
    }
    return AppToastType.info;
  }

  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }

  static void show(
    BuildContext context, {
    required String message,
    String? title,
    AppToastType? type,
    Duration duration = const Duration(milliseconds: 3400),
  }) {
    if (!context.mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    dismiss();
    final resolvedType = type ?? inferTypeFromText(title ?? '', message);
    final entry = OverlayEntry(
      builder: (ctx) => _AppToastBannerHost(
        title: title,
        message: message,
        type: resolvedType,
        onDismiss: dismiss,
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(duration, dismiss);
  }
}

class AppToastCard extends StatelessWidget {
  final String? title;
  final String message;
  final AppToastType type;
  final VoidCallback? onClose;

  const AppToastCard({
    super.key,
    this.title,
    required this.message,
    required this.type,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color accent, Color textCol, IconData icon) =
        switch (type) {
      AppToastType.success => (
          const Color(0xFFECFDF5),
          const Color(0xFFA7F3D0),
          const Color(0xFF059669),
          const Color(0xFF064E3B),
          Icons.check_rounded,
        ),
      AppToastType.error => (
          const Color(0xFFFFF1F2),
          const Color(0xFFFECDD3),
          const Color(0xFFE11D48),
          const Color(0xFF881337),
          Icons.priority_high_rounded,
        ),
      AppToastType.warning => (
          const Color(0xFFFFFBEB),
          const Color(0xFFFDE68A),
          const Color(0xFFD97706),
          const Color(0xFF78350F),
          Icons.warning_amber_rounded,
        ),
      AppToastType.info => (
          const Color(0xFFEFF6FF),
          const Color(0xFFBFDBFE),
          const Color(0xFF1D4ED8),
          const Color(0xFF1E3A8A),
          Icons.info_outline_rounded,
        ),
    };

    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null && title!.trim().isNotEmpty)
                  Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: textCol,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.1,
                    ),
                  ),
                Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textCol.withValues(alpha: 0.90),
                    fontSize: 11.8,
                    height: 1.3,
                    fontWeight: (title != null && title!.trim().isNotEmpty)
                        ? FontWeight.w600
                        : FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (onClose != null) ...[
            const SizedBox(width: 4),
            InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: onClose,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: textCol.withValues(alpha: 0.65),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AppToastBannerHost extends StatefulWidget {
  final String? title;
  final String message;
  final AppToastType type;
  final VoidCallback onDismiss;

  const _AppToastBannerHost({
    this.title,
    required this.message,
    required this.type,
    required this.onDismiss,
  });

  @override
  State<_AppToastBannerHost> createState() => _AppToastBannerHostState();
}

class _AppToastBannerHostState extends State<_AppToastBannerHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Align(
            alignment: Alignment.topCenter,
            child: Material(
              color: Colors.transparent,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.35),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic),
                ),
                child: FadeTransition(
                  opacity: _anim,
                  child: AppToastCard(
                    title: widget.title,
                    message: widget.message,
                    type: widget.type,
                    onClose: widget.onDismiss,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
