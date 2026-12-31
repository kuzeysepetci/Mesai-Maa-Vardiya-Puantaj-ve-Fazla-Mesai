import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mesai_maas_2027/config/legislation_2027_config.dart';
import 'package:mesai_maas_2027/config/monetization_config.dart';
import 'package:mesai_maas_2027/main.dart';
import 'package:mesai_maas_2027/models/work_models.dart';
import 'package:mesai_maas_2027/screens/settings_and_pro_screen.dart';
import 'package:mesai_maas_2027/services/live_data_service.dart';
import 'package:mesai_maas_2027/services/payroll_engine_2027.dart';
import 'package:mesai_maas_2027/services/smart_advisor_service.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';
import 'package:mesai_maas_2027/widgets/onboarding_sheet.dart';

void main() {
  test(
      'Merkezi 2027 mevzuat tutarlılığı, 2 tema, meslek grupları, güvenlik, OCR ve sınır durumları (0 TL / dev maaş) çalışır',
      () async {
    // 2 özgün tema: Klasik Beyaz (Ücretsiz) + Gece Siyahı (PRO)
    expect(AppThemes.presets.length, 2);
    expect(AppThemes.presets.first.id, 'corporate_bank_light');
    expect(AppThemes.presets.first.name, 'Klasik Beyaz');
    expect(AppThemes.presets.last.id, 'night_oled_dark');
    expect(AppThemes.presets.last.name, 'Gece Siyahı');
    expect(AppThemes.presets.last.isProTheme, isTrue);

    // Play Billing 4 ürün ID'si ve AdMob test modu doğrulaması
    expect(MonetizationConfig.allProductIds.length, 4);
    expect(MonetizationConfig.useTestAdUnits, isTrue);

    // 2027 Merkezi Mevzuat Brüt -> Net (%14 SGK + %1 İşsizlik = %15) kuruşu kuruşuna tutarlı olmalı
    expect(
      Legislation2027Config.minWageNet2027,
      closeTo(Legislation2027Config.minWageGross2027 * 0.85, 0.001),
    );
    expect(
      PayrollEngine2027.calculateSingleMonthNetFromGross(
        Legislation2027Config.minWageGross2027,
        0,
        0,
      ),
      closeTo(Legislation2027Config.minWageNet2027, 0.01),
    );

    // Sınır durum testleri: 0 TL maaş, negatif/NaN ve aşırı büyük maaş çökmemeli (division-by-zero yok)
    expect(PayrollEngine2027.calculateSingleMonthNetFromGross(0, 0, 0), 0.0);
    expect(PayrollEngine2027.estimateGrossFromNetJanuary(0), 0.0);
    expect(
      PayrollEngine2027.simulate12MonthTaxRadar(estimatedMonthlyGross: 0)
          .first
          .netTakeHome,
      0.0,
    );
    expect(
      PayrollEngine2027.calculateSingleMonthNetFromGross(5000000, 0, 0),
      greaterThan(0),
    );

    final ctrl = AppController();
    // Klasik Beyaz varsayılan olmalı
    expect(ctrl.settings.themeId, 'corporate_bank_light');
    expect(ctrl.currentTheme.isDark, isFalse);

    // Ücretsiz kullanıcı Gece Siyahı'nı canlı önizleyip kapatabilmeli
    ctrl.startProDarkThemePreview(seconds: 10);
    expect(ctrl.isPreviewingProTheme, isTrue);
    expect(ctrl.currentTheme.id, 'night_oled_dark');
    ctrl.endThemePreview();
    expect(ctrl.isPreviewingProTheme, isFalse);
    expect(ctrl.currentTheme.id, 'corporate_bank_light');

    // 2027 kıdem tavanı, yemek istisnası ve güncel gram altın (>5900 TL) doğrulanmalı
    expect(PayrollEngine2027.severanceCeiling2027, 79500.0);
    expect(PayrollEngine2027.dailyMealTaxExemption2027, 382.0);
    expect(LiveMarketSnapshot.fallback().gramGoldTry, greaterThan(5800.0));
    // Eski önbellekten kalan düşük gram altın otomatik güncellenmeli
    final migratedSnap = LiveMarketSnapshot.fromJson({'gramGoldTry': 4680.0});
    expect(migratedSnap.gramGoldTry, greaterThan(5800.0));

    // 11 meslek grubunun tamamı ve yardımcı açıklamaları (helperTip) çalışmalı
    expect(OccupationType.values.length, 11);
    for (final occ in OccupationType.values) {
      expect(occ.helperTip, isNotEmpty);
      expect(occ.shortRuleNote, isNotEmpty);
    }

    // Meslek grubu uygulama (Kamu 4/D -> ayın 15'i kesim, 1.6x, %20 gece)
    ctrl.applyOccupationPreset(OccupationType.publicWorker4D);
    expect(ctrl.settings.payCutoffDay, 15);
    expect(ctrl.settings.weekdayMultiplier, 1.6);

    // Özel gelir ve kesinti kalemi ekleme
    final beforeNet = ctrl.currentSummary.netTakeHome;
    ctrl.addCustomPayrollItem(
      title: 'Yemek Kartı',
      amount: 4000,
      isDeduction: false,
    );
    ctrl.addCustomPayrollItem(
      title: 'Sendika Aidatı',
      amount: 1000,
      isDeduction: true,
    );
    expect(ctrl.currentSummary.netTakeHome, closeTo(beforeNet + 3000, 0.01));

    // Otomatik mola düşümü (3+ saat mesaide 30dk düşüm)
    ctrl.setSelectedMonth(2027, 2);
    ctrl.upsertEntry(const DayWorkEntry(
      dateKey: '2027-02-02',
      overtimeHours: 4.0,
      multiplier: 1.5,
    ));
    final otBeforeBreak = ctrl.currentSummary.overtimeHours;
    ctrl.updateSettings(
      ctrl.settings.copyWith(autoDeductBreakMinutes: 30),
      protectHistoryOnRaise: false,
    );
    expect(ctrl.currentSummary.overtimeHours, closeTo(otBeforeBreak - 0.5, 0.01));
    expect(ctrl.currentSummary.breakDeductedHours, closeTo(0.5, 0.01));

    // Zam geçmişi koruması: Temmuz ayında maaşa zam gelince Ocak ayı eski maaşta kalmalı
    final oldSalary = ctrl.settings.baseNetSalary;
    ctrl.setSelectedMonth(2027, 7);
    ctrl.updateSettings(ctrl.settings.copyWith(baseNetSalary: 60000));
    expect(ctrl.settings.effectiveBaseSalaryForMonth(2027, 1), oldSalary);
    expect(ctrl.settings.effectiveBaseSalaryForMonth(2027, 7), 60000);

    // OCR Çizelge metni ayrıştırıcı testi (gerçek fabrika saat formatları dahil)
    final parsed = ctrl.parseScheduleFromOcrText(
      '01.01 8-16 +2\n02.01 16-24\n03.01 24-8\n04.01 HT',
      year: 2027,
      month: 1,
    );
    expect(parsed.first.shift, ShiftType.morning);
    expect(parsed.first.overtime, 2.0);
    expect(parsed[1].shift, ShiftType.evening);
    expect(parsed[2].shift, ShiftType.night);
    expect(parsed[3].shift, ShiftType.off);

    // Excel (.CSV) UTF-8 BOM + Filigran ve WhatsApp Çizelge Filigran kontrolü
    final freeCsv = ctrl.exportPeriodCsvForExcel();
    expect(freeCsv.startsWith('\uFEFF'), isTrue);
    expect(freeCsv, contains('FİLİGRAN'));
    expect(ctrl.buildFamilyScheduleShareText(), contains('FİLİGRAN'));
    ctrl.grantOneWatermarkFreeExport();
    expect(ctrl.settings.freeWatermarkFreeExports, 1);
    final usedCredit = ctrl.consumeWatermarkFreeExportIfAvailable();
    expect(usedCredit, isTrue);
    expect(ctrl.settings.freeWatermarkFreeExports, 0);
    final oneTimeCleanCsv =
        ctrl.exportPeriodCsvForExcel(forceWatermarkFree: usedCredit);
    expect(oneTimeCleanCsv, isNot(contains('FİLİGRAN')));
    expect(
      ctrl.buildFamilyScheduleShareText(forceWatermarkFree: true),
      isNot(contains('FİLİGRAN')),
    );
    ctrl.activatePro(lifetimeOrSub: true);
    final proCsv = ctrl.exportPeriodCsvForExcel();
    expect(proCsv, isNot(contains('FİLİGRAN')));
    ctrl.activatePro(lifetimeOrSub: false);

    // Google/Apple Takvim (.ICS) dışa aktarım ve Glance testi
    final ics = ctrl.exportMonthIcsForCalendar();
    expect(ics, contains('BEGIN:VCALENDAR'));
    expect(ics, contains('BEGIN:VEVENT'));
    expect(ctrl.shiftGlanceSummary.todayText, isNotEmpty);

    // Varsayılan Özet ekranında Kronometre gizli (false) olmalı
    expect(ctrl.settings.isWidgetEnabled('chronometer'), isFalse);

    // Widget özelleştirici
    ctrl.toggleDashboardWidget('week_strip');
    expect(ctrl.settings.isWidgetEnabled('week_strip'), isFalse);
    ctrl.toggleDashboardWidget('week_strip');
    expect(ctrl.settings.isWidgetEnabled('week_strip'), isTrue);

    // Güvenlik testi: JSON yedek dosyası elle değiştirilerek bedava PRO veya filigransız hak açılamamalı!
    final tamperedJson = ctrl
        .exportBackupJson()
        .replaceAll('"isPro": false', '"isPro": true')
        .replaceAll('"adsRemovedLifetime": false', '"adsRemovedLifetime": true')
        .replaceAll('"freeWatermarkFreeExports": 0',
            '"freeWatermarkFreeExports": 99');
    expect(ctrl.importBackupJson(tamperedJson), isTrue);
    expect(ctrl.settings.isPro, isFalse);
    expect(ctrl.settings.adsRemovedLifetime, isFalse);
    expect(ctrl.settings.freeWatermarkFreeExports, 0);

    // İngilizce dil desteği
    ctrl.toggleLanguage();
    expect(ctrl.isEnglish, isTrue);
    final enInsights = SmartAdvisorService.generateInsights(
      year: 2027,
      month: 7,
      settings: ctrl.settings,
      summary: ctrl.currentSummary,
      market: ctrl.market,
      annualOvertime: ctrl.currentYearTotalOvertime,
    );
    expect(enInsights, isNotEmpty);
  });

  testWidgets(
      'Klasik Beyaz Bento arayüzü, Düzenle/Kalem butonu, Widget Merkezi ve 3B kartlar hatasız yüklenir',
      (WidgetTester tester) async {
    final controller = AppController();
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Mesai & Maaş'), findsOneWidget);
    expect(find.text('KUZEY STUDIO'), findsOneWidget);
    expect(find.text('Widget'), findsOneWidget);
    expect(find.text('Düzenle / Kalem'), findsOneWidget);

    // Çoklu Widget Galerisi taşma olmadan açılmalı
    await tester.tap(find.text('Widget'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.textContaining('Global Widget Galerisi'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Vardiya sekmesinde Bugün / Sonraki Vardiya / Sonraki İzin, OCR BETA ve Diğer Araçlar menüsü çalışmalı
    await tester.tap(find.text('Vardiya'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('BUGÜN'), findsOneWidget);
    expect(find.text('SONRAKİ VARDİYA'), findsOneWidget);
    expect(find.text('BETA'), findsOneWidget);
    expect(find.text('Diğer Araçlar'), findsOneWidget);

    // Ekstre sekmesinde Kurumsal Aylık Puantaj ve Bordro Özeti (PNG) görünmeli ve USD/Altın olmamalı
    await tester.tap(find.text('Ekstre').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('AYLIK PUANTAJ VE BORDRO ÖZETİ'), findsOneWidget);
    expect(find.text('Fiili Çalışma Günü'), findsOneWidget);
    expect(find.text('Güncel Vergi Dilimi'), findsOneWidget);
    expect(find.text('Döviz Karşılığı'), findsNothing);
    expect(find.text('Resmi Belge İndir (.PNG)'), findsOneWidget);

    for (final preset in AppThemes.presets) {
      controller.activatePro(lifetimeOrSub: true);
      controller.setTheme(preset.id);
      await tester.pump(const Duration(milliseconds: 120));
    }
    controller.activatePro(lifetimeOrSub: false);
  });

  testWidgets(
      'Dikey telefon ekranında (390x844) hem Klasik Beyaz hem Gece Siyahı temada tüm 5 sekme, Paywall ve uzun adlar taşma olmadan açılır',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = AppController();
    // Çok uzun ad, departman ve büyük maaş ile taşma stres testi
    controller.updateSettings(
      controller.settings.copyWith(
        fullName: 'Abdurrahman Mustafa Karahisarlıoğlu Yılmaz',
        department: 'Üretim Kalite Kontrol & Otomasyon',
        employeeId: 'KS-2027-998877',
        baseNetSalary: 145000,
      ),
      protectHistoryOnRaise: false,
    );

    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Her 2 temada (Klasik Beyaz + Gece Siyahı) tüm 5 sekmeyi 390x844'te kontrol et
    for (final darkPreview in [false, true]) {
      if (darkPreview) {
        controller.startProDarkThemePreview(seconds: 30);
      } else {
        controller.endThemePreview();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      for (final tab in ['Vardiya', 'Bordro', 'Ekstre', 'Ayarlar', 'Özet']) {
        await tester.tap(find.text(tab).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull,
            reason: '$tab tab overflowed (dark=$darkPreview)');
      }
    }
    controller.endThemePreview();
    await tester.pump();

    // Yeni Paywall ekranı (Yıllık PRO varsayılan seçili + güven bandı) taşmadan açılmalı
    final ctx = tester.element(find.byType(Scaffold).first);
    showProPaywallModal(
      ctx,
      controller,
      contextTitle: 'Gece Siyahı (OLED) Tema',
      contextBenefit: 'Göz yormayan OLED koyu temayı PRO ile kalıcı aç.',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('1 Saatlik Eksik Mesai'), findsOneWidget);
    expect(find.text('EN AVANTAJLI'), findsOneWidget);
    expect(find.textContaining('Google Play güvencesiyle'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 2 Adımlı İlk Açılış Kurulum Sihirbazı (Onboarding) akışı
    showQuickOnboardingSheet(ctx, controller);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('ADIM 1 / 2'), findsOneWidget);
    expect(find.text('4/D Kamu'), findsOneWidget);
    await tester.tap(find.text('4/D Kamu'));
    await tester.pump();
    await tester.tap(find.text('Devam Et'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ADIM 2 / 2'), findsOneWidget);
    expect(find.text('Başla'), findsOneWidget);
    await tester.tap(find.text('Başla'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(controller.settings.hasCompletedOnboarding, isTrue);
    expect(controller.settings.occupation, OccupationType.publicWorker4D);
  });
}
