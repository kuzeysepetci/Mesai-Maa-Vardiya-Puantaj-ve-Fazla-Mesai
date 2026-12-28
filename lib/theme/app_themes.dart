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
      onPrimary: isDark ? const Color(0xFF03140D) : Colors.white,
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
        backgroundColor: background.withValues(alpha: 0.88),
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface.withValues(alpha: 0.96),
        height: 66,
        indicatorColor: primary.withValues(alpha: 0.15),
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
  static const List<AppThemePreset> presets = [
    AppThemePreset(
      id: 'private_banking_dark',
      name: 'Özel Bankacılık Koyu',
      subtitle: 'Derin arduvaz, kurumsal zümrüt ve şampanya altın detaylar',
      inspiredBy: 'Revolut Metal / Midas Koyu',
      isDark: true,
      background: Color(0xFF070B12),
      surface: Color(0xFF101723),
      surfaceAlt: Color(0xFF172131),
      primary: Color(0xFF10B981),
      secondary: Color(0xFFD4AF37),
      accent: Color(0xFF38BDF8),
      danger: Color(0xFFEF4444),
      textPrimary: Color(0xFFF8FAFC),
      textSecondary: Color(0xFF94A3B8),
      cardBorder: Color(0xFF1E2B3E),
      heroGradient: [Color(0xFF0A1D22), Color(0xFF0E1828), Color(0xFF152036)],
    ),
    AppThemePreset(
      id: 'corporate_bank_light',
      name: 'Kurumsal Banka Aydınlık',
      subtitle: 'Yüksek kontrastlı pürüzsüz beyaz ekstre ve kraliyet laciverti',
      inspiredBy: 'Garanti BBVA / İşCep / Copilot',
      isDark: false,
      background: Color(0xFFF1F5F9),
      surface: Color(0xFFFFFFFF),
      surfaceAlt: Color(0xFFE8EEF5),
      primary: Color(0xFF0F4C81),
      secondary: Color(0xFFB45309),
      accent: Color(0xFF059669),
      danger: Color(0xFFDC2626),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF64748B),
      cardBorder: Color(0xFFD8E1EE),
      heroGradient: [Color(0xFF09233E), Color(0xFF0F4C81), Color(0xFF133A5E)],
    ),
    AppThemePreset(
      id: 'supershift_graphite',
      name: 'Titanyum Vardiya Pro',
      subtitle: 'Gece vardiyasında sıfır göz yorgunluğu sunan titanyum grafit',
      inspiredBy: 'SuperShift / Wise Dark',
      isDark: true,
      isProTheme: true,
      background: Color(0xFF101318),
      surface: Color(0xFF181D25),
      surfaceAlt: Color(0xFF212834),
      primary: Color(0xFF38BDF8),
      secondary: Color(0xFFF59E0B),
      accent: Color(0xFF10B981),
      danger: Color(0xFFF87171),
      textPrimary: Color(0xFFF3F4F6),
      textSecondary: Color(0xFF9CA3AF),
      cardBorder: Color(0xFF2A3342),
      heroGradient: [Color(0xFF122134), Color(0xFF171E2B), Color(0xFF1D2738)],
    ),
  ];

  static AppThemePreset byId(String id) {
    return presets.firstWhere(
      (t) => t.id == id,
      orElse: () => presets.first,
    );
  }
}

class StyledCard extends StatefulWidget {
  final Widget child;
  final AppThemePreset theme;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final Color? borderColor;
  final bool enableShimmerSweep;

  const StyledCard({
    super.key,
    required this.child,
    required this.theme,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.gradient,
    this.borderColor,
    this.enableShimmerSweep = false,
  });

  @override
  State<StyledCard> createState() => _StyledCardState();
}

class _StyledCardState extends State<StyledCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final radius = BorderRadius.circular(18);

    final cardBody = AnimatedScale(
      scale: _pressed ? 0.986 : 1.0,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: widget.gradient == null ? theme.surface : null,
          gradient: widget.gradient != null
              ? LinearGradient(
                  colors: widget.gradient!,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: radius,
          border: Border.all(
            color: widget.borderColor ?? theme.cardBorder,
            width: 1.05,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.isDark
                  ? Colors.black.withValues(alpha: 0.30)
                  : const Color(0xFF0F172A).withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            children: [
              // Üst kenarda 1px ince cam ışık kırılması (Copilot / Revolut Metal hissi)
              if (theme.isDark || widget.gradient != null)
                Positioned(
                  top: 0,
                  left: 16,
                  right: 16,
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.16),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: widget.padding,
                child: widget.child,
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.onTap == null) return cardBody;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: cardBody,
      ),
    );
  }
}
