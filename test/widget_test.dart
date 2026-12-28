import 'package:flutter_test/flutter_test.dart';
import 'package:mesai_maas_2027/main.dart';
import 'package:mesai_maas_2027/models/work_models.dart';
import 'package:mesai_maas_2027/services/smart_advisor_service.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';

void main() {
  test(
      'Faz 4: Sparkline, maaş günü geri sayımı, metinden vardiya aktarma ve TR/EN geçişi çalışır',
      () {
    expect(AppThemes.presets.length, 3);

    final ctrl = AppController();
    ctrl.upsertEntry(const DayWorkEntry(
      dateKey: '2027-01-10',
      overtimeHours: 14.0,
      multiplier: 2.0,
    ));

    expect(ctrl.currentPeriodSparkline.length, greaterThanOrEqualTo(8));
    expect(ctrl.paydayVelocityInfo.periodProgress, greaterThan(0));

    final importedLen = ctrl.importShiftsFromQuickText('G G A A N N İ İ');
    expect(importedLen, 8);

    final shareText = ctrl.buildFamilyScheduleShareText();
    expect(shareText, contains('Kuzey Studio'));

    ctrl.addCashAdvanceDeduction(2500);
    expect(ctrl.settings.monthlyDeductions, 2500);

    expect(ctrl.isEnglish, isFalse);
    ctrl.toggleLanguage();
    expect(ctrl.isEnglish, isTrue);

    final insights = SmartAdvisorService.generateInsights(
      year: 2027,
      month: 1,
      settings: ctrl.settings,
      summary: ctrl.currentSummary,
      market: ctrl.market,
      annualOvertime: ctrl.currentYearTotalOvertime,
    );
    expect(insights, isNotEmpty);
  });

  testWidgets(
      'Faz 4: Hareketli banka arka planı, Sparkline, TR/EN geçişi ve 3 tema sorunsuz yüklenir',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Mesai & Maaş'), findsOneWidget);
    expect(find.text('KUZEY STUDIO'), findsOneWidget);
    expect(find.text('TR'), findsOneWidget);

    await tester.tap(find.text('TR'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Shift & Pay Vault'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pump(const Duration(milliseconds: 250));

    for (final preset in AppThemes.presets) {
      controller.setTheme(preset.id);
      await tester.pump(const Duration(milliseconds: 100));
    }
  });
}
