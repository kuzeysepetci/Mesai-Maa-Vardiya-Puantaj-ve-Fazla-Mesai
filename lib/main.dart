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
import 'widgets/widget_center_sheet.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initialize();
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
  runApp(MesaiMaas2027App(controller: controller));
}

class MesaiMaas2027App extends StatelessWidget {
  final AppController controller;
  const MesaiMaas2027App({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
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
          home: MainShellPage(controller: controller),
        );
      },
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
                          size: 40,
                          primary: theme.primary,
                          secondary: theme.secondary,
                          darkSurface: theme.isDark,
                        ),
                        const SizedBox(width: 12),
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
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.3,
                                        color: theme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: theme.secondary
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(
                                        color: theme.secondary
                                            .withValues(alpha: 0.42),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      'KUZEY STUDIO',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.7,
                                        color: theme.secondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${ctrl.settings.activeWorkplace.name}  •  ${t("2027 Bordro & Vardiya", "2027 Payroll & Roster")}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Canlı Sistem Bildirimi & Alarm Test Butonu
                        IconButton(
                          tooltip: t('Canlı Bildirim Gönder',
                              'Send Live Push Notification'),
                          onPressed: () {
                            final sum = ctrl.currentSummary;
                            ctrl.dispatchRealNotification(
                              title: t(
                                'Mesai & Maaş • Kuzey Studio',
                                'Shift & Pay Vault • Live Update',
                              ),
                              body: t(
                                'Bu dönem +${sum.overtimeHours.toStringAsFixed(1)} saat mesai ile tahmini net hakedişiniz ${formatTL(sum.netTakeHome, decimals: 0)}.',
                                'Projected net payout is ${formatTL(sum.netTakeHome, decimals: 0)} with +${sum.overtimeHours.toStringAsFixed(1)}h overtime.',
                              ),
                            );
                          },
                          icon: Icon(
                            Icons.notifications_active_outlined,
                            color: theme.secondary,
                            size: 20,
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: ctrl.toggleLanguage,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: theme.surface.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: theme.cardBorder),
                            ),
                            child: Text(
                              ctrl.isEnglish ? 'EN' : 'TR',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                                color: theme.primary,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: ctrl.settings.hideBalances
                              ? t('Bakiyeyi Göster', 'Show Balance')
                              : t('Bakiyeyi Gizle', 'Hide Balance'),
                          onPressed: ctrl.toggleHideBalances,
                          icon: Icon(
                            ctrl.settings.hideBalances
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: theme.textSecondary,
                            size: 20,
                          ),
                        ),
                        IconButton(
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
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: pages[_tabIndex],
          ),
          bottomNavigationBar: FloatingGlassNavBar(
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
                  title: t('Global Widget Galerisi & Düzen',
                      'Widget Gallery & Layout'),
                  sub: t('Shift+ 4\'lü telefon widgetları ve özet kutuları',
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
