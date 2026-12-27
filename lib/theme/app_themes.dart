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
      onPrimary: isDark ? const Color(0xFF04130B) : Colors.white,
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
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      cardColor: surface,
      dividerColor: cardBorder,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primary : textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? primary : textSecondary,
            size: 23,
          );
        }),
      ),
    );
  }
}

class AppThemes {
  static const List<AppThemePreset> presets = [
    AppThemePreset(
      id: 'obsidian_neon',
      name: 'Obsidian Neon',
      subtitle: 'Fintech OLED siyah & parlak zümrüt kazanç',
      inspiredBy: 'Papara / Revolut Tarzı',
      isDark: true,
      background: Color(0xFF070B12),
      surface: Color(0xFF111826),
      surfaceAlt: Color(0xFF192236),
      primary: Color(0xFF00E676),
      secondary: Color(0xFFFFB300),
      accent: Color(0xFF7C4DFF),
      danger: Color(0xFFFF5252),
      textPrimary: Color(0xFFF8FAFC),
      textSecondary: Color(0xFF94A3B8),
      cardBorder: Color(0xFF23304A),
      heroGradient: [Color(0xFF0D281E), Color(0xFF111B2E), Color(0xFF1B1435)],
    ),
    AppThemePreset(
      id: 'supershift_dark',
      name: 'Supershift Antrasit',
      subtitle: 'Renk kodlu vardiya odaklı yumuşak koyu tema',
      inspiredBy: 'Supershift Global Tarzı',
      isDark: true,
      background: Color(0xFF14161B),
      surface: Color(0xFF1E222A),
      surfaceAlt: Color(0xFF272C37),
      primary: Color(0xFF38BDF8),
      secondary: Color(0xFFFB923C),
      accent: Color(0xFFA78BFA),
      danger: Color(0xFFF87171),
      textPrimary: Color(0xFFF3F4F6),
      textSecondary: Color(0xFF9CA3AF),
      cardBorder: Color(0xFF323846),
      heroGradient: [Color(0xFF17253B), Color(0xFF1E222A), Color(0xFF271F3A)],
    ),
    AppThemePreset(
      id: 'classic_puantaj',
      name: 'Klasik Puantaj',
      subtitle: 'Ferah, yüksek okunabilirlikli kurumsal mavi',
      inspiredBy: 'Mesailerim / Yerli Klasik Tarz',
      isDark: false,
      background: Color(0xFFF2F5FA),
      surface: Color(0xFFFFFFFF),
      surfaceAlt: Color(0xFFE8EEF7),
      primary: Color(0xFF1D63ED),
      secondary: Color(0xFFF59E0B),
      accent: Color(0xFF7C3AED),
      danger: Color(0xFFDC2626),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF64748B),
      cardBorder: Color(0xFFDCE4F0),
      heroGradient: [Color(0xFF1D63ED), Color(0xFF2563EB), Color(0xFF4F46E5)],
    ),
    AppThemePreset(
      id: 'cyber_genz',
      name: 'Cyber Gen-Z Glow',
      subtitle: 'Yeni nesil neon mor, fuşya ve elektrik siyan',
      inspiredBy: 'Yeni Nesil / Wrapped Tarzı',
      isDark: true,
      isProTheme: true,
      background: Color(0xFF0B0516),
      surface: Color(0xFF170D2B),
      surfaceAlt: Color(0xFF231440),
      primary: Color(0xFF22D3EE),
      secondary: Color(0xFFE879F9),
      accent: Color(0xFFA855F7),
      danger: Color(0xFFFB7185),
      textPrimary: Color(0xFFFAF5FF),
      textSecondary: Color(0xFFC4B5FD),
      cardBorder: Color(0xFF3B1F6E),
      heroGradient: [Color(0xFF2E1065), Color(0xFF4C1D95), Color(0xFF083344)],
    ),
    AppThemePreset(
      id: 'emerald_bank',
      name: 'Zümrüt Finans',
      subtitle: 'Banka & maaş bordrosu odaklı aydınlık zümrüt',
      inspiredBy: 'Modern Bankacılık Tarzı',
      isDark: false,
      isProTheme: true,
      background: Color(0xFFF3FAF7),
      surface: Color(0xFFFFFFFF),
      surfaceAlt: Color(0xFFE3F3EC),
      primary: Color(0xFF059669),
      secondary: Color(0xFFD97706),
      accent: Color(0xFF0284C7),
      danger: Color(0xFFE11D48),
      textPrimary: Color(0xFF062C1E),
      textSecondary: Color(0xFF4B6B5E),
      cardBorder: Color(0xFFCDE7DC),
      heroGradient: [Color(0xFF047857), Color(0xFF059669), Color(0xFF0D9488)],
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
    final radius = BorderRadius.circular(22);
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 280),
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
          width: 1.15,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.isDark
                ? Colors.black.withValues(alpha: 0.34)
                : theme.primary.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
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
