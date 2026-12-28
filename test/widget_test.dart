import 'package:flutter_test/flutter_test.dart';
import 'package:mesai_maas_2027/main.dart';
import 'package:mesai_maas_2027/models/work_models.dart';
import 'package:mesai_maas_2027/services/smart_advisor_service.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';

void main() {
  test('Faz 3: 2027 mevzuat motoru, akıllı öneriler ve bakiye gizleme doğru çalışır',
      () {
    expect(AppThemes.presets.length, 3);

    final ctrl = AppController();
    ctrl.upsertEntry(const DayWorkEntry(
      dateKey: '2027-01-10',
      overtimeHours: 14.0,
      multiplier: 2.0,
    ));

    final insights = SmartAdvisorService.generateInsights(
      year: 2027,
      month: 1,
      settings: ctrl.settings,
      summary: ctrl.currentSummary,
      market: ctrl.market,
      annualOvertime: ctrl.currentYearTotalOvertime,
    );
    expect(insights, isNotEmpty);

    expect(ctrl.settings.hideBalances, isFalse);
    ctrl.toggleHideBalances();
    expect(ctrl.settings.hideBalances, isTrue);
  });

  testWidgets('Faz 3: Bankacılık arayüzü, Kuzey Studio markası ve 3 kurumsal tema yüklenir',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mesai & Maaş'), findsOneWidget);
    expect(find.text('KUZEY STUDIO'), findsOneWidget);
    expect(find.text('Hesap Özeti'), findsOneWidget);

    await tester.tap(find.text('Puantaj'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Döngü Sihirbazı'), findsOneWidget);

    await tester.tap(find.text('Bordro & Vergi'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Bordro & Maaş Fark Denetçisi'), findsOneWidget);

    for (final preset in AppThemes.presets) {
      controller.setTheme(preset.id);
      await tester.pump(const Duration(milliseconds: 100));
    }
  });
}
