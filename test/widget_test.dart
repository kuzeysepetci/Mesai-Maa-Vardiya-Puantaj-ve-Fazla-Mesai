import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mesai_maas_2027/config/legislation_2027_config.dart';
import 'package:mesai_maas_2027/config/monetization_config.dart';
import 'package:mesai_maas_2027/main.dart';
import 'package:mesai_maas_2027/models/work_models.dart';
import 'package:mesai_maas_2027/screens/settings_and_pro_screen.dart';
import 'package:mesai_maas_2027/services/live_data_service.dart';
import 'package:mesai_maas_2027/services/occupation_matcher.dart';
import 'package:mesai_maas_2027/services/payroll_engine_2027.dart';
import 'package:mesai_maas_2027/services/smart_advisor_service.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';
import 'package:mesai_maas_2027/widgets/onboarding_sheet.dart';
import 'package:mesai_maas_2027/widgets/photo_roster_ocr_sheet.dart';

void main() {
  test(
      'Temiz 0 TL başlangıç, 20+ meslek & akıllı eşleştirme, çoklu OCR, 2027 mevzuat ve güvenlik kuralları çalışır',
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

    // Sınır durum testleri: 0 TL maaş ve aşırı büyük maaş çökmemeli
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
    // İlk açılış tamamen temiz (0 TL / boş takvim / sahte hedef yok)
    expect(ctrl.settings.baseNetSalary, 0.0);
    expect(ctrl.settings.dailyWage, 0.0);
    expect(ctrl.settings.goalTitle, isEmpty);
    expect(ctrl.entries, isEmpty);
    expect(ctrl.settings.themeId, 'corporate_bank_light');
    expect(ctrl.currentTheme.isDark, isFalse);

    // Varsayılan Özet ekranında Kronometre ve ipucu kutusu gizli olmalı
    expect(ctrl.settings.isWidgetEnabled('chronometer'), isFalse);
    expect(ctrl.settings.isWidgetEnabled('advisor'), isFalse);

    // 20 gerçek Türkiye sektörü + yardımcı ipuçları
    expect(OccupationType.values.length, 20);
    for (final occ in OccupationType.values) {
      expect(occ.helperTip, isNotEmpty);
      expect(occ.shortRuleNote, isNotEmpty);
    }

    // Kendi Mesleğini Yaz akıllı anahtar kelime eşleştirme testi
    expect(
      OccupationMatcher.matchCustomProfession('CNC operatörü').occupation,
      OccupationType.cncTechnician,
    );
    expect(
      OccupationMatcher.matchCustomProfession('barista').occupation,
      OccupationType.cafeBarista,
    );
    expect(
      OccupationMatcher.matchCustomProfession('forklift şoförü').occupation,
      OccupationType.warehouseCargo,
    );
    expect(
      OccupationMatcher.matchCustomProfession('gece bekçisi').occupation,
      OccupationType.security,
    );
    expect(
      OccupationMatcher.matchCustomProfession('aşçı yardımcısı').occupation,
      OccupationType.cafeBarista,
    );
    expect(
      OccupationMatcher.matchCustomProfession('eczacı kalfası').occupation,
      OccupationType.pharmacyTech,
    );

    // Custom meslek uygulaması
    ctrl.applyCustomProfessionText('CNC Torna Operatörü');
    expect(ctrl.settings.occupation, OccupationType.cncTechnician);
    expect(ctrl.settings.effectiveOccupationLabel, 'CNC Torna Operatörü');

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
    final migratedSnap = LiveMarketSnapshot.fromJson({'gramGoldTry': 4680.0});
    expect(migratedSnap.gramGoldTry, greaterThan(5800.0));

    // Meslek grubu uygulama (Kamu 4/D -> ayın 15'i kesim, 1.6x)
    ctrl.applyOccupationPreset(OccupationType.publicWorker4D);
    expect(ctrl.settings.payCutoffDay, 15);
    expect(ctrl.settings.weekdayMultiplier, 1.6);
    expect(ctrl.settings.customOccupationLabel, isEmpty);

    // Maaş ve özel gelir/kesinti kalemi ekleme
    ctrl.updateSettings(
      ctrl.settings.copyWith(baseNetSalary: 45000),
      protectHistoryOnRaise: false,
    );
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

    // Otomatik mola düşümü (0 dk -> 30 dk geçişinde 4 saatlik mesaiden 30 dk düşüm)
    ctrl.updateSettings(
      ctrl.settings.copyWith(autoDeductBreakMinutes: 0),
      protectHistoryOnRaise: false,
    );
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

    // Çoklu Personel OCR satır algılama + 1..31 tam gün ve belirsiz gün tespiti
    const multiPersonOcr =
        'Ahmet Yılmaz | 07-15 | 15-23 | 23-07 | HT | R | FM+3\n'
        'Ayşe Kaya | 08-18 | Nöbet | İzin | Yİ | G+2';
    final rows = ctrl.extractRosterRowsFromOcrText(multiPersonOcr);
    expect(rows.length, 2);
    expect(rows.first.name, contains('Ahmet'));
    expect(rows.last.name, contains('Ayşe'));

    final parsed = ctrl.parseScheduleFromOcrText(
      '01.01 07-15 FM+2\n02.01 15-23\n03.01 23-07\n04.01 HT\n05.01 R\n06.01 Yİ',
      year: 2027,
      month: 1,
    );
    expect(parsed.length, 31); // Ocak 31 günün tamamı eksiksiz dönmeli
    expect(parsed[0].shift, ShiftType.morning);
    expect(parsed[0].overtime, 2.0);
    expect(parsed[0].uncertain, isFalse);
    expect(parsed[1].shift, ShiftType.evening);
    expect(parsed[2].shift, ShiftType.night);
    expect(parsed[3].shift, ShiftType.off);
    expect(parsed[4].shift, ShiftType.sickLeave);
    expect(parsed[5].shift, ShiftType.annualLeave);
    expect(parsed[10].uncertain, isTrue); // Girilmeyen gün sarı belirsiz işaretli

    // Excel (.CSV) UTF-8 BOM + Filigran ve tek seferlik +1 hak kontrolü
    final freeCsv = ctrl.exportPeriodCsvForExcel();
    expect(freeCsv.startsWith('\uFEFF'), isTrue);
    expect(freeCsv, contains('FİLİGRAN'));
    expect(ctrl.buildFamilyScheduleShareText(), contains('FİLİGRAN'));
    ctrl.grantOneWatermarkFreeExport();
    expect(ctrl.settings.freeWatermarkFreeExports, 1);
    final usedCredit = ctrl.consumeWatermarkFreeExportIfAvailable();
    expect(usedCredit, isTrue);
    expect(ctrl.settings.freeWatermarkFreeExports, 0);
    expect(
      ctrl.exportPeriodCsvForExcel(forceWatermarkFree: usedCredit),
      isNot(contains('FİLİGRAN')),
    );
    ctrl.activatePro(lifetimeOrSub: true);
    expect(ctrl.exportPeriodCsvForExcel(), isNot(contains('FİLİGRAN')));
    ctrl.activatePro(lifetimeOrSub: false);

    // Google/Apple Takvim (.ICS) dışa aktarım ve örnek veri yükleme
    ctrl.loadSampleDemoData();
    expect(ctrl.entries, isNotEmpty);
    final ics = ctrl.exportMonthIcsForCalendar();
    expect(ics, contains('BEGIN:VCALENDAR'));
    expect(ics, contains('BEGIN:VEVENT'));

    // Güvenlik testi: JSON yedek dosyası elle değiştirilerek bedava PRO veya filigransız hak açılamamalı!
    final tamperedJson = ctrl
        .exportBackupJson()
        .replaceAll('"isPro": false', '"isPro": true')
        .replaceAll('"adsRemovedLifetime": false', '"adsRemovedLifetime": true')
        .replaceAll(
            '"freeWatermarkFreeExports": 0', '"freeWatermarkFreeExports": 99');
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
      'Temiz başlangıç, "(Filigranlı)" etiketsiz butonlar, 5 grup Ayarlar ve 3 Adımlı Onboarding akışı sorunsuz çalışır',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = AppController();
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Özet ekranında temiz başlangıç kartı görünür, "(Filigranlı)" yoktur
    expect(find.textContaining('15 Saniyede Kişisel Bordronu'), findsOneWidget);
    expect(find.textContaining('(Filigranlı)'), findsNothing);

    // Ekstre sekmesinde temiz resmi butonlar olmalı ve "(Filigranlı)" kelimesi bulunmamalı
    await tester.tap(find.text('Ekstre').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.scrollUntilVisible(
      find.text('Resmi A4 PDF'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Resmi A4 PDF'), findsOneWidget);
    expect(find.text('Excel Tablosu (.xlsx)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Vardiya Özeti Paylaş'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Vardiya Özeti Paylaş'), findsOneWidget);
    expect(find.textContaining('(Filigranlı)'), findsNothing);
    expect(tester.takeException(), isNull);

    // Ayarlar sekmesinde 5 temiz kategori + Ödüllü Video (+1 Temiz Çıktı) bulunmalı
    await tester.tap(find.text('Ayarlar').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('1. Profil & Meslek'), findsOneWidget);
    expect(find.text('Ödüllü Video (+1 Temiz Çıktı)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('2. Maaş & Kesintiler'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('2. Maaş & Kesintiler'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('5. Yedekleme & 2027 Mevzuat'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('5. Yedekleme & 2027 Mevzuat'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 3 Adımlı Hızlı Kurulum Sihirbazı (Onboarding) testi
    final ctx = tester.element(find.byType(Scaffold).first);
    showQuickOnboardingSheet(ctx, controller, isFirstLaunch: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('ADIM 1 / 3'), findsOneWidget);
    expect(find.text('4/D Kamu İşçisi'), findsWidgets);
    await tester.ensureVisible(find.text('4/D Kamu İşçisi').last);
    await tester.tap(find.text('4/D Kamu İşçisi').last);
    await tester.pump();
    await tester.ensureVisible(find.text('Devam Et'));
    await tester.tap(find.text('Devam Et'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ADIM 2 / 3'), findsOneWidget);
    await tester.ensureVisible(find.text('Özeti Gör'));
    await tester.tap(find.text('Özeti Gör'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ADIM 3 / 3'), findsOneWidget);
    expect(find.text('Kendi Bordromu Başlat'), findsOneWidget);
    await tester.ensureVisible(find.text('Kendi Bordromu Başlat'));
    await tester.tap(find.text('Kendi Bordromu Başlat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(controller.settings.hasCompletedOnboarding, isTrue);
    expect(controller.settings.occupation, OccupationType.publicWorker4D);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'DİKEY (360x800, 390x844) ve YATAY (800x360, 844x390) telefon ekranlarında 5 sekme, 2 tema, Onboarding, OCR ve Paywall SIFIR taşma ile çalışır',
      (WidgetTester tester) async {
    final controller = AppController();
    controller.updateSettings(
      controller.settings.copyWith(
        fullName: 'Abdurrahman Mustafa Karahisarlıoğlu Yılmaz',
        department: 'Üretim Kalite Kontrol & Otomasyon',
        employeeId: 'KS-2027-998877',
        baseNetSalary: 145000,
        hasCompletedOnboarding: true,
      ),
      protectHistoryOnRaise: false,
    );

    final viewports = <Size>[
      const Size(360, 800), // Dar dikey telefon
      const Size(390, 844), // Standart dikey telefon
      const Size(800, 360), // Dar yatay telefon
      const Size(844, 390), // Standart yatay telefon
    ];

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    for (final size in viewports) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(MesaiMaas2027App(controller: controller));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      for (final darkPreview in [false, true]) {
        if (darkPreview) {
          controller.startProDarkThemePreview(seconds: 60);
        } else {
          controller.endThemePreview();
        }
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        for (final tab in ['Vardiya', 'Bordro', 'Ekstre', 'Ayarlar', 'Özet']) {
          await tester.tap(find.text(tab).last);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            tester.takeException(),
            isNull,
            reason:
                '$tab tab overflowed at ${size.width.toInt()}x${size.height.toInt()} (dark=$darkPreview)',
          );
        }
      }
      controller.endThemePreview();
      await tester.pump();

      // Modal testleri (Paywall + OCR + Onboarding) her ekran boyutunda sıfır taşma vermeli
      final ctx = tester.element(find.byType(Scaffold).first);

      showProPaywallModal(
        ctx,
        controller,
        contextTitle: 'Gece Siyahı (OLED) Tema',
        contextBenefit: 'Göz yormayan OLED koyu temayı PRO ile kalıcı aç.',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.takeException(),
        isNull,
        reason:
            'Paywall overflowed at ${size.width.toInt()}x${size.height.toInt()}',
      );
      Navigator.of(ctx).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      showPhotoRosterOcrSheet(ctx, controller);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.takeException(),
        isNull,
        reason:
            'OCR sheet overflowed at ${size.width.toInt()}x${size.height.toInt()}',
      );
      Navigator.of(ctx).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      showQuickOnboardingSheet(ctx, controller, isFirstLaunch: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester.takeException(),
        isNull,
        reason:
            'Onboarding overflowed at ${size.width.toInt()}x${size.height.toInt()}',
      );
      Navigator.of(ctx).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
    }
  });
}
