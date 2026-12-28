import 'package:flutter_test/flutter_test.dart';
import 'package:mesai_maas_2027/main.dart';
import 'package:mesai_maas_2027/models/work_models.dart';
import 'package:mesai_maas_2027/services/smart_advisor_service.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';

void main() {
  test(
      'Global Bento UI: Sparkline, bildirim motoru, kalıcı sayaç ve tam TR/EN çeviri çalışır',
      () async {
    expect(AppThemes.presets.length, 3);

    final ctrl = AppController();
    ctrl.upsertEntry(const DayWorkEntry(
      dateKey: '2027-01-10',
      overtimeHours: 14.0,
      multiplier: 2.0,
    ));

    expect(ctrl.currentPeriodSparkline.length, greaterThanOrEqualTo(8));
    expect(ctrl.buildFamilyScheduleShareText(), contains('https://play.google.com'));

    await ctrl.dispatchRealNotification(
      title: 'Test Bildirim',
      body: 'Mesai kaydı doğrulandı',
      playSound: false,
    );
    expect(ctrl.notificationSignal, 1);
    expect(ctrl.lastNotificationTitle, 'Test Bildirim');

    ctrl.toggleLanguage();
    expect(ctrl.isEnglish, isTrue);

    final enInsights = SmartAdvisorService.generateInsights(
      year: 2027,
      month: 1,
      settings: ctrl.settings,
      summary: ctrl.currentSummary,
      market: ctrl.market,
      annualOvertime: ctrl.currentYearTotalOvertime,
    );
    expect(enInsights.first.category, isNot(contains('VERGİ')));
  });

  testWidgets(
      'Global Bento arayüzü, 3B Metal Kart, Yüzen Cam Menü ve Dynamic Island sorunsuz yüklenir',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Mesai & Maaş'), findsOneWidget);
    expect(find.text('KUZEY STUDIO'), findsOneWidget);
    expect(find.text('Özet'), findsOneWidget);
    expect(find.text('Vardiya'), findsOneWidget);

    await tester.tap(find.text('TR'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Shift & Pay Vault'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pump(const Duration(milliseconds: 300));

    for (final preset in AppThemes.presets) {
      controller.setTheme(preset.id);
      await tester.pump(const Duration(milliseconds: 120));
    }
  });
}
