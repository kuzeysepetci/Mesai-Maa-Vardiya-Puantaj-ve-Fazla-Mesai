import 'package:flutter_test/flutter_test.dart';
import 'package:mesai_maas_2027/main.dart';
import 'package:mesai_maas_2027/models/work_models.dart';
import 'package:mesai_maas_2027/services/payroll_engine_2027.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';

void main() {
  test('Faz 2: 2027 mevzuat motoru, bordro denetçisi ve yeni araçlar doğru çalışır',
      () {
    final minWageNet = PayrollEngine2027.calculateSingleMonthNetFromGross(
      PayrollEngine2027.minWageGross2027,
      0,
      0,
    );
    expect(minWageNet, closeTo(PayrollEngine2027.minWageNet2027, 1.0));

    final unemp = PayrollEngine2027.calculateUnemploymentBenefit2027(
      monthlyGross: 80000,
      insuredDaysLast3Years: 1080,
    );
    expect(unemp.durationMonths, 10);
    expect(unemp.monthlyBenefitNet, greaterThan(20000));

    final sick = PayrollEngine2027.calculateSickLeavePay2027(
      monthlyGross: 60000,
      reportDays: 8,
      isInpatient: false,
    );
    expect(sick.payableDays, 6);
    expect(sick.totalAllowance, greaterThan(5000));

    final ctrl = AppController();
    ctrl.upsertEntry(const DayWorkEntry(
      dateKey: '2027-01-10',
      overtimeHours: 5.0,
      multiplier: 2.0,
    ));
    final audit = PayrollEngine2027.auditBankDepositVsApp(
      month: 1,
      year: 2027,
      summary: ctrl.currentSummary,
      settings: ctrl.settings,
      bankDepositedAmount: ctrl.currentSummary.netTakeHome - 2500,
    );
    expect(audit.hasUnderpayment, isTrue);
    expect(audit.hrObjectionDraft, contains('Sayın İnsan Kaynakları'));

    final csv = ctrl.exportPeriodCsvForExcel();
    expect(csv, contains('Fazla Mesai (Saat)'));

    final backup = ctrl.exportBackupJson();
    expect(ctrl.importBackupJson(backup), isTrue);
  });

  testWidgets('Faz 2: Ana ekran, çoklu iş yeri, 5 sekme ve 5 tema sorunsuz yüklenir',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mesai & Maaş'), findsOneWidget);
    expect(find.text('+ Ek İş / Şantiye Ekle'), findsOneWidget);

    await tester.tap(find.text('2027 Takvim'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Döngü Sihirbazı'), findsOneWidget);

    await tester.tap(find.text('Bordro & Vergi'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
        find.text('Akıllı Bordro & Eksik Mesai Dedektörü'), findsOneWidget);

    for (final preset in AppThemes.presets) {
      controller.setTheme(preset.id);
      await tester.pump(const Duration(milliseconds: 100));
    }
  });
}
