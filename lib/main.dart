import 'dart:async';
import 'dart:ui';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/calendar_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/settings_and_pro_screen.dart';
import 'screens/tax_analytics_screen.dart';
import 'screens/tools_and_wrapped_screen.dart';
import 'services/monetization_service.dart';
import 'state/app_controller.dart';
import 'theme/app_themes.dart';
import 'widgets/animated_effects.dart';
import 'widgets/brand_logo.dart';
import 'widgets/onboarding_sheet.dart';
import 'widgets/photo_roster_ocr_sheet.dart';
import 'widgets/quick_customize_sheet.dart';
import 'widgets/shift_swap_sheet.dart';
import 'widgets/smart_review_sheet.dart';
import 'widgets/widget_center_sheet.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global hata koruması: beklenmeyen asenkron/UI hatalarının uygulamayı çökertmesini önler
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Uncaught platform error: $error');
    return true;
  };

  try {
    await initializeDateFormatting('tr_TR', null)
        .timeout(const Duration(seconds: 2));
  } catch (e) {
    debugPrint('Date formatting init skipped: $e');
  }

  final controller = AppController();
  try {
    await controller.initialize().timeout(const Duration(seconds: 4));
  } catch (e) {
    debugPrint('Controller init fallback: $e');
  }

  // UI'yi anında başlat — hiçbir reklam/ödeme servisi açılışı bloke edemez veya çökertemez!
  runApp(MesaiMaas2027App(controller: controller));

  // AdMob ve Play Billing ilk kare çizildikten sonra arka planda güvenli try-catch ile başlatılır
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_initMonetizationSafely(controller));
  });
}

Future<void> _initMonetizationSafely(AppController controller) async {
  try {
    await MonetizationService.instance.initialize(
      onProUnlocked: () => controller.activatePro(lifetimeOrSub: true),
      onAdFreeUnlocked: () => controller.activateLifetimeAdFree(enabled: true),
      onStatusMessage: (msg) {
        controller.dispatchRealNotification(
          title: 'Mesai & Maaş • Mağaza',
          body: msg,
          playSound: false,
        );
      },
    );
  } catch (e) {
    debugPrint('Monetization deferred init skipped: $e');
  }
}

class MesaiMaas2027App extends StatelessWidget {
  final AppController controller;
  final bool enableLaunchSplash;

  const MesaiMaas2027App({
    super.key,
    required this.controller,
    this.enableLaunchSplash = true,
  });

  @override
  Widget build(BuildContext context) {
    final isTestBinding =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final themePreset = controller.currentTheme;
        return MaterialApp(
          title: controller.trEn(
            'Mesai & Maaş: Vardiya, Puantaj 2027',
            'Shift & Pay Vault 2027 • Kuzey Studio',
          ),
          debugShowCheckedModeBanner: false,
          theme: themePreset.toThemeData(),
          home: _LaunchSplashWrapper(
            showSplash: enableLaunchSplash && !isTestBinding,
            controller: controller,
            child: MainShellPage(controller: controller),
          ),
        );
      },
    );
  }
}

/// Kurumsal Bankacılık Açılış Ekranı (1.25 sn akıcı giriş, dokununca anında geçilir)
class _LaunchSplashWrapper extends StatefulWidget {
  final bool showSplash;
  final AppController controller;
  final Widget child;

  const _LaunchSplashWrapper({
    required this.showSplash,
    required this.controller,
    required this.child,
  });

  @override
  State<_LaunchSplashWrapper> createState() => _LaunchSplashWrapperState();
}

class _LaunchSplashWrapperState extends State<_LaunchSplashWrapper> {
  late bool _visible;
  bool _fadingOut = false;
  Timer? _fadeTimer;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _visible = widget.showSplash;
    if (_visible) {
      _fadeTimer = Timer(const Duration(milliseconds: 1050), () {
        if (mounted) setState(() => _fadingOut = true);
      });
      _hideTimer = Timer(const Duration(milliseconds: 1420), () {
        if (mounted) setState(() => _visible = false);
      });
    }
  }

  void _dismissNow() {
    _fadeTimer?.cancel();
    _hideTimer?.cancel();
    if (mounted) {
      setState(() {
        _fadingOut = true;
        _visible = false;
      });
    }
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return widget.child;
    final t = widget.controller.trEn;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: GestureDetector(
            onTap: _dismissNow,
            child: AnimatedOpacity(
              opacity: _fadingOut ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 340),
              curve: Curves.easeOutCubic,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF06162D),
                        Color(0xFF0A2E5C),
                        Color(0xFF08203E),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0.88, end: 1.0),
                          duration: const Duration(milliseconds: 620),
                          curve: Curves.easeOutBack,
                          builder: (context, scale, inner) =>
                              Transform.scale(scale: scale, child: inner),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(
                                    color: const Color(0xFF38BDF8)
                                        .withValues(alpha: 0.35),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF10E898)
                                          .withValues(alpha: 0.22),
                                      blurRadius: 32,
                                    ),
                                  ],
                                ),
                                child: const BrandLogoMark(
                                  size: 68,
                                  primary: Color(0xFF10E898),
                                  secondary: Color(0xFF38BDF8),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10E898)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF10E898)
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Text(
                                  'KUZEY STUDIO • FİNANS & PUANTAJ',
                                  style: TextStyle(
                                    color: Color(0xFF6EE7B7),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                t('Mesai & Maaş 2027', 'Shift & Pay Vault 2027'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                t(
                                  '4857 İş Kanunu • 2027 Vergi Radarı • Akıllı Vardiya Takvimi',
                                  'Labor Law Engine • 2027 Tax Radar • Smart Shift Roster',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 22),
                              SizedBox(
                                width: 150,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    minHeight: 4,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.14),
                                    color: const Color(0xFF10E898),
                                  ),
                                ),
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
          ),
        ),
      ],
    );
  }
}

