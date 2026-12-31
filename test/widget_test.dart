import 'dart:convert';
import 'package:archive/archive.dart';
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
import 'package:mesai_maas_2027/services/xlsx_exporter.dart';
import 'package:mesai_maas_2027/state/app_controller.dart';
import 'package:mesai_maas_2027/theme/app_themes.dart';
import 'package:mesai_maas_2027/widgets/onboarding_sheet.dart';
import 'package:mesai_maas_2027/widgets/photo_roster_ocr_sheet.dart';
import 'package:mesai_maas_2027/widgets/smart_review_sheet.dart';

void main() {
  test(
      'Tek Kaynak (Single Source of Truth), Gün Sayısı Tutarlılığı, Yevmiye Hesabı, Gerçek 2 Sekmeli XLSX, Akıllı Review ve Güvenlik çalışır',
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

    // 2027 Resmi Gazete (31 Aralık 2026) Kesinleşen Rakamlar Doğrulaması
    expect(Legislation2027Config.minWageGross2027, 42966.0);
    expect(Legislation2027Config.minWageNet2027, 36521.10);
    expect(Legislation2027Config.minWageDailyGross2027, closeTo(1432.20, 0.01));
    expect(Legislation2027Config.sgkCeilingMonthly2027, 386694.0);
    expect(
      Legislation2027Config.maxWorkerPremiumMonthly2027,
      closeTo(58004.10, 0.01),
    );
    expect(Legislation2027Config.dailyMealTaxExemption2027, 380.0);
    expect(Legislation2027Config.dailyMealTaxExemptionInclKdv2027, 418.0);
    expect(Legislation2027Config.dailyCommuteTaxExemption2027, 200.0);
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

    // 2027 SGK Prime Esas Kazanç Tavanı (386.694 TL -> Maks 58.004,10 TL işçi primi)
    const highGross = 500000.0;
    final radarHigh = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: highGross,
    );
    expect(radarHigh.length, 12);
    final highSummary = PayrollEngine2027.calculatePeriodSummary(
      year: 2027,
      month: 1,
      settings: UserSettings(baseNetSalary: 320000),
      entries: const {},
    );
    expect(highSummary.estimatedGross,
        greaterThan(Legislation2027Config.sgkCeilingMonthly2027));
    expect(
      highSummary.sgkWorkerDeduction + highSummary.unemploymentDeduction,
      closeTo(Legislation2027Config.maxWorkerPremiumMonthly2027, 0.05),
    );
    // 240B / 500B / 1.9M / 6.7M 2027 vergi dilimi geçiş testi
    expect(PayrollEngine2027.currentBracketPercent(200000), 15);
    expect(PayrollEngine2027.currentBracketPercent(300000), 20);
    expect(PayrollEngine2027.currentBracketPercent(1000000), 27);
    expect(PayrollEngine2027.currentBracketPercent(3000000), 35);
    expect(PayrollEngine2027.currentBracketPercent(7000000), 40);

    // 1.0x Normal Saatlik vs 1.5x Fazla Mesai ve Gerçek 7 Günlük "Bu Hafta" Hesabı
    const monthlySalary = 45000.0;
    final s45 = UserSettings(baseNetSalary: monthlySalary, payCutoffDay: 1);
    final normalHourly = s45.hourlyNetRateForSalary(monthlySalary); // 200 TL
    expect(normalHourly, closeTo(200.0, 0.01));
    expect(normalHourly * 1.5, closeTo(300.0, 0.01));
    final refMonday = DateTime(2027, 6, 7); // Pazartesi
    final s45Sum = PayrollEngine2027.calculatePeriodSummary(
      year: 2027,
      month: 6,
      settings: s45,
      entries: const {},
    );
    final weekBase = PayrollEngine2027.calculateWeekBreakdown(
      weekStart: refMonday,
      settings: s45,
      periodSummary: s45Sum,
      entries: const {},
    );
    final keyMon = PayrollEngine2027.formatDateKey(refMonday);
    final weekWithOt = PayrollEngine2027.calculateWeekBreakdown(
      weekStart: refMonday,
      settings: s45,
      periodSummary: s45Sum,
      entries: {
        keyMon: DayWorkEntry(
          dateKey: keyMon,
          shift: ShiftType.morning,
          overtimeHours: 2.0,
          multiplier: 1.5,
        ),
      },
    );
    expect(weekWithOt.totalHours - weekBase.totalHours, closeTo(2.0, 0.01));
    expect(
      weekWithOt.estimatedPay - weekBase.estimatedPay,
      closeTo(2.0 * normalHourly * 1.5, 0.5),
    );

    // Sınır durum testleri: 0 TL ve dev maaş çökmemeli
    expect(PayrollEngine2027.calculateSingleMonthNetFromGross(0, 0, 0), 0.0);
    expect(PayrollEngine2027.estimateGrossFromNetJanuary(0), 0.0);
    expect(
      PayrollEngine2027.calculateSingleMonthNetFromGross(5000000, 0, 0),
      greaterThan(0),
    );

    final ctrl = AppController();
    // İlk açılış tamamen temiz (0 TL / boş takvim / boş ad soyad - "Çalışan Profili" yok)
    expect(ctrl.settings.fullName, isEmpty);
    expect(ctrl.settings.baseNetSalary, 0.0);
    expect(ctrl.settings.dailyWage, 0.0);
    expect(ctrl.settings.goalTitle, isEmpty);
    expect(ctrl.entries, isEmpty);
    expect(ctrl.shouldTriggerSmartReviewPrompt, isFalse);

    // SONRAKİ İZİN TARİH ARALIĞI TESTİ (Aynı ay "9–10 Oca", ay geçişi "30 Oca–1 Şub", asla "6 Şub–7 Oca" yok!)
    expect(
      PayrollEngine2027.formatShortDateRange(
        DateTime(2027, 1, 9),
        DateTime(2027, 1, 10),
      ),
      '9–10 Oca',
    );
    expect(
      PayrollEngine2027.formatShortDateRange(
        DateTime(2027, 1, 30),
        DateTime(2027, 2, 1),
      ),
      '30 Oca–1 Şub',
    );
    expect(
      PayrollEngine2027.formatShortDateRange(
        DateTime(2027, 2, 6),
        DateTime(2027, 2, 7),
      ),
      '6–7 Şub',
    );

    // 12 AYLIK VERGİ DİLİMİ GEÇİŞ AYI TESTİ (53.202,10 TL matrah -> 5. ay Mayıs 266.010,50 > 240.000 -> %20 Geçiş Ayı!)
    const mayCrossGross = 53202.10 / 0.85;
    final radarMay = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: mayCrossGross,
    );
    expect(radarMay[3].bracketPercent, 15); // Nisan: 212.808,40 <= 240.000 -> %15
    expect(radarMay[4].cumulativeTaxBase, closeTo(266010.50, 1.0));
    expect(radarMay[4].bracketPercent, 20); // Mayıs: 266.010,50 > 240.000 -> %20
    expect(radarMay[4].isTransitionMonth, isTrue);

    // 1 OCAK RESMİ TATİL TAKVİM & EKSTRE TUTARLILIĞI TESTİ
    final janSettings = UserSettings(baseNetSalary: 45000, payCutoffDay: 1);
    final janUnworked = PayrollEngine2027.calculatePeriodSummary(
      year: 2027,
      month: 1,
      settings: janSettings,
      entries: const {},
    );
    // 1 Ocak 2027 Cuma çalışılmadı -> Tatil/İzin sayılır (20 fiili + 11 izin/tatil = 31)
    expect(janUnworked.workedDays, 20);
    expect(janUnworked.publicHolidayOffCount, 1);
    expect(janUnworked.publicHolidayWorkedCount, 0);
    expect(janUnworked.totalLeaveAndOffDays, 11);
    expect(janUnworked.workedDays + janUnworked.totalLeaveAndOffDays, 31);

    // 1 Ocak 2027 Cuma çalışıldı (UBGT) -> Fiili 21 + UBGT 1 + İzin 10 = 31
    final janWorked = PayrollEngine2027.calculatePeriodSummary(
      year: 2027,
      month: 1,
      settings: janSettings,
      entries: const {
        '2027-01-01': DayWorkEntry(
          dateKey: '2027-01-01',
          shift: ShiftType.morning,
          holidayWorked: true,
        ),
      },
    );
    expect(janWorked.workedDays, 21);
    expect(janWorked.publicHolidayOffCount, 0);
    expect(janWorked.publicHolidayWorkedCount, 1);
    expect(janWorked.totalLeaveAndOffDays, 10);
    expect(janWorked.holidayExtraPay, greaterThan(0));

    // 1. GÜN SAYISI MATEMATİKSEL TUTARLILIK TESTİ (Kesim günü 1 ve 15 için %100 eşitlik)
    for (final cutoff in [1, 15]) {
      ctrl.setSelectedMonth(2027, 6);
      ctrl.updateSettings(
        ctrl.settings.copyWith(
          workMode: WorkMode.dailyWage,
          dailyWage: 2000.0,
          payCutoffDay: cutoff,
        ),
        protectHistoryOnRaise: false,
      );
      final sum = ctrl.currentSummary;
      final glance = ctrl.shiftGlanceSummary;

      // Yevmiye modunda takvim boşken bile planlı fiili günler hesaba yansımalı (asla 0 TL değil!)
      // (15 Mayıs–14 Haziran 2027 döneminde 17–19 Mayıs Kurban Bayramı + 19 Mayıs resmi tatil olduğu için 18 fiili gün)
      expect(sum.workedDays, greaterThanOrEqualTo(18));
      expect(sum.baseEarnings, closeTo(sum.workedDays * 2000.0, 0.01));
      expect(sum.netTakeHome, closeTo(sum.baseEarnings, 0.01));

      // Fiili gün == Gündüz + Akşam + Gece
      expect(
        sum.workedDays,
        sum.morningCount + sum.eveningCount + sum.nightShiftCount,
      );
      // Fiili + İzin/Dinlenme + Yıllık İzin + Rapor == Dönem Toplam Günü
      expect(
        sum.workedDays + sum.offCount + sum.annualLeaveUsed + sum.sickDays,
        sum.totalDaysInPeriod,
      );
      // Glance özeti ile Summary birebir aynı olmalı (asla 21G vs 22G çelişkisi yok!)
      expect(glance.morningCount, sum.morningCount);
      expect(glance.eveningCount, sum.eveningCount);
      expect(glance.nightCount, sum.nightShiftCount);
      expect(glance.offCount, sum.totalLeaveAndOffDays);
    }

    // 2. 20 SEKTÖR + AKILLI MESLEK EŞLEŞTİRME
    expect(OccupationType.values.length, 20);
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

    ctrl.applyOccupationPreset(OccupationType.publicWorker4D);
    ctrl.updateSettings(
      ctrl.settings.copyWith(
        fullName: 'Şükran Çelik Öğretmen',
        department: 'İnsan Kaynakları & Üretim',
        employeeId: 'KS-2027-01',
        workMode: WorkMode.shiftWorker,
        baseNetSalary: 48000,
        payCutoffDay: 15,
      ),
      protectHistoryOnRaise: false,
    );

    // 3. GERÇEK 2 SEKMELİ MICROSOFT EXCEL (.XLSX) DOĞRULAMASI
    final xlsxBytes = XlsxExporter.buildMonthlyPuantajXlsx(
      year: ctrl.selectedYear,
      month: ctrl.selectedMonth,
      settings: ctrl.settings,
      summary: ctrl.currentSummary,
      entries: ctrl.entries,
      remoteHolidays: ctrl.remoteHolidays,
      isCleanExport: true,
    );
    // ZIP magic bytes: 'P', 'K'
    expect(xlsxBytes[0], 0x50);
    expect(xlsxBytes[1], 0x4B);
    final decodedZip = ZipDecoder().decodeBytes(xlsxBytes);
    final fileNames = decodedZip.files.map((f) => f.name).toSet();
    expect(fileNames, contains('xl/workbook.xml'));
    expect(fileNames, contains('xl/worksheets/sheet1.xml'));
    expect(fileNames, contains('xl/worksheets/sheet2.xml'));
    final workbookXml = utf8.decode(
      decodedZip.findFile('xl/workbook.xml')!.content as List<int>,
    );
    expect(workbookXml, contains('1-Bordro Özeti'));
    expect(workbookXml, contains('2-Günlük Puantaj'));
    final sheet1Xml = utf8.decode(
      decodedZip.findFile('xl/worksheets/sheet1.xml')!.content as List<int>,
    );
    expect(sheet1Xml, contains('Şükran Çelik Öğretmen'));
    expect(sheet1Xml, contains('SUM('));
    final sheet2Xml = utf8.decode(
      decodedZip.findFile('xl/worksheets/sheet2.xml')!.content as List<int>,
    );
    expect(sheet2Xml, contains('TOPLAM'));
    expect(sheet2Xml, contains('SUM('));

    // PRO 12 Aylık Yıllık Toplu Özet (.xlsx) doğrulaması
    final annualSummaries = ctrl.calculateAnnualSummaries(2027);
    expect(annualSummaries.length, 12);
    final annualXlsx = XlsxExporter.buildAnnual12MonthXlsx(
      year: 2027,
      settings: ctrl.settings,
      annualSummaries: annualSummaries,
    );
    expect(annualXlsx[0], 0x50);
    expect(annualXlsx[1], 0x4B);

    // 4. ÇOKLU PERSONEL OCR + 1..31 TAM GÜN & BELİRSİZ GÜN İŞARETİ
    const multiPersonOcr =
        'Ahmet Yılmaz | 07-15 | 15-23 | 23-07 | HT | R | FM+3\n'
        'Ayşe Kaya | 08-18 | Nöbet | İzin | Yİ | G+2';
    final rows = ctrl.extractRosterRowsFromOcrText(multiPersonOcr);
    expect(rows.length, 2);
    expect(rows.first.name, contains('Ahmet'));
    final parsed = ctrl.parseScheduleFromOcrText(
      '01.01 07-15 FM+2\n02.01 15-23\n03.01 23-07\n04.01 HT\n05.01 R\n06.01 Yİ',
      year: 2027,
      month: 1,
    );
    expect(parsed.length, 31);
    expect(parsed[0].shift, ShiftType.morning);
    expect(parsed[0].overtime, 2.0);
    expect(parsed[0].uncertain, isFalse);
    expect(parsed[10].uncertain, isTrue);

    // 5. AKILLI 5 YILDIZ REVIEW TETİKLEYİCİSİ (Sadece mutlu anlarda ve 1 kez!)
    expect(ctrl.shouldTriggerSmartReviewPrompt, isFalse);
    ctrl.markExportSucceeded();
    expect(ctrl.shouldTriggerSmartReviewPrompt, isTrue);
    ctrl.markReviewPromptShown();
    expect(ctrl.shouldTriggerSmartReviewPrompt, isFalse);

    // 6. JSON SAHTE PRO HİLE KORUMASI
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

    // 2027 kıdem, yemek, gram altın ve EN dil kontrolü
    expect(PayrollEngine2027.severanceCeiling2027, 79500.0);
    expect(LiveMarketSnapshot.fallback().gramGoldTry, greaterThan(5800.0));
    ctrl.toggleLanguage();
    expect(
      SmartAdvisorService.generateInsights(
        year: 2027,
        month: 7,
        settings: ctrl.settings,
        summary: ctrl.currentSummary,
        market: ctrl.market,
        annualOvertime: ctrl.currentYearTotalOvertime,
      ),
      isNotEmpty,
    );
  });

  testWidgets(
      'Onboarding Maaş->Yevmiye geçiş koruması (70.000 -> 2.692), 3B Kart senkronu ve Dikey Kurumsal PNG/PDF/Excel akışı çalışır',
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
    await tester.pump(const Duration(milliseconds: 400));

    // Onboarding aç -> Adım 2'ye geç -> 70000 yaz -> Yevmiye/Saatlik'e tıkla -> otomatik ÷26 dönüşmeli!
    final ctx = tester.element(find.byType(Scaffold).first);
    showQuickOnboardingSheet(ctx, controller, isFirstLaunch: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Devam Et'));
    await tester.tap(find.text('Devam Et'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField).last, '70000');
    await tester.pump();
    await tester.tap(find.text('Yevmiye / Saatlik'));
    await tester.pump();

    // 70000 / 26 = 2692 otomatik dönüşümü ve bildirim bandı görünmeli (asla 1.820.000 değil!)
    expect(find.textContaining('2692'), findsWidgets);

    await tester.ensureVisible(find.text('Özeti Gör'));
    await tester.tap(find.text('Özeti Gör'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Kendi Bordromu Başlat'));
    await tester.tap(find.text('Kendi Bordromu Başlat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // 3B Kart ve Summary anında senkronize olmalı (0 TL değil, 1.820.000 TL hiç değil!)
    expect(controller.settings.workMode, WorkMode.dailyWage);
    expect(controller.settings.dailyWage, 2692.0);
    expect(controller.currentSummary.baseEarnings, greaterThan(45000.0));
    expect(controller.currentSummary.baseEarnings, lessThan(80000.0));
    // Üst AppBar temiz ("KUZEY STUDIO" rozeti yok) + kısa Hızlı İşlemler butonları
    expect(find.text('Mesai & Maaş'), findsOneWidget);
    expect(find.text('KUZEY STUDIO'), findsNothing);
    expect(find.text('+2s Mesai'), findsOneWidget);
    expect(find.text('Foto Tara'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Ekstre sekmesinde Dikey Kurumsal PNG (Fazla Mesai + Paylaş + Kaydet (PNG) + Belge Kimliği) görünmeli
    await tester.tap(find.text('Ekstre').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.scrollUntilVisible(
      find.text('Fazla Mesai'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Fazla Mesai'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('HAKEDİŞLER'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('HAKEDİŞLER'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kaydet (PNG)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Paylaş'), findsOneWidget);
    expect(find.text('Kaydet (PNG)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Resmi A4 PDF'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Resmi A4 PDF'), findsOneWidget);
    expect(find.text('Excel (.xlsx)'), findsOneWidget);
    expect(find.textContaining('(Filigranlı)'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'DİKEY (360x800, 390x844) ve YATAY (800x360, 844x390) ekranlarda 5 sekme, 2 tema, Paywall, OCR, Onboarding ve Akıllı Review SIFIR taşma ile çalışır',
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
      const Size(360, 800),
      const Size(390, 844),
      const Size(800, 360),
      const Size(844, 390),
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

      final ctx = tester.element(find.byType(Scaffold).first);

      showProPaywallModal(
        ctx,
        controller,
        contextTitle: '12 Aylık Yıllık Rapor (PRO)',
        contextBenefit: 'Tüm yılın bordrosunu tek tıkla PDF ve Excel çıkar.',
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

    // Ciddi 5 Yıldızlı Değerlendirme Çekmecesi testi (360x800 dar ekranda)
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpWidget(MesaiMaas2027App(controller: controller));
    await tester.pump();
    controller.markExportSucceeded();
    final reviewCtx = tester.element(find.byType(Scaffold).first);
    maybeShowSmartReviewSheet(reviewCtx, controller);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Hesaplama deneyiminizi puanlayın'), findsOneWidget);
    // 2 yıldız seçilince mağazaya gitmeden inline geri bildirim kutusu açılmalı
    await tester.tap(find.byKey(const ValueKey('review_star_2')));
    await tester.pump();
    expect(find.text('Neyi iyileştirelim?'), findsOneWidget);
    // 5 yıldız seçilince Google Play değerlendirme butonu aktif olmalı
    await tester.tap(find.byKey(const ValueKey('review_star_5')));
    await tester.pump();
    expect(find.text('Google Play\'de Değerlendir'), findsOneWidget);
    expect(tester.takeException(), isNull);
    Navigator.of(reviewCtx).pop();
    await tester.pump();
  });
}
