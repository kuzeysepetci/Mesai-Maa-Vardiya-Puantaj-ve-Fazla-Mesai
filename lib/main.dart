import 'package:material_ui/material_ui.dart';
import 'screens/calendar_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/settings_and_pro_screen.dart';
import 'screens/tax_analytics_screen.dart';
import 'screens/tools_and_wrapped_screen.dart';
import 'state/app_controller.dart';
import 'widgets/animated_effects.dart';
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

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;

    final pages = <Widget>[
      DashboardScreen(
        key: const ValueKey('tab_dashboard'),
        controller: ctrl,
        onOpenCalendar: () => setState(() => _tabIndex = 1),
        onOpenAuditor: () => setState(() => _tabIndex = 2),
        onOpenPaywall: () => showProPaywallModal(context, ctrl),
        onOpenWrapped: () => setState(() => _tabIndex = 3),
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
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 16,
          title: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [theme.primary, theme.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.access_time_filled_rounded,
                  color: Colors.black,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mesai & Maaş',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      '${ctrl.settings.activeWorkplace.name} • 2027 Bordro & Vardiya',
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
              tooltip: 'Hızlı Maaş & Vardiya Kurulumu',
              onPressed: () => showQuickOnboardingSheet(context, ctrl),
              icon: Icon(Icons.rocket_launch_outlined,
                  color: theme.primary, size: 20),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: pages[_tabIndex],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.bolt_outlined),
              selectedIcon: Icon(Icons.bolt_rounded),
              label: 'Özet & Sayaç',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: '2027 Takvim',
            ),
            NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check_rounded),
              label: 'Bordro & Vergi',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome_rounded),
              label: 'PDF & Wrapped',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune_rounded),
              label: 'Ayar & PRO',
            ),
          ],
        ),
      ),
    );
  }
}