class MainShellPage extends StatefulWidget {
  final AppController controller;
  const MainShellPage({super.key, required this.controller});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _tabIndex = 0;
  bool _reviewScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerHappyMomentCheck);
    final isTestBinding =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    if (!isTestBinding &&
        !widget.controller.settings.hasCompletedOnboarding &&
        widget.controller.entries.isEmpty) {
      Future<void>.delayed(const Duration(milliseconds: 1550), () {
        if (!mounted) return;
        if (!widget.controller.settings.hasCompletedOnboarding &&
            widget.controller.entries.isEmpty) {
          showQuickOnboardingSheet(
            context,
            widget.controller,
            isFirstLaunch: true,
          );
        }
      });
    }
  }

  void _onControllerHappyMomentCheck() {
    final isTestBinding =
        WidgetsBinding.instance.runtimeType.toString().contains('Test');
    if (isTestBinding || _reviewScheduled || !mounted) return;
    if (widget.controller.entries.length >= 5 &&
        widget.controller.shouldTriggerSmartReviewPrompt) {
      _reviewScheduled = true;
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        maybeShowSmartReviewSheet(context, widget.controller);
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerHappyMomentCheck);
    super.dispose();
  }

  void _selectTab(int idx) {
    widget.controller.registerUserAction();
    setState(() => _tabIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final t = ctrl.trEn;

    final pages = <Widget>[
      DashboardScreen(
        key: const ValueKey('tab_dashboard'),
        controller: ctrl,
        onOpenCalendar: () => _selectTab(1),
        onOpenAuditor: () => _selectTab(2),
        onOpenPaywall: () => showProPaywallModal(context, ctrl),
        onOpenStatement: () => _selectTab(3),
        onNavigateTab: _selectTab,
      ),
      CalendarScreen(
        key: const ValueKey('tab_calendar'),
        controller: ctrl,
      ),
      TaxAnalyticsScreen(
        key: const ValueKey('tab_tax'),
        controller: ctrl,
        onOpenPaywall: () => showProPaywallModal(context, ctrl),
      ),
      ToolsAndWrappedScreen(
        key: const ValueKey('tab_tools'),
        controller: ctrl,
        onOpenPaywall: () => showProPaywallModal(context, ctrl),
      ),
      SettingsAndProScreen(
        key: const ValueKey('tab_settings'),
        controller: ctrl,
      ),
    ];

    return ConfettiBurstOverlay(
      triggerSignal: ctrl.celebrationSignal,
      notificationSignal: ctrl.notificationSignal,
      notificationTitle: ctrl.lastNotificationTitle,
      notificationBody: ctrl.lastNotificationBody,
      child: SubtleBankingPatternBackground(
        backgroundColor: theme.background,
        lineColor: theme.isDark ? Colors.white : const Color(0xFF0F172A),
        glowColor: theme.primary,
        secondaryGlowColor: theme.secondary,
        isDark: theme.isDark,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(62),
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1060),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        BrandLogoMark(
                          size: 36,
                          primary: theme.primary,
                          secondary: theme.secondary,
                          darkSurface: theme.isDark,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      t('Mesai & Maaş', 'Shift & Pay Vault'),
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.3,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5.5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: theme.secondary
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: theme.secondary
                                            .withValues(alpha: 0.36),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      'KUZEY STUDIO',
                                      style: TextStyle(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                        color: theme.secondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${ctrl.settings.activeWorkplace.name} • ${t("2027 Bordro", "2027 Payroll")}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: ctrl.toggleLanguage,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 4.5),
                            decoration: BoxDecoration(
                              color: theme.surface.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: theme.cardBorder),
                            ),
                            child: Text(
                              ctrl.isEnglish ? 'EN' : 'TR',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                                color: theme.primary,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 34, minHeight: 34),
                          tooltip: ctrl.settings.hideBalances
                              ? t('Bakiyeyi Göster', 'Show Balance')
                              : t('Bakiyeyi Gizle', 'Hide Balance'),
                          onPressed: ctrl.toggleHideBalances,
                          icon: Icon(
                            ctrl.settings.hideBalances
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: theme.textSecondary,
                            size: 19,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 34, minHeight: 34),
                          tooltip: t('Hızlı Menü & Araçlar', 'Quick Menu'),
                          onPressed: () => _showQuickAppMenuSheet(context),
                          icon: Icon(Icons.menu_rounded,
                              color: theme.primary, size: 22),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              if (ctrl.isPreviewingProTheme)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.primary.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.dark_mode_rounded,
                          size: 16, color: theme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          t('Gece Siyahı (PRO Canlı Önizleme)',
                              'Night Black (PRO Live Preview)'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () {
                          ctrl.endThemePreview();
                          showProPaywallModal(
                            context,
                            ctrl,
                            contextTitle: 'Gece Siyahı (OLED) Tema',
                            contextBenefit:
                                'Gece vardiyalarında gözünü yormayan, yüksek kontrastlı kurumsal OLED koyu temayı PRO ile kalıcı aç.',
                          );
                        },
                        child: Text(
                          t('PRO Aç', 'Unlock PRO'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: theme.primary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: ctrl.endThemePreview,
                        child: Icon(Icons.close_rounded,
                            size: 16, color: theme.textSecondary),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: pages[_tabIndex],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!ctrl.settings.isAdFree)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                    child: RealAdBannerWidget(
                      webFallback: const SizedBox.shrink(),
                    ),
                  ),
                FloatingGlassNavBar(
                  selectedIndex: _tabIndex,
                  onSelected: _selectTab,
                  theme: theme,
                  items: [
                    (
                      Icons.account_balance_wallet_outlined,
                      Icons.account_balance_wallet_rounded,
                      t('Özet', 'Overview'),
                    ),
                    (
                      Icons.calendar_month_outlined,
                      Icons.calendar_month_rounded,
                      t('Vardiya', 'Roster'),
                    ),
                    (
                      Icons.bar_chart_outlined,
                      Icons.bar_chart_rounded,
                      t('Bordro', 'Payroll'),
                    ),
                    (
                      Icons.description_outlined,
                      Icons.description_rounded,
                      t('Ekstre', 'Statements'),
                    ),
                    (
                      Icons.tune_outlined,
                      Icons.tune_rounded,
                      t('Ayarlar', 'Settings'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Sade iOS tarzı Hızlı Menü Çekmecesi (Tüm araçlara tek dokunuşla erişim)
  void _showQuickAppMenuSheet(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final t = ctrl.trEn;

    Widget menuTile({
      required IconData icon,
      required Color col,
      required String title,
      required String sub,
      required VoidCallback onTap,
    }) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: col.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: col, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: theme.textPrimary,
          ),
        ),
        subtitle: Text(
          sub,
          style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: theme.textSecondary),
        onTap: onTap,
      );
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: theme.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    t('Hızlı Menü & Akıllı Araçlar', 'Quick Menu & Tools'),
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                menuTile(
                  icon: Icons.document_scanner_outlined,
                  col: const Color(0xFF0B4F9F),
                  title: t('Fotoğraftan Çizelge Tara (OCR)',
                      'Scan Schedule Photo (OCR)'),
                  sub: t('Kamera veya galeriden çizelgeyi otomatik yerleştir',
                      'Auto-detect and place shifts from a photo'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showPhotoRosterOcrSheet(context, ctrl);
                  },
                ),
                menuTile(
                  icon: Icons.swap_horiz_rounded,
                  col: const Color(0xFFD97706),
                  title: t('Vardiya Takası / Devir Kaydet', 'Log a Shift Swap'),
                  sub: t('İş arkadaşıyla değiştirdiğin vardiyayı anında işle',
                      'Log a shift trade or cover with a colleague'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showShiftSwapSheet(context, ctrl);
                  },
                ),
                menuTile(
                  icon: Icons.edit_note_rounded,
                  col: const Color(0xFF059669),
                  title: t('Maaş, Meslek & Özel Kalem Ekle',
                      'Salary, Sector & Custom Items'),
                  sub: t('Yemek, yol, prim, BES %3 ve otomatik mola düşümü',
                      'Meal, transit, bonus, 3% BES & auto-break'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showQuickCustomizeSheet(context, ctrl);
                  },
                ),
                menuTile(
                  icon: Icons.widgets_rounded,
                  col: const Color(0xFF6366F1),
                  title: t('Widget Galerisi & Ekran Düzeni',
                      'Widget Gallery & Layout'),
                  sub: t('Ana ekran telefon widgetları ve özet kutuları',
                      'Customize phone widgets and dashboard modules'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showWidgetCenterSheet(context, ctrl);
                  },
                ),
                menuTile(
                  icon: Icons.account_balance_wallet_outlined,
                  col: const Color(0xFF0284C7),
                  title: t('20 sn Hesap Kurulum Sihirbazı',
                      '20s Account Setup Wizard'),
                  sub: t('2027 asgari ücret, meslek ve 90 günlük döngü kur',
                      'Configure base pay, sector, and 90-day cycle'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showQuickOnboardingSheet(context, ctrl);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
