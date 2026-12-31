import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import '../models/work_models.dart';
import 'payroll_engine_2027.dart';

/// Gerçek Microsoft Excel (.xlsx / Office Open XML) üreticisi.
/// - 2 Ayrı Çalışma Sayfası: "1-Bordro Özeti" ve "2-Günlük Puantaj"
/// - Renkli/kalın başlık satırları, ₺ para birimi biçimi, kolon genişlikleri
/// - Dinamik Excel =SUM(...) TOPLAM satırları ve %100 UTF-8 Türkçe karakter desteği
class XlsxExporter {
  XlsxExporter._();

  static String _xmlEscape(String s) {
    return s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  static String _colLetter(int colIndexZeroBased) {
    int n = colIndexZeroBased;
    String res = '';
    while (n >= 0) {
      res = String.fromCharCode(65 + (n % 26)) + res;
      n = (n ~/ 26) - 1;
    }
    return res;
  }

  // Style indices in styles.xml:
  // 0: default text
  // 1: dark navy corporate title banner (bold white, #08203E)
  // 2: table header (bold white, #0B4F9F)
  // 3: section subheader (bold navy, #E2E8F0)
  // 4: regular currency (#,##0.00 "₺")
  // 5: bold highlight currency (emerald #059669, light green bg #ECFDF5)
  // 6: bold highlight label (dark navy, light green bg #ECFDF5)
  // 7: zebra row text (#F8FAFC)
  // 8: zebra row currency (#F8FAFC, #,##0.00 "₺")
  // 9: total row label (bold white, #08203E)
  // 10: total row currency (bold white, #08203E, #,##0.00 "₺")
  // 11: total row number (bold white, #08203E, 0.0)
  // 12: subtle gray italic note

  static String _cellStr(int row1, int col0, String value, {int style = 0}) {
    final ref = '${_colLetter(col0)}$row1';
    return '<c r="$ref" t="inlineStr" s="$style"><is><t>${_xmlEscape(value)}</t></is></c>';
  }

  static String _cellNum(int row1, int col0, double value, {int style = 4}) {
    final ref = '${_colLetter(col0)}$row1';
    final clean = (value.isNaN || value.isInfinite) ? 0.0 : value;
    return '<c r="$ref" s="$style"><v>${clean.toStringAsFixed(2)}</v></c>';
  }

  static String _cellFormula(
    int row1,
    int col0,
    String formula,
    double cachedValue, {
    int style = 10,
  }) {
    final ref = '${_colLetter(col0)}$row1';
    final clean = (cachedValue.isNaN || cachedValue.isInfinite) ? 0.0 : cachedValue;
    return '<c r="$ref" s="$style"><f>${_xmlEscape(formula)}</f><v>${clean.toStringAsFixed(2)}</v></c>';
  }

  static Uint8List buildMonthlyPuantajXlsx({
    required int year,
    required int month,
    required UserSettings settings,
    required MonthlySummary summary,
    required Map<String, DayWorkEntry> entries,
    required Map<String, PublicHolidayInfo> remoteHolidays,
    required bool isCleanExport,
  }) {
    final monthName = PayrollEngine2027.turkishMonths[(month - 1).clamp(0, 11)];
    final periodRange =
        '${PayrollEngine2027.formatTrDate(summary.periodStart)} – ${PayrollEngine2027.formatTrDate(summary.periodEnd)}';
    final createdDate = PayrollEngine2027.formatTrDate(DateTime.now());
    final docCode =
        'KS-$year${month.toString().padLeft(2, "0")}-${summary.workedDays}';
    final hourly = settings.workMode == WorkMode.dailyWage
        ? (settings.dailyWage / 7.5)
        : settings.hourlyNetRateForSalary(
            settings.effectiveBaseSalaryForMonth(year, month),
          );

    // ── SAYFA 1: 1-Bordro Özeti ──
    final s1Rows = <String>[];
    int r1 = 1;
    void addRow1(List<String> cells, {double height = 21}) {
      s1Rows.add('<row r="$r1" ht="$height" customHeight="1">${cells.join()}</row>');
      r1++;
    }

    addRow1([
      _cellStr(r1, 0, 'AYLIK PUANTAJ VE BORDRO ÖZETİ — $monthName $year', style: 1),
      _cellStr(r1, 1, '', style: 1),
      _cellStr(r1, 2, 'Belge No: $docCode', style: 1),
    ], height: 28);

    final formalName = (settings.fullName.trim().isEmpty ||
            settings.fullName.trim().toLowerCase() == 'çalışan profili')
        ? '__________________'
        : settings.fullName.trim();
    final formalWp = (settings.activeWorkplace.name.trim().isEmpty ||
            settings.activeWorkplace.name.trim().toLowerCase() == 'ana iş yerim')
        ? '__________________'
        : settings.activeWorkplace.name.trim();

    addRow1([
      _cellStr(r1, 0, 'Çalışan / Ad Soyad', style: 3),
      _cellStr(r1, 1, formalName, style: 0),
      _cellStr(r1, 2, 'Düzenleme: $createdDate', style: 0),
    ]);
    addRow1([
      _cellStr(r1, 0, 'Meslek / Sektör', style: 3),
      _cellStr(r1, 1, settings.effectiveOccupationLabel, style: 0),
      _cellStr(r1, 2, 'Dönem: $periodRange', style: 0),
    ]);
    addRow1([
      _cellStr(r1, 0, 'İş Yeri / Departman / Sicil', style: 3),
      _cellStr(
        r1,
        1,
        [
          formalWp,
          if (settings.department.trim().isNotEmpty) settings.department.trim(),
          if (settings.employeeId.trim().isNotEmpty)
            'Sicil: ${settings.employeeId.trim()}',
        ].join(' • '),
        style: 0,
      ),
      _cellStr(r1, 2, 'Model: ${settings.workMode.title}', style: 0),
    ]);
    r1++; // boş satır

    // KPI Özet Şeridi
    addRow1([
      _cellStr(r1, 0, 'DÖNEM PUANTAJ ÖZETİ', style: 2),
      _cellStr(r1, 1, 'GÜN / SAAT', style: 2),
      _cellStr(r1, 2, 'DAĞILIM NOTU', style: 2),
    ], height: 23);
    addRow1([
      _cellStr(r1, 0, 'Fiili Çalışma Günü', style: 0),
      _cellStr(r1, 1, '${summary.workedDays} Gün', style: 0),
      _cellStr(
        r1,
        2,
        'Gündüz: ${summary.morningCount} • Akşam: ${summary.eveningCount} • Gece/Nöbet: ${summary.nightShiftCount}',
        style: 0,
      ),
    ]);
    addRow1([
      _cellStr(r1, 0, 'İzin / Dinlenme / Rapor', style: 7),
      _cellStr(r1, 1, '${summary.totalLeaveAndOffDays} Gün', style: 7),
      _cellStr(
        r1,
        2,
        'Hafta Tatili/İzin: ${summary.offCount} • Yıllık İzin: ${summary.annualLeaveUsed} • Rapor: ${summary.sickDays}',
        style: 7,
      ),
    ]);
    addRow1([
      _cellStr(r1, 0, 'Toplam Fazla Çalışma (Net)', style: 0),
      _cellStr(r1, 1, '${summary.overtimeHours.toStringAsFixed(1)} Saat', style: 0),
      _cellStr(
        r1,
        2,
        summary.breakDeductedHours > 0
            ? '4857 m.68 Mola Düşümü: -${summary.breakDeductedHours.toStringAsFixed(1)} saat'
            : 'Saatlik Baz: ${hourly.toStringAsFixed(2)} ₺/s',
        style: 0,
      ),
    ]);
    r1++; // boş satır

    // HAKEDİŞLER
    addRow1([
      _cellStr(r1, 0, 'HAKEDİŞ KALEMLERİ', style: 2),
      _cellStr(r1, 1, 'TUTAR (₺)', style: 2),
      _cellStr(r1, 2, 'AÇIKLAMA', style: 2),
    ], height: 23);
    final earnStartRow = r1;
    addRow1([
      _cellStr(r1, 0, 'Ana Maaş / Baz Hakediş', style: 0),
      _cellNum(r1, 1, summary.baseEarnings, style: 4),
      _cellStr(
        r1,
        2,
        settings.workMode == WorkMode.dailyWage
            ? '${summary.workedDays} Fiili Gün × ${settings.dailyWage.toStringAsFixed(0)} ₺'
            : 'Dönemlik sözleşme baz ücreti',
        style: 0,
      ),
    ]);
    addRow1([
      _cellStr(r1, 0, 'Fazla Çalışma Ücreti', style: 7),
      _cellNum(r1, 1, summary.overtimePay, style: 8),
      _cellStr(r1, 2, '+${summary.overtimeHours.toStringAsFixed(1)} saat fazla mesai', style: 7),
    ]);
    addRow1([
      _cellStr(r1, 0, 'Resmi Tatil (4857 UBGT) & Gece Farkı', style: 0),
      _cellNum(r1, 1, summary.holidayExtraPay + summary.nightShiftBonusPay, style: 4),
      _cellStr(
        r1,
        2,
        'UBGT: ${summary.holidayExtraPay.toStringAsFixed(0)} ₺ • Gece: ${summary.nightShiftBonusPay.toStringAsFixed(0)} ₺',
        style: 0,
      ),
    ]);
    addRow1([
      _cellStr(r1, 0, 'Primler, Yol, Yemek & Özel Eklemeler', style: 7),
      _cellNum(r1, 1, summary.totalBonuses + summary.allowances, style: 8),
      _cellStr(r1, 2, 'Yan haklar ve dönem içi ek primler', style: 7),
    ]);
    final earnEndRow = r1 - 1;
    final grossEarnedTotal =
        summary.baseEarnings + summary.totalExtraEarnings + summary.allowances;
    addRow1([
      _cellStr(r1, 0, 'TOPLAM HAKEDİŞ (KESİNTİ ÖNCESİ)', style: 3),
      _cellFormula(r1, 1, 'SUM(B$earnStartRow:B$earnEndRow)', grossEarnedTotal, style: 4),
      _cellStr(r1, 2, 'Dinamik Excel =SUM(...) formülü', style: 3),
    ]);
    final earnedSumRow = r1 - 1;
    r1++;

    // KESİNTİLER & YASAL VERGİ ÖZETİ
    addRow1([
      _cellStr(r1, 0, 'KESİNTİLER & 2027 YASAL VERGİ ÖZETİ', style: 2),
      _cellStr(r1, 1, 'TUTAR (₺)', style: 2),
      _cellStr(r1, 2, 'MEVZUAT BİLGİSİ', style: 2),
    ], height: 23);
    addRow1([
      _cellStr(r1, 0, 'Tahmini Aylık Brüt Ücret', style: 0),
      _cellNum(r1, 1, summary.estimatedGross, style: 4),
      _cellStr(r1, 2, '2027 Gelir Vergisi Dilimi: %${summary.taxBracketPercent}', style: 0),
    ]);
    addRow1([
      _cellStr(r1, 0, 'SGK İşçi Payı (%14) + İşsizlik (%1)', style: 7),
      _cellNum(r1, 1, summary.sgkWorkerDeduction + summary.unemploymentDeduction, style: 8),
      _cellStr(
        r1,
        2,
        'SGK: ${summary.sgkWorkerDeduction.toStringAsFixed(0)} ₺ • İşsizlik: ${summary.unemploymentDeduction.toStringAsFixed(0)} ₺',
        style: 7,
      ),
    ]);
    addRow1([
      _cellStr(r1, 0, 'Gelir Vergisi (İstisna Sonrası) + Damga', style: 0),
      _cellNum(
        r1,
        1,
        summary.incomeTaxAfterExemption + summary.stampTaxAfterExemption,
        style: 4,
      ),
      _cellStr(
        r1,
        2,
        'GV (%${summary.taxBracketPercent}): ${summary.incomeTaxAfterExemption.toStringAsFixed(0)} ₺ • Damga: ${summary.stampTaxAfterExemption.toStringAsFixed(0)} ₺',
        style: 0,
      ),
    ]);
    final dedRow = r1;
    addRow1([
      _cellStr(r1, 0, 'Dönem Kesintileri (Avans / BES / Özel)', style: 7),
      _cellNum(r1, 1, summary.deductions, style: 8),
      _cellStr(
        r1,
        2,
        'BES %3: ${summary.besDeductionAmount.toStringAsFixed(0)} ₺ • Diğer: ${(summary.deductions - summary.besDeductionAmount).toStringAsFixed(0)} ₺',
        style: 7,
      ),
    ]);
    r1++;

    // NET ÖDENECEK TOPLAM HAKEDİŞ
    addRow1([
      _cellStr(r1, 0, 'NET ÖDENECEK TOPLAM HAKEDİŞ', style: 6),
      _cellFormula(r1, 1, 'B$earnedSumRow-B$dedRow', summary.netTakeHome, style: 5),
      _cellStr(r1, 2, 'Tek kaynaklı 4857 & 2027 mevzuat hesabı', style: 6),
    ], height: 27);
    r1++;

    addRow1([
      _cellStr(
        r1,
        0,
        isCleanExport
            ? 'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesine göre farklılık gösterebilir.'
            : 'Mesai & Maaş 2027 ile oluşturuldu • Bilgilendirme amaçlı tahmini hesaptır.',
        style: 12,
      ),
    ]);

    final sheet1Xml = _buildWorksheetXml(
      rows: s1Rows,
      colWidths: [38, 22, 48],
      mergeRefs: ['A1:B1'],
    );

    // ── SAYFA 2: 2-Günlük Puantaj (Dönemin ilk gününden son gününe eksiksiz) ──
    final s2Rows = <String>[];
    int r2 = 1;
    void addRow2(List<String> cells, {double height = 20}) {
      s2Rows.add('<row r="$r2" ht="$height" customHeight="1">${cells.join()}</row>');
      r2++;
    }

    addRow2([
      _cellStr(r2, 0, 'GÜNLÜK PUANTAJ CETVELİ ($periodRange)', style: 1),
      for (int c = 1; c < 9; c++) _cellStr(r2, c, '', style: 1),
    ], height: 26);

    addRow2([
      _cellStr(r2, 0, 'Tarih', style: 2),
      _cellStr(r2, 1, 'Gün', style: 2),
      _cellStr(r2, 2, 'Vardiya', style: 2),
      _cellStr(r2, 3, 'Normal Saat', style: 2),
      _cellStr(r2, 4, 'Fazla Mesai (s)', style: 2),
      _cellStr(r2, 5, 'Katsayı', style: 2),
      _cellStr(r2, 6, 'Mesai Tutarı (₺)', style: 2),
      _cellStr(r2, 7, 'Prim (₺)', style: 2),
      _cellStr(r2, 8, 'Açıklama / Not', style: 2),
    ], height: 23);

    final dataStartRow = r2;
    double totalNormalHours = 0;
    double totalOtHours = 0;
    double totalOtPay = 0;
    double totalBonus = 0;

    DateTime cursor = summary.periodStart;
    int idx = 0;
    while (!cursor.isAfter(summary.periodEnd)) {
      final key = PayrollEngine2027.formatDateKey(cursor);
      final e = entries[key];
      final effShift = PayrollEngine2027.resolveEffectiveShift(
        cursor,
        e,
        settings.workMode,
        remoteHolidays: remoteHolidays,
      );
      final holiday = PayrollEngine2027.getHoliday(cursor, remoteHolidays);
      final isPublicHolidayOff = effShift == ShiftType.off &&
          holiday != null &&
          !holiday.isHalfDay &&
          (e == null || e.shift == ShiftType.none);
      final shiftDisplayLabel =
          isPublicHolidayOff ? 'Resmi Tatil' : effShift.label;
      final isZebra = idx.isOdd;
      final txtStyle = isZebra ? 7 : 0;
      final curStyle = isZebra ? 8 : 4;

      final normalHours = effShift.isWorkingDay
          ? (effShift == ShiftType.watch24 ? 24.0 : 7.5)
          : 0.0;
      final otRaw = e?.overtimeHours ?? 0.0;
      final mult = e?.multiplier ?? settings.weekdayMultiplier;
      final otPay = otRaw * hourly * mult;
      final bonus = e?.bonusAmount ?? 0.0;
      final noteParts = <String>[
        if (holiday != null) holiday.name,
        if (e != null && e.note.trim().isNotEmpty) e.note.trim(),
      ];

      totalNormalHours += normalHours;
      totalOtHours += otRaw;
      totalOtPay += otPay;
      totalBonus += bonus;

      addRow2([
        _cellStr(r2, 0, PayrollEngine2027.formatTrDate(cursor), style: txtStyle),
        _cellStr(
          r2,
          1,
          PayrollEngine2027.turkishWeekdaysShort[cursor.weekday - 1],
          style: txtStyle,
        ),
        _cellStr(r2, 2, shiftDisplayLabel, style: txtStyle),
        _cellNum(r2, 3, normalHours, style: txtStyle),
        _cellNum(r2, 4, otRaw, style: txtStyle),
        _cellStr(r2, 5, otRaw > 0 ? '${mult}x' : '-', style: txtStyle),
        _cellNum(r2, 6, otPay, style: curStyle),
        _cellNum(r2, 7, bonus, style: curStyle),
        _cellStr(
          r2,
          8,
          noteParts.isEmpty ? '-' : noteParts.join(' • '),
          style: txtStyle,
        ),
      ]);

      cursor = cursor.add(const Duration(days: 1));
      idx++;
    }
    final dataEndRow = r2 - 1;

    // DİNAMİK TOPLAM SATIRI
    addRow2([
      _cellStr(r2, 0, 'TOPLAM (${summary.workedDays} Fiili Gün)', style: 9),
      _cellStr(r2, 1, '${summary.totalDaysInPeriod}G', style: 9),
      _cellStr(r2, 2, 'İzin: ${summary.totalLeaveAndOffDays}G', style: 9),
      _cellFormula(r2, 3, 'SUM(D$dataStartRow:D$dataEndRow)', totalNormalHours, style: 11),
      _cellFormula(r2, 4, 'SUM(E$dataStartRow:E$dataEndRow)', totalOtHours, style: 11),
      _cellStr(r2, 5, '-', style: 9),
      _cellFormula(r2, 6, 'SUM(G$dataStartRow:G$dataEndRow)', totalOtPay, style: 10),
      _cellFormula(r2, 7, 'SUM(H$dataStartRow:H$dataEndRow)', totalBonus, style: 10),
      _cellStr(r2, 8, isCleanExport ? 'Kurumsal PRO Çıktı' : 'Mesai & Maaş 2027', style: 9),
    ], height: 25);

    final sheet2Xml = _buildWorksheetXml(
      rows: s2Rows,
      colWidths: [14, 8, 16, 13, 15, 10, 18, 14, 34],
      mergeRefs: ['A1:I1'],
    );

    return _packageWorkbook(
      sheets: [
        (name: '1-Bordro Özeti', xml: sheet1Xml),
        (name: '2-Günlük Puantaj', xml: sheet2Xml),
      ],
    );
  }

  /// PRO: 12 Aylık Yıllık Toplu Özet Excel (.xlsx) Raporu
  static Uint8List buildAnnual12MonthXlsx({
    required int year,
    required UserSettings settings,
    required List<({int month, String monthName, MonthlySummary summary})>
        annualSummaries,
  }) {
    final rows = <String>[];
    int r = 1;
    void addRow(List<String> cells, {double height = 21}) {
      rows.add('<row r="$r" ht="$height" customHeight="1">${cells.join()}</row>');
      r++;
    }

    addRow([
      _cellStr(
        r,
        0,
        settings.fullName.trim().isEmpty
            ? '$year YILLIK TOPLU BORDRO & PUANTAJ RAPORU'
            : '$year YILLIK TOPLU BORDRO & PUANTAJ RAPORU — ${settings.fullName.trim()}',
        style: 1,
      ),
      for (int c = 1; c < 9; c++) _cellStr(r, c, '', style: 1),
    ], height: 28);

    addRow([
      _cellStr(r, 0, 'Ay', style: 2),
      _cellStr(r, 1, 'Fiili Gün', style: 2),
      _cellStr(r, 2, 'Mesai (s)', style: 2),
      _cellStr(r, 3, 'Ana Maaş (₺)', style: 2),
      _cellStr(r, 4, 'Mesai & Ek (₺)', style: 2),
      _cellStr(r, 5, 'Yan Hak (₺)', style: 2),
      _cellStr(r, 6, 'Kesinti (₺)', style: 2),
      _cellStr(r, 7, 'Vergi Dilimi', style: 2),
      _cellStr(r, 8, 'Net Hakediş (₺)', style: 2),
    ], height: 23);

    final startRow = r;
    double sumDays = 0, sumOt = 0, sumBase = 0, sumExtra = 0, sumAllow = 0, sumDed = 0, sumNet = 0;

    for (int i = 0; i < annualSummaries.length; i++) {
      final item = annualSummaries[i];
      final s = item.summary;
      final z = i.isOdd;
      final ts = z ? 7 : 0;
      final cs = z ? 8 : 4;
      sumDays += s.workedDays;
      sumOt += s.overtimeHours;
      sumBase += s.baseEarnings;
      sumExtra += s.totalExtraEarnings;
      sumAllow += s.allowances;
      sumDed += s.deductions;
      sumNet += s.netTakeHome;

      addRow([
        _cellStr(r, 0, '${item.monthName} $year', style: ts),
        _cellNum(r, 1, s.workedDays.toDouble(), style: ts),
        _cellNum(r, 2, s.overtimeHours, style: ts),
        _cellNum(r, 3, s.baseEarnings, style: cs),
        _cellNum(r, 4, s.totalExtraEarnings, style: cs),
        _cellNum(r, 5, s.allowances, style: cs),
        _cellNum(r, 6, s.deductions, style: cs),
        _cellStr(r, 7, '%${s.taxBracketPercent}', style: ts),
        _cellNum(r, 8, s.netTakeHome, style: cs),
      ]);
    }
    final endRow = r - 1;

    addRow([
      _cellStr(r, 0, '$year TOPLAM', style: 9),
      _cellFormula(r, 1, 'SUM(B$startRow:B$endRow)', sumDays, style: 11),
      _cellFormula(r, 2, 'SUM(C$startRow:C$endRow)', sumOt, style: 11),
      _cellFormula(r, 3, 'SUM(D$startRow:D$endRow)', sumBase, style: 10),
      _cellFormula(r, 4, 'SUM(E$startRow:E$endRow)', sumExtra, style: 10),
      _cellFormula(r, 5, 'SUM(F$startRow:F$endRow)', sumAllow, style: 10),
      _cellFormula(r, 6, 'SUM(G$startRow:G$endRow)', sumDed, style: 10),
      _cellStr(r, 7, '2027', style: 9),
      _cellFormula(r, 8, 'SUM(I$startRow:I$endRow)', sumNet, style: 10),
    ], height: 26);

    final xml = _buildWorksheetXml(
      rows: rows,
      colWidths: [16, 11, 12, 16, 16, 15, 15, 13, 18],
      mergeRefs: ['A1:I1'],
    );
    return _packageWorkbook(
      sheets: [(name: '$year Yıllık Özet', xml: xml)],
    );
  }

  static String _buildWorksheetXml({
    required List<String> rows,
    required List<double> colWidths,
    List<String> mergeRefs = const [],
  }) {
    final colsBuf = StringBuffer('<cols>');
    for (int i = 0; i < colWidths.length; i++) {
      final idx = i + 1;
      colsBuf.write(
        '<col min="$idx" max="$idx" width="${colWidths[i].toStringAsFixed(1)}" customWidth="1"/>',
      );
    }
    colsBuf.write('</cols>');

    final mergesXml = mergeRefs.isEmpty
        ? ''
        : '<mergeCells count="${mergeRefs.length}">${mergeRefs.map((m) => '<mergeCell ref="$m"/>').join()}</mergeCells>';

    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '${colsBuf.toString()}'
        '<sheetData>${rows.join()}</sheetData>'
        '$mergesXml'
        '</worksheet>';
  }

  static Uint8List _packageWorkbook({
    required List<({String name, String xml})> sheets,
  }) {
    final archive = Archive();

    void addUtf8File(String path, String content) {
      final data = utf8.encode(content);
      archive.addFile(ArchiveFile(path, data.length, data));
    }

    final sheetOverrides = StringBuffer();
    final workbookSheets = StringBuffer();
    final workbookRels = StringBuffer();
    for (int i = 0; i < sheets.length; i++) {
      final id = i + 1;
      sheetOverrides.write(
        '<Override PartName="/xl/worksheets/sheet$id.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
      );
      workbookSheets.write(
        '<sheet name="${_xmlEscape(sheets[i].name)}" sheetId="$id" r:id="rId$id"/>',
      );
      workbookRels.write(
        '<Relationship Id="rId$id" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$id.xml"/>',
      );
      addUtf8File('xl/worksheets/sheet$id.xml', sheets[i].xml);
    }
    final styleRelId = sheets.length + 1;

    addUtf8File(
      '[Content_Types].xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
          '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
          '<Default Extension="xml" ContentType="application/xml"/>'
          '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
          '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
          '${sheetOverrides.toString()}'
          '</Types>',
    );

    addUtf8File(
      '_rels/.rels',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
          '</Relationships>',
    );

    addUtf8File(
      'xl/workbook.xml',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
          'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
          '<sheets>${workbookSheets.toString()}</sheets>'
          '</workbook>',
    );

    addUtf8File(
      'xl/_rels/workbook.xml.rels',
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
          '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '${workbookRels.toString()}'
          '<Relationship Id="rId$styleRelId" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
          '</Relationships>',
    );

    addUtf8File('xl/styles.xml', _stylesXml);

    final encoded = ZipEncoder().encode(archive);
    return Uint8List.fromList(encoded);
  }

  static const String _stylesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<numFmts count="2">'
      '<numFmt numFmtId="164" formatCode="#,##0.00 &quot;₺&quot;"/>'
      '<numFmt numFmtId="165" formatCode="0.0"/>'
      '</numFmts>'
      '<fonts count="6">'
      '<font><sz val="10"/><color rgb="FF0F172A"/><name val="Calibri"/></font>'
      '<font><b/><sz val="12"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>'
      '<font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>'
      '<font><b/><sz val="10"/><color rgb="FF08203E"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><color rgb="FF059669"/><name val="Calibri"/></font>'
      '<font><i/><sz val="9"/><color rgb="FF64748B"/><name val="Calibri"/></font>'
      '</fonts>'
      '<fills count="6">'
      '<fill><patternFill patternType="none"/></fill>'
      '<fill><patternFill patternType="gray125"/></fill>'
      '<fill><patternFill patternType="solid"><fgColor rgb="FF08203E"/></patternFill></fill>'
      '<fill><patternFill patternType="solid"><fgColor rgb="FF0B4F9F"/></patternFill></fill>'
      '<fill><patternFill patternType="solid"><fgColor rgb="FFE2E8F0"/></patternFill></fill>'
      '<fill><patternFill patternType="solid"><fgColor rgb="FFECFDF5"/></patternFill></fill>'
      '</fills>'
      '<borders count="2">'
      '<border><left/><right/><top/><bottom/><diagonal/></border>'
      '<border>'
      '<left style="thin"><color rgb="FFCBD5E1"/></left>'
      '<right style="thin"><color rgb="FFCBD5E1"/></right>'
      '<top style="thin"><color rgb="FFCBD5E1"/></top>'
      '<bottom style="thin"><color rgb="FFCBD5E1"/></bottom>'
      '<diagonal/>'
      '</border>'
      '</borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="13">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="1" applyBorder="1"/>'
      '<xf numFmtId="0" fontId="1" fillId="2" borderId="0" applyFont="1" applyFill="1"/>'
      '<xf numFmtId="0" fontId="2" fillId="3" borderId="1" applyFont="1" applyFill="1" applyBorder="1"/>'
      '<xf numFmtId="0" fontId="3" fillId="4" borderId="1" applyFont="1" applyFill="1" applyBorder="1"/>'
      '<xf numFmtId="164" fontId="0" fillId="0" borderId="1" applyNumberFormat="1" applyBorder="1"/>'
      '<xf numFmtId="164" fontId="4" fillId="5" borderId="1" applyFont="1" applyFill="1" applyNumberFormat="1" applyBorder="1"/>'
      '<xf numFmtId="0" fontId="3" fillId="5" borderId="1" applyFont="1" applyFill="1" applyBorder="1"/>'
      '<xf numFmtId="0" fontId="0" fillId="4" borderId="1" applyFill="1" applyBorder="1"/>'
      '<xf numFmtId="164" fontId="0" fillId="4" borderId="1" applyFill="1" applyNumberFormat="1" applyBorder="1"/>'
      '<xf numFmtId="0" fontId="2" fillId="2" borderId="1" applyFont="1" applyFill="1" applyBorder="1"/>'
      '<xf numFmtId="164" fontId="2" fillId="2" borderId="1" applyFont="1" applyFill="1" applyNumberFormat="1" applyBorder="1"/>'
      '<xf numFmtId="165" fontId="2" fillId="2" borderId="1" applyFont="1" applyFill="1" applyNumberFormat="1" applyBorder="1"/>'
      '<xf numFmtId="0" fontId="5" fillId="0" borderId="0" applyFont="1"/>'
      '</cellXfs>'
      '</styleSheet>';
}
