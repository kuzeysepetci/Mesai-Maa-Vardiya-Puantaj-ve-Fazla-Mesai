import 'dart:ui';
import 'package:material_ui/material_ui.dart';

class AppThemePreset {
  final String id;
  final String name;
  final String subtitle;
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
      onPrimary: isDark ? const Color(0xFF02160E) : Colors.white,
      secondary: secondary,
      onSecondary: Colors.black,
      error: danger,
      onError: Colors.white,
      surface: surface,
      onSurface: textPrimary,
    );

    final baseTypography = isDark
        ? Typography.material2021().white
        : Typography.material2021().black;
    final fintechTextTheme = baseTypography.copyWith(
      displayLarge: baseTypography.displayLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w900,
        letterSpacing: -1.1,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      displayMedium: baseTypography.displayMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.9,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: baseTypography.headlineMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.6,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      titleLarge: baseTypography.titleLarge?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.35,
      ),
      titleMedium: baseTypography.titleMedium?.copyWith(
        color: textPrimary,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      bodyLarge: baseTypography.bodyLarge?.copyWith(
        color: textPrimary,
        height: 1.38,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      bodyMedium: baseTypography.bodyMedium?.copyWith(
        color: textPrimary,
        height: 1.36,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      bodySmall: baseTypography.bodySmall?.copyWith(
        color: textSecondary,
        height: 1.35,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      labelLarge: baseTypography.labelLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.1,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: colorScheme,
      textTheme: fintechTextTheme,
      cardColor: surface,
      dividerColor: cardBorder,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          side: BorderSide(color: cardBorder, width: 1.1),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? surfaceAlt : const Color(0xFFF4F7FC),
        selectedColor: isDark
            ? primary.withValues(alpha: 0.22)
            : const Color(0xFFDCEBFF),
        checkmarkColor: primary,
        labelStyle: TextStyle(
          color: textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: TextStyle(
          color: primary,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        side: BorderSide(
          color: isDark ? cardBorder : const Color(0xFFD6E2F5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE5EDF8),
        thickness: 1,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return isDark ? const Color(0xFF28354D) : const Color(0xFFCBD5E1);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? surfaceAlt.withValues(alpha: 0.7)
            : const Color(0xFFF6F8FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
      ),
    );
  }
}

class AppThemes {
  static const List<AppThemePreset> presets = [
    AppThemePreset(
      id: 'corporate_bank_light',
      name: 'Klasik Beyaz',
      subtitle: 'Ferah kurumsal beyaz görünüm ve yüksek okunabilirlik',
      isDark: false,
      background: Color(0xFFF3F6FB),
      surface: Color(0xFFFFFFFF),
      surfaceAlt: Color(0xFFEDF2FA),
      primary: Color(0xFF0A4D9C),
      secondary: Color(0xFFD97706),
      accent: Color(0xFF059669),
      danger: Color(0xFFE11D48),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      cardBorder: Color(0xFFE5EAF2),
      heroGradient: [Color(0xFF08203E), Color(0xFF0C3E78), Color(0xFF0A5563)],
    ),
    AppThemePreset(
      id: 'night_oled_dark',
      name: 'Gece Siyahı',
      subtitle: 'Derin OLED grafit zemin ve göz yormayan yüksek kontrast',
      isDark: true,
      isProTheme: true,
      background: Color(0xFF0A0E14),
      surface: Color(0xFF131A24),
      surfaceAlt: Color(0xFF1A2433),
      primary: Color(0xFF38BDF8),
      secondary: Color(0xFFF59E0B),
      accent: Color(0xFF10B981),
      danger: Color(0xFFFB7185),
      textPrimary: Color(0xFFF8FAFC),
      textSecondary: Color(0xFF94A3B8),
      cardBorder: Color(0xFF1F2A3A),
      heroGradient: [Color(0xFF0D1D33), Color(0xFF122742), Color(0xFF0F2C38)],
    ),
  ];

  static AppThemePreset byId(String id) {
    return presets.firstWhere(
      (t) => t.id == id,
      orElse: () => presets.first,
    );
  }
}

/// Kurumsal Buzlu Cam & Hover Işıltılı Modüler Kart Bileşeni
class StyledCard extends StatefulWidget {
  final Widget child;
  final AppThemePreset theme;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final Color? borderColor;
  final bool glassBlur;

  const StyledCard({
    super.key,
    required this.child,
    required this.theme,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.gradient,
    this.borderColor,
    this.glassBlur = false,
  });

  @override
  State<StyledCard> createState() => _StyledCardState();
}

class _StyledCardState extends State<StyledCard> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final radius = BorderRadius.circular(22);
    final activeBorder = _hovered && widget.onTap != null
        ? theme.primary.withValues(alpha: 0.55)
        : (widget.borderColor ??
            (theme.isDark
                ? Colors.white.withValues(alpha: 0.09)
                : theme.cardBorder));

    Widget innerContent = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: widget.gradient == null
            ? (theme.isDark
                ? theme.surface.withValues(alpha: 0.78)
                : theme.surface.withValues(alpha: 0.92))
            : null,
        gradient: widget.gradient != null
            ? LinearGradient(
                colors: widget.gradient!,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: radius,
        border: Border.all(
          color: activeBorder,
          width: _hovered && widget.onTap != null ? 1.3 : 1.05,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.isDark
                ? Colors.black.withValues(alpha: _hovered ? 0.42 : 0.30)
                : const Color(0xFF0F172A)
                    .withValues(alpha: _hovered ? 0.09 : 0.05),
            blurRadius: _hovered ? 24 : 18,
            offset: Offset(0, _hovered ? 10 : 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            if (theme.isDark || widget.gradient != null)
              Positioned(
                top: 0,
                left: 18,
                right: 18,
                child: Container(
                  height: 1.1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.0),
                        Colors.white.withValues(alpha: 0.24),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: widget.padding,
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.glassBlur) {
      innerContent = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: innerContent,
        ),
      );
    }

    final scaled = AnimatedScale(
      scale: _pressed ? 0.984 : (_hovered && widget.onTap != null ? 1.008 : 1.0),
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: innerContent,
    );

    return MouseRegion(
      cursor:
          widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.onTap == null
          ? scaled
          : GestureDetector(
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.onTap,
              child: scaled,
            ),
    );
  }
}

/// Yüzen Buzlu Cam Oval Kapsüllü Alt Menü Bileşeni
class FloatingGlassNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final AppThemePreset theme;
  final List<(IconData, IconData, String)> items;

  const FloatingGlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.theme,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 84,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    height: 68,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.isDark
                          ? theme.surface.withValues(alpha: 0.86)
                          : Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(34),
                      border: Border.all(
                        color: theme.isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.white.withValues(alpha: 0.95),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A)
                              .withValues(alpha: theme.isDark ? 0.45 : 0.12),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        for (int i = 0; i < items.length; i++)
                          Expanded(
                            child: _buildNavItem(i),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int i) {
    final active = i == selectedIndex;
    final item = items[i];
    final activePillBg = theme.isDark
        ? theme.primary.withValues(alpha: 0.18)
        : const Color(0xFFDCEBFF);
    final inactiveCol =
        theme.isDark ? theme.textSecondary : const Color(0xFF1E293B);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelected(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: active ? activePillBg : Colors.transparent,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              active ? item.$2 : item.$1,
              size: 21,
              color: active ? theme.primary : inactiveCol,
            ),
            const SizedBox(height: 2),
            Text(
              item.$3,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? theme.primary : inactiveCol,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
