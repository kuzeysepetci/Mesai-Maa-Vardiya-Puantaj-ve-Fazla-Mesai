import 'package:flutter_test/flutter_test.dart';
import 'package:mesai_maas_2027/main.dart';
import 'package:mesai_maas_2027/services/payroll_engine_2027.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';

void main() {
  test('2027 mevzuat motoru asgari ücret ve vergi dilimini doğru hesaplar', () {
    final minWageNet = PayrollEngine2027.calculateSingleMonthNetFromGross(
      PayrollEngine2027.minWageGross2027,
      0,
      0,
    );
    expect(minWageNet, closeTo(PayrollEngine2027.minWageNet2027, 1.0));

    final radar = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: 85000,
    );
    expect(radar.length, 12);
    expect(radar.first.bracketPercent, 15);
    expect(radar.last.bracketPercent, greaterThanOrEqualTo(27));
  });

  testWidgets('Ana ekran, 5 sekme ve 5 tema sorunsuz yüklenir',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mesai & Maaş'), findsOneWidget);
    expect(find.text('Özet & Sayaç'), findsOneWidget);

    await tester.tap(find.text('2027 Takvim'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Döngü Sihirbazı'), findsOneWidget);

    await tester.tap(find.text('Vergi & Bordro'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('2027 Kümülatif Vergi Dilimi Radarı'), findsOneWidget);

    for (final preset in AppThemes.presets) {
      controller.setTheme(preset.id);
      await tester.pump(const Duration(milliseconds: 100));
    }
  });
}
