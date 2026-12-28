import 'package:material_ui/material_ui.dart';

class AppThemePreset {
  final String id;
  final String name;
  final String subtitle;
  final String inspiredBy;
  final bool isDark;
  final bool isProTheme;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color danger;
  final Color textPrimary;
  final Color textSecondary;
  final Color cardBorder;
  final List<Color> heroGradient;

  const AppThemePreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.inspiredBy,
    required this.isDark,
    this.isProTheme = false,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.danger,
    required this.textPrimary,
    required this.textSecondary,
    required this.cardBorder,
    required this.heroGradient,
  });

  ThemeData toThemeData() {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? const Color(0xFF04150E) : Colors.white,
      secondary: secondary,
      onSecondary: Colors.black,
      error: danger,
      onError: Colors.white,
      surface: surface,
      onSurface: textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: colorScheme,
      cardColor: surface,
      dividerColor: cardBorder,
      appBarTheme: AppBarTheme(
        backgroundColor: background.withValues(alpha: 0.92),
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        height: 66,
        indicatorColor: primary.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            letterSpacing: 0.1,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? primary : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : textSecondary,
            size: 22,
          );
        }),
      ),
    );
  }
}

class AppThemes {
  // Az, öz ve ciddi: 3 kurumsal bankacılık & global standart tema
  static const List<AppThemePreset> presets = [
    AppThemePreset(
      id: 'private_banking_dark',
      name: 'Özel Bankacılık Koyu',
      subtitle: 'Metalik arduvaz, kurumsal zümrüt ve şampanya altın',
      inspiredBy: 'Revolut Metal / Papara Black',
      isDark: true,
      background: Color(0xFF090D14),
      surface: Color(0xFF111824),
      surfaceAlt: Color(0xFF182232),
      primary: Color(0xFF10B981),
      secondary: Color(0xFFD4AF37),
      accent: Color(0xFF38BDF8),
      danger: Color(0xFFEF4444),
      textPrimary: Color(0xFFF1F5F9),
      textSecondary: Color(0xFF94A3B8),
      cardBorder: Color(0xFF1F2B3E),
      heroGradient: [Color(0xFF0D1F22), Color(0xFF101928), Color(0xFF162033)],
    ),
    AppThemePreset(
      id: 'corporate_bank_light',
      name: 'Kurumsal Banka Aydınlık',
      subtitle: 'Net beyaz ekstre kartları ve lacivert güven tonu',
      inspiredBy: 'İşCep / Garanti BBVA / Mesailerim',
      isDark: false,
      background: Color(0xFFF3F5F8),
      surface: Color(0xFFFFFFFF),
      surfaceAlt: Color(0xFFE9EEF5),
      primary: Color(0xFF0F4C81),
      secondary: Color(0xFFB45309),
      accent: Color(0xFF047857),
      danger: Color(0xFFDC2626),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF64748B),
      cardBorder: Color(0xFFDCE3EE),
      heroGradient: [Color(0xFF0B2948), Color(0xFF0F4C81), Color(0xFF163A5F)],
    ),
    AppThemePreset(
      id: 'supershift_graphite',
      name: 'Antrasit Vardiya Pro',
      subtitle: 'Gece vardiyasında göz yormayan mat grafit ve çelik mavi',
      inspiredBy: 'Supershift Global Standart',
      isDark: true,
      isProTheme: true,
      background: Color(0xFF12151B),
      surface: Color(0xFF1A1F27),
      surfaceAlt: Color(0xFF232A35),
      primary: Color(0xFF38BDF8),
      secondary: Color(0xFFF59E0B),
      accent: Color(0xFF10B981),
      danger: Color(0xFFF87171),
      textPrimary: Color(0xFFF3F4F6),
      textSecondary: Color(0xFF9CA3AF),
      cardBorder: Color(0xFF2C3442),
      heroGradient: [Color(0xFF152234), Color(0xFF1A202C), Color(0xFF1F2837)],
    ),
  ];

  static AppThemePreset byId(String id) {
    return presets.firstWhere(
      (t) => t.id == id,
      orElse: () => presets.first,
    );
  }
}

class StyledCard extends StatelessWidget {
  final Widget child;
  final AppThemePreset theme;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final Color? borderColor;

  const StyledCard({
    super.key,
    required this.child,
    required this.theme,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.gradient,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? theme.surface : null,
        gradient: gradient != null
            ? LinearGradient(
                colors: gradient!,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? theme.cardBorder,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.isDark
                ? Colors.black.withValues(alpha: 0.28)
                : const Color(0xFF0F172A).withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: box,
      ),
    );
  }
}
