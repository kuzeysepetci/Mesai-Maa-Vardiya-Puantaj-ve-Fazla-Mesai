import 'package:material_ui/material_ui.dart';
import 'screens/calendar_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/settings_and_pro_screen.dart';
import 'screens/tax_analytics_screen.dart';
import 'screens/tools_and_wrapped_screen.dart';
import 'state/app_controller.dart';
import 'widgets/animated_effects.dart';
import 'widgets/brand_logo.dart';
import 'widgets/onboarding_sheet.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initialize();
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
          title: 'Mesai & Maaş: Vardiya, Puantaj 2027',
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
      child: SubtleBankingPatternBackground(
        backgroundColor: theme.background,
        lineColor: theme.isDark ? Colors.white : const Color(0xFF0F172A),
        glowColor: theme.primary,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                BrandLogoMark(
                  size: 36,
                  primary: theme.primary,
                  secondary: theme.secondary,
                  darkSurface: theme.isDark,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Mesai & Maaş',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: theme.secondary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: theme.secondary.withValues(alpha: 0.35),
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
                        '${ctrl.settings.activeWorkplace.name}  •  2027 Bordro & Puantaj',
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
              ],
            ),
            actions: [
              IconButton(
                tooltip: ctrl.settings.hideBalances
                    ? 'Bakiyeyi Göster'
                    : 'Bakiyeyi Gizle',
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
                tooltip: 'Maaş & Hesap Kurulumu',
                onPressed: () => showQuickOnboardingSheet(context, ctrl),
                icon: Icon(Icons.account_balance_wallet_outlined,
                    color: theme.primary, size: 20),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: pages[_tabIndex],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: _selectTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                label: 'Hesap Özeti',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: 'Puantaj',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart_rounded),
                label: 'Bordro & Vergi',
              ),
              NavigationDestination(
                icon: Icon(Icons.description_outlined),
                selectedIcon: Icon(Icons.description_rounded),
                label: 'Ekstre & Araç',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune_outlined),
                selectedIcon: Icon(Icons.tune_rounded),
                label: 'Ayar & PRO',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
