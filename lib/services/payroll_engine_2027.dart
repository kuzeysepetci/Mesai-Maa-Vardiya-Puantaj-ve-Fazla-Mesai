import '../config/legislation_2027_config.dart';
import '../models/work_models.dart';

class PublicHolidayInfo {
  final String dateKey;
  final String name;
  final bool isHalfDay;

  const PublicHolidayInfo({
    required this.dateKey,
    required this.name,
    this.isHalfDay = false,
  });
}

class BridgeHolidayOpportunity {
  final String title;
  final String dateRange;
  final double annualLeaveNeededDays;
  final int totalVacationDays;
  final String tip;

  const BridgeHolidayOpportunity({
    required this.title,
    required this.dateRange,
    required this.annualLeaveNeededDays,
    required this.totalVacationDays,
    required this.tip,
  });
}

class PayslipAuditResult {
  final double expectedNet;
  final double bankDepositedNet;
  final double rawDifference; // pozitifse eksik yatmış
  final double estimatedTaxBracketDrop;
  final double unexplainedShortfall;
  final double missingOvertimeHoursEquivalent;
  final String verdictTitle;
  final String verdictDetail;
  final String hrObjectionDraft;
  final bool hasUnderpayment;

  const PayslipAuditResult({
    required this.expectedNet,
    required this.bankDepositedNet,
    required this.rawDifference,
    required this.estimatedTaxBracketDrop,
    required this.unexplainedShortfall,
    required this.missingOvertimeHoursEquivalent,
    required this.verdictTitle,
    required this.verdictDetail,
    required this.hrObjectionDraft,
    required this.hasUnderpayment,
  });
}

class MonthlySummary {
  final DateTime periodStart;
  final DateTime periodEnd;
  final double baseEarnings;
  final double overtimeHours;
  final double breakDeductedHours;
  final double overtimePay;
  final double holidayExtraPay;
  final double nightShiftBonusPay;
  final double totalBonuses;
  final double allowances;
  final double deductions;
  final double customAdditionsTotal;
  final double customDeductionsTotal;
  final double besDeductionAmount;
  final double unpaidLeaveDeductionAmount;
  final bool usesHistoricalSalaryLock;
  final int totalDaysInPeriod;
  final int workedDays;
  final int morningCount;
  final int eveningCount;
  final int nightShiftCount;
  final int offCount;
  final int annualLeaveUsed;
  final int sickDays;
  final int publicHolidayOffCount;
  final int publicHolidayWorkedCount;
  // Tek Merkezi Vergi & Yasal Kesinti Özeti (3B Kart, Bordro, Ekstre, PNG, PDF, Excel %100 ortak)
  final double estimatedGross;
  final double sgkWorkerDeduction;
  final double unemploymentDeduction;
  final double incomeTaxAfterExemption;
  final double stampTaxAfterExemption;
  final int taxBracketPercent;

  const MonthlySummary({
    required this.periodStart,
    required this.periodEnd,
    required this.baseEarnings,
    required this.overtimeHours,
    this.breakDeductedHours = 0.0,
    required this.overtimePay,
    required this.holidayExtraPay,
    required this.nightShiftBonusPay,
    required this.totalBonuses,
    required this.allowances,
    required this.deductions,
    this.customAdditionsTotal = 0.0,
    this.customDeductionsTotal = 0.0,
    this.besDeductionAmount = 0.0,
    this.unpaidLeaveDeductionAmount = 0.0,
    this.usesHistoricalSalaryLock = false,
    this.totalDaysInPeriod = 30,
    required this.workedDays,
    this.morningCount = 0,
    this.eveningCount = 0,
    required this.nightShiftCount,
    this.offCount = 0,
    required this.annualLeaveUsed,
    required this.sickDays,
    this.publicHolidayOffCount = 0,
    this.publicHolidayWorkedCount = 0,
    this.estimatedGross = 0.0,
    this.sgkWorkerDeduction = 0.0,
    this.unemploymentDeduction = 0.0,
    this.incomeTaxAfterExemption = 0.0,
    this.stampTaxAfterExemption = 0.0,
    this.taxBracketPercent = 15,
  });

  double get totalExtraEarnings =>
      overtimePay + holidayExtraPay + nightShiftBonusPay + totalBonuses;

  double get netTakeHome =>
      baseEarnings + totalExtraEarnings + allowances - deductions;

  double get freeTimeEquivalentHours => overtimeHours * 1.5;

  int get totalLeaveAndOffDays => offCount + annualLeaveUsed + sickDays;
}

class TaxMonthProjection {
  final int month;
  final String monthName;
  final double grossSalary;
  final double cumulativeTaxBase;
  final int bracketPercent;
  final bool isTransitionMonth;
  final double incomeTaxAfterExemption;
  final double netTakeHome;

  const TaxMonthProjection({
    required this.month,
    required this.monthName,
    required this.grossSalary,
    required this.cumulativeTaxBase,
    required this.bracketPercent,
    this.isTransitionMonth = false,
    required this.incomeTaxAfterExemption,
    required this.netTakeHome,
  });
}

class PayrollEngine2027 {
  // Merkezi 2027 Mevzuat Sabitleri (Legislation2027Config tek kaynağından okunur)
  static const double minWageGross2027 =
      Legislation2027Config.minWageGross2027;
  static const double minWageNet2027 = Legislation2027Config.minWageNet2027;
  static const double minWageDailyGross2027 =
      Legislation2027Config.minWageDailyGross2027;
  static const double minWageHourlyGross2027 =
      Legislation2027Config.minWageHourlyGross2027;
  static const double legalAnnualOvertimeLimit =
      Legislation2027Config.legalAnnualOvertimeLimit;
  static const double severanceCeiling2027 =
      Legislation2027Config.severanceCeiling2027;
  static const double sgkCeilingMonthly2027 =
      Legislation2027Config.sgkCeilingMonthly2027;
  static const double maxWorkerPremiumMonthly2027 =
      Legislation2027Config.maxWorkerPremiumMonthly2027;
  static const double dailyMealTaxExemption2027 =
      Legislation2027Config.dailyMealTaxExemption2027;
  static const double dailyMealTaxExemptionInclKdv2027 =
      Legislation2027Config.dailyMealTaxExemptionInclKdv2027;
  static const double dailyCommuteTaxExemption2027 =
      Legislation2027Config.dailyCommuteTaxExemption2027;

  static const List<(double limit, double rate)> taxBrackets2027 =
      Legislation2027Config.taxBrackets2027;

  static const List<String> turkishMonths = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  // 2027 Köprü İzin Fırsatları (Gerçek 2027 takvim günleriyle tam uyumlu)
  static const List<BridgeHolidayOpportunity> bridgeOpportunities2027 = [
    BridgeHolidayOpportunity(
      title: 'Yılbaşı 3 Günlük Hafta Sonu',
      dateRange: '1 Ocak Cuma – 3 Ocak Pazar',
      annualLeaveNeededDays: 0,
      totalVacationDays: 3,
      tip: '1 Ocak 2027 Cuma gününe denk geliyor; sıfır izin kullanarak 3 gün kesintisiz dinlenme.',
    ),
    BridgeHolidayOpportunity(
      title: 'Ramazan Bayramı 9 Günlük Köprü',
      dateRange: '6 Mart Cmt – 14 Mart Pazar',
      annualLeaveNeededDays: 1.5,
      totalVacationDays: 9,
      tip: '8 Mart Pazartesi öğleden sonra arife, 9–11 Mart (Salı–Perşembe) bayram. 8 Mart yarım gün + 12 Mart Cuma (1,5 gün) izinle 9 gün tatil.',
    ),
    BridgeHolidayOpportunity(
      title: '23 Nisan Bahar Hafta Sonu',
      dateRange: '23 Nisan Cuma – 25 Nisan Pazar',
      annualLeaveNeededDays: 0,
      totalVacationDays: 3,
      tip: '23 Nisan 2027 Cuma gününe denk geliyor; yıllık izin harcamadan 3 tam gün tatil.',
    ),
    BridgeHolidayOpportunity(
      title: 'Kurban Bayramı + 19 Mayıs 9 Günlük Köprü',
      dateRange: '15 Mayıs Cmt – 23 Mayıs Pazar',
      annualLeaveNeededDays: 2.0,
      totalVacationDays: 9,
      tip: '16–19 Mayıs (Pazar–Çarşamba) Kurban Bayramı ve 19 Mayıs. 20–21 Mayıs (Perşembe–Cuma) 2 gün izinle 9 gün tatil.',
    ),
    BridgeHolidayOpportunity(
      title: '15 Temmuz Yaz Köprüsü',
      dateRange: '15 Temmuz Per – 18 Temmuz Pazar',
      annualLeaveNeededDays: 1.0,
      totalVacationDays: 4,
      tip: '15 Temmuz 2027 Perşembe; 16 Temmuz Cuma günü 1 gün izin alarak 4 günlük yaz molası.',
    ),
    BridgeHolidayOpportunity(
      title: '30 Ağustos Zafer Bayramı',
      dateRange: '28 Ağustos Cmt – 30 Ağustos Pazartesi',
      annualLeaveNeededDays: 0,
      totalVacationDays: 3,
      tip: '30 Ağustos 2027 Pazartesi; izin kullanmadan 3 gün hafta sonu birleşimi.',
    ),
    BridgeHolidayOpportunity(
      title: '29 Ekim Cumhuriyet Bayramı',
      dateRange: '28 Ekim Per (Öğle) – 31 Ekim Pazar',
      annualLeaveNeededDays: 0.5,
      totalVacationDays: 4,
      tip: '28 Ekim Perşembe yarım gün arife, 29 Ekim Cuma bayram. 28 Ekim sabah yarım gün izinle 4 gün sonbahar tatili.',
    ),
  ];

  // 2026 Sonu + 2027 Resmi Tatiller (13 Tam + 3 Yarım Gün Arife)
  static final Map<String, PublicHolidayInfo> builtInHolidays = {
    '2026-10-29': const PublicHolidayInfo(
        dateKey: '2026-10-29', name: 'Cumhuriyet Bayramı'),
    '2027-01-01':
        const PublicHolidayInfo(dateKey: '2027-01-01', name: 'Yılbaşı Tatili'),
    '2027-03-08': const PublicHolidayInfo(
        dateKey: '2027-03-08',
        name: 'Ramazan Bayramı Arifesi',
        isHalfDay: true),
    '2027-03-09': const PublicHolidayInfo(
        dateKey: '2027-03-09', name: 'Ramazan Bayramı 1. Gün'),
    '2027-03-10': const PublicHolidayInfo(
        dateKey: '2027-03-10', name: 'Ramazan Bayramı 2. Gün'),
    '2027-03-11': const PublicHolidayInfo(
        dateKey: '2027-03-11', name: 'Ramazan Bayramı 3. Gün'),
    '2027-04-23': const PublicHolidayInfo(
        dateKey: '2027-04-23', name: '23 Nisan Ulusal Egemenlik'),
    '2027-05-01': const PublicHolidayInfo(
        dateKey: '2027-05-01', name: '1 Mayıs Emek ve Dayanışma'),
    '2027-05-15': const PublicHolidayInfo(
        dateKey: '2027-05-15',
        name: 'Kurban Bayramı Arifesi',
        isHalfDay: true),
    '2027-05-16': const PublicHolidayInfo(
        dateKey: '2027-05-16', name: 'Kurban Bayramı 1. Gün'),
    '2027-05-17': const PublicHolidayInfo(
        dateKey: '2027-05-17', name: 'Kurban Bayramı 2. Gün'),
    '2027-05-18': const PublicHolidayInfo(
        dateKey: '2027-05-18', name: 'Kurban Bayramı 3. Gün'),
    '2027-05-19': const PublicHolidayInfo(
        dateKey: '2027-05-19', name: '19 Mayıs & Kurban Bayramı 4. Gün'),
    '2027-07-15': const PublicHolidayInfo(
        dateKey: '2027-07-15', name: '15 Temmuz Demokrasi Günü'),
    '2027-08-30': const PublicHolidayInfo(
        dateKey: '2027-08-30', name: '30 Ağustos Zafer Bayramı'),
    '2027-10-28': const PublicHolidayInfo(
        dateKey: '2027-10-28',
        name: 'Cumhuriyet Bayramı Arifesi',
        isHalfDay: true),
    '2027-10-29': const PublicHolidayInfo(
        dateKey: '2027-10-29', name: '29 Ekim Cumhuriyet Bayramı'),
  };

  static String formatDateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static PublicHolidayInfo? getHoliday(
    DateTime date, [
    Map<String, PublicHolidayInfo>? remoteHolidays,
  ]) {
    final key = formatDateKey(date);
    return builtInHolidays[key] ?? remoteHolidays?[key];
  }

  static (DateTime start, DateTime end) getPayPeriod(
      int year, int month, int cutoffDay) {
    if (cutoffDay <= 1) {
      final start = DateTime(year, month, 1);
      final end = DateTime(year, month + 1, 0);
      return (start, end);
    }
    final prevMonthStart = DateTime(year, month - 1, cutoffDay);
    final currentEnd = DateTime(year, month, cutoffDay - 1);
    return (prevMonthStart, currentEnd);
  }

  /// Tek Merkezi Günlük Vardiya Çözümleyici (Takvim, Özet, 3B Kart, PDF, PNG, Excel %100 aynı kuralı kullanır)
  static ShiftType resolveEffectiveShift(
    DateTime date,
    DayWorkEntry? entry,
    WorkMode workMode, {
    Map<String, PublicHolidayInfo>? remoteHolidays,
  }) {
    if (entry != null && entry.shift != ShiftType.none) {
      return entry.shift;
    }
    if (entry != null && (entry.overtimeHours > 0 || entry.holidayWorked)) {
      return ShiftType.morning;
    }
    final holiday = getHoliday(date, remoteHolidays);
    // Tam gün resmi tatillerde (ör. 1 Ocak) kullanıcı çalışma/UBGT işaretlemediyse varsayılan izin/tatil sayılır
    if (holiday != null && !holiday.isHalfDay) {
      return ShiftType.off;
    }
    // Varsayılan plan: Hafta içi çalışma (Gündüz), hafta sonu dinlenme (İzin)
    return date.weekday <= DateTime.friday ? ShiftType.morning : ShiftType.off;
  }

  /// Kısa Türkçe tarih aralığı formatlayıcı (ör. "9–10 Oca" veya ay geçişinde "30 Oca–1 Şub")
  static String formatShortDateRange(DateTime start, DateTime end) {
    final sMonth = turkishMonths[start.month - 1].substring(0, 3);
    final eMonth = turkishMonths[end.month - 1].substring(0, 3);
    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return '${start.day} $sMonth';
    }
    if (start.month == end.month) {
      return '${start.day}–${end.day} $eMonth';
    }
    return '${start.day} $sMonth–${end.day} $eMonth';
  }

  /// Türkçe tarih formatı: dd.MM.yyyy (ör. 15.05.2027)
  static String formatTrDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  static const List<String> turkishWeekdaysShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  static MonthlySummary calculatePeriodSummary({
    required int year,
    required int month,
    required UserSettings settings,
    required Map<String, DayWorkEntry> entries,
    Map<String, PublicHolidayInfo>? remoteHolidays,
  }) {
    final (start, end) = getPayPeriod(year, month, settings.payCutoffDay);
    final monthKey = '$year-${month.toString().padLeft(2, '0')}';
    final hasLockedSalary = settings.monthlySalaryHistory.containsKey(monthKey);
    final effectiveBaseSalary =
        settings.effectiveBaseSalaryForMonth(year, month);
    final dailyNet = settings.workMode == WorkMode.dailyWage
        ? settings.dailyWage
        : effectiveBaseSalary / 30.0;
    final hourlyRate = settings.workMode == WorkMode.dailyWage
        ? (settings.dailyWage / 7.5)
        : settings.hourlyNetRateForSalary(effectiveBaseSalary);
    final breakDeductHoursPerShift = settings.autoDeductBreakMinutes > 0
        ? settings.autoDeductBreakMinutes / 60.0
        : 0.0;

    double overtimeHours = 0;
    double breakDeductedTotal = 0;
    double overtimePay = 0;
    double holidayExtraPay = 0;
    double nightShiftBonusPay = 0;
    double totalBonuses = 0;
    int totalDaysInPeriod = 0;
    int workedDays = 0;
    int morningCount = 0;
    int eveningCount = 0;
    int nightShiftCount = 0;
    int offCount = 0;
    int annualLeaveUsed = 0;
    int sickDays = 0;
    int publicHolidayOffCount = 0;
    int publicHolidayWorkedCount = 0;

    DateTime cursor = start;
    while (!cursor.isAfter(end)) {
      totalDaysInPeriod++;
      final key = formatDateKey(cursor);
      final entry = entries[key];
      final holiday = getHoliday(cursor, remoteHolidays);
      final effShift = resolveEffectiveShift(
        cursor,
        entry,
        settings.workMode,
        remoteHolidays: remoteHolidays,
      );

      switch (effShift) {
        case ShiftType.morning:
        case ShiftType.none:
          morningCount++;
          workedDays++;
          break;
        case ShiftType.evening:
          eveningCount++;
          workedDays++;
          break;
        case ShiftType.night:
        case ShiftType.watch24:
          nightShiftCount++;
          workedDays++;
          nightShiftBonusPay +=
              dailyNet * (settings.nightShiftBonusPercent / 100.0);
          break;
        case ShiftType.off:
          offCount++;
          if (holiday != null && !holiday.isHalfDay) {
            publicHolidayOffCount++;
          }
          break;
        case ShiftType.annualLeave:
          annualLeaveUsed++;
          break;
        case ShiftType.sickLeave:
          sickDays++;
          break;
      }

      if (holiday != null && effShift.isWorkingDay) {
        final workedOnHoliday = (entry != null &&
                (entry.holidayWorked ||
                    entry.shift.isWorkingDay ||
                    entry.overtimeHours > 0)) ||
            !holiday.isHalfDay;
        if (workedOnHoliday) {
          publicHolidayWorkedCount++;
        }
      }

      if (entry != null) {
        if (entry.overtimeHours > 0) {
          // 4857 m.68 Ara Dinlenmesi Otomatik Mola Düşümü (3+ saat mesailerde aktifse uygulanır)
          final deducted =
              (breakDeductHoursPerShift > 0 && entry.overtimeHours >= 3.0)
                  ? breakDeductHoursPerShift
                  : 0.0;
          final netOt = (entry.overtimeHours - deducted).clamp(0.0, 24.0);
          breakDeductedTotal += deducted;
          overtimeHours += netOt;
          overtimePay += netOt * hourlyRate * entry.multiplier;
        }

        if ((entry.holidayWorked ||
                (holiday != null &&
                    !holiday.isHalfDay &&
                    entry.shift.isWorkingDay)) &&
            holiday != null) {
          final factor = holiday.isHalfDay ? 0.5 : 1.0;
          holidayExtraPay +=
              dailyNet * factor * (settings.holidayMultiplier - 1.0);
        }

        totalBonuses += entry.bonusAmount;
      }

      cursor = cursor.add(const Duration(days: 1));
    }

    final baseEarnings = settings.workMode == WorkMode.dailyWage
        ? workedDays * settings.dailyWage
        : effectiveBaseSalary;

    double customAdd = 0;
    double customDed = 0;
    for (final item in settings.customItems) {
      if (item.isDeduction) {
        customDed += item.amount;
      } else {
        customAdd += item.amount;
      }
    }

    final totalExtra =
        overtimePay + holidayExtraPay + nightShiftBonusPay + totalBonuses;
    final taxableNetBasis = baseEarnings + totalExtra * 0.5;
    final estGross = estimateGrossFromNetJanuary(taxableNetBasis);
    final taxProjection = simulate12MonthTaxRadar(
      estimatedMonthlyGross: estGross,
    );
    final currentTaxMonth = taxProjection[(month - 1).clamp(0, 11)];
    final sgkBasis = estGross.clamp(0.0, sgkCeilingMonthly2027);
    final sgkDed = sgkBasis * Legislation2027Config.sgkEmployeeRate;
    final unempDed = sgkBasis * Legislation2027Config.unemploymentEmployeeRate;
    final stampTaxAfterEx = estGross > minWageGross2027
        ? (estGross - minWageGross2027) * Legislation2027Config.stampTaxRate
        : 0.0;

    final besDed = settings.autoBesDeduction
        ? estimateGrossFromNetJanuary(baseEarnings) * 0.03
        : 0.0;
    final unpaidDed = settings.unpaidLeaveDays > 0
        ? settings.unpaidLeaveDays * dailyNet
        : 0.0;

    return MonthlySummary(
      periodStart: start,
      periodEnd: end,
      baseEarnings: baseEarnings,
      overtimeHours: overtimeHours,
      breakDeductedHours: breakDeductedTotal,
      overtimePay: overtimePay,
      holidayExtraPay: holidayExtraPay,
      nightShiftBonusPay: nightShiftBonusPay,
      totalBonuses: totalBonuses,
      allowances: settings.monthlyAllowances + customAdd,
      deductions: settings.monthlyDeductions + customDed + besDed + unpaidDed,
      customAdditionsTotal: customAdd,
      customDeductionsTotal: customDed,
      besDeductionAmount: besDed,
      unpaidLeaveDeductionAmount: unpaidDed,
      usesHistoricalSalaryLock: hasLockedSalary,
      totalDaysInPeriod: totalDaysInPeriod,
      workedDays: workedDays,
      morningCount: morningCount,
      eveningCount: eveningCount,
      nightShiftCount: nightShiftCount,
      offCount: offCount,
      annualLeaveUsed: annualLeaveUsed,
      sickDays: sickDays,
      publicHolidayOffCount: publicHolidayOffCount,
      publicHolidayWorkedCount: publicHolidayWorkedCount,
      estimatedGross: estGross,
      sgkWorkerDeduction: sgkDed,
      unemploymentDeduction: unempDed,
      incomeTaxAfterExemption: currentTaxMonth.incomeTaxAfterExemption,
      stampTaxAfterExemption: stampTaxAfterEx,
      taxBracketPercent: currentTaxMonth.bracketPercent,
    );
  }

  static ({int annualUsed, int sickUsed}) calculateYearLeaveStats(
    int year,
    Map<String, DayWorkEntry> entries,
  ) {
    final prefix = '$year-';
    int annual = 0;
    int sick = 0;
    for (final e in entries.entries) {
      if (e.key.startsWith(prefix)) {
        if (e.value.shift == ShiftType.annualLeave) annual++;
        if (e.value.shift == ShiftType.sickLeave) sick++;
      }
    }
    return (annualUsed: annual, sickUsed: sick);
  }

  static double calculateYearTotalOvertime(
    int year,
    Map<String, DayWorkEntry> entries,
  ) {
    final prefix = '$year-';
    double sum = 0;
    for (final e in entries.entries) {
      if (e.key.startsWith(prefix)) {
        sum += e.value.overtimeHours;
      }
    }
    return sum;
  }

  static double estimateGrossFromNetJanuary(double targetNet) {
    if (targetNet <= 0 || targetNet.isNaN || targetNet.isInfinite) {
      return 0.0;
    }
    if (targetNet <= minWageNet2027) {
      return (targetNet / (1.0 - Legislation2027Config.totalWorkerPremiumRate))
          .clamp(0.0, double.infinity);
    }
    double low = targetNet;
    double high = targetNet * 2.2;
    for (int i = 0; i < 32; i++) {
      final mid = (low + high) / 2;
      final net = calculateSingleMonthNetFromGross(mid, 0, 0);
      if (net < targetNet) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return (low + high) / 2;
  }

  static double calculateProgressiveTax(double prevCumulative, double taxBase) {
    final newCumulative = prevCumulative + taxBase;
    return _cumulativeTax(newCumulative) - _cumulativeTax(prevCumulative);
  }

  static double _cumulativeTax(double amount) {
    if (amount <= 0) return 0;
    double tax = 0;
    double prevLimit = 0;
    for (final (limit, rate) in taxBrackets2027) {
      if (amount > prevLimit) {
        final taxableInBracket =
            (amount < limit ? amount : limit) - prevLimit;
        tax += taxableInBracket * rate;
        prevLimit = limit;
      } else {
        break;
      }
    }
    return tax;
  }

  static int currentBracketPercent(double cumulativeBase) {
    for (final (limit, rate) in taxBrackets2027) {
      if (cumulativeBase <= limit) {
        return (rate * 100).round();
      }
    }
    return 40;
  }

  static double calculateSingleMonthNetFromGross(
    double gross,
    double prevCumulativeEmployee,
    double prevCumulativeMinWage,
  ) {
    if (gross <= 0 || gross.isNaN || gross.isInfinite) return 0.0;
    final sgkBase = gross.clamp(0.0, sgkCeilingMonthly2027);
    final sgk = sgkBase * Legislation2027Config.sgkEmployeeRate;
    final unemployment = sgkBase * Legislation2027Config.unemploymentEmployeeRate;
    final taxBase = gross - sgk - unemployment;

    final rawIncomeTax =
        calculateProgressiveTax(prevCumulativeEmployee, taxBase);
    final minWageTaxBase =
        minWageGross2027 * (1.0 - Legislation2027Config.totalWorkerPremiumRate);
    final minWageTaxExemption =
        calculateProgressiveTax(prevCumulativeMinWage, minWageTaxBase);

    final payableIncomeTax =
        (rawIncomeTax - minWageTaxExemption).clamp(0.0, double.infinity);

    final rawStampTax = gross * Legislation2027Config.stampTaxRate;
    final minWageStampExemption =
        minWageGross2027 * Legislation2027Config.stampTaxRate;
    final payableStampTax =
        (rawStampTax - minWageStampExemption).clamp(0.0, double.infinity);

    return (gross - sgk - unemployment - payableIncomeTax - payableStampTax)
        .clamp(0.0, double.infinity);
  }

  static List<TaxMonthProjection> simulate12MonthTaxRadar({
    required double estimatedMonthlyGross,
  }) {
    final safeGross =
        (estimatedMonthlyGross.isNaN || estimatedMonthlyGross < 0)
            ? 0.0
            : estimatedMonthlyGross;
    final List<TaxMonthProjection> result = [];
    double cumEmp = 0;
    double cumMin = 0;
    final minWageTaxBase =
        minWageGross2027 * (1.0 - Legislation2027Config.totalWorkerPremiumRate);

    for (int m = 1; m <= 12; m++) {
      final sgkBase = safeGross.clamp(0.0, sgkCeilingMonthly2027);
      final sgk = sgkBase * Legislation2027Config.sgkEmployeeRate;
      final unemp = sgkBase * Legislation2027Config.unemploymentEmployeeRate;
      final taxBase = safeGross - sgk - unemp;

      final rawTax = calculateProgressiveTax(cumEmp, taxBase);
      final exemptTax = calculateProgressiveTax(cumMin, minWageTaxBase);
      final payableTax = (rawTax - exemptTax).clamp(0.0, double.infinity);

      final stamp = ((safeGross - minWageGross2027) *
              Legislation2027Config.stampTaxRate)
          .clamp(0.0, double.infinity);
      final net =
          (safeGross - sgk - unemp - payableTax - stamp).clamp(0.0, double.infinity);

      final prevBracket = currentBracketPercent(cumEmp);
      cumEmp += taxBase;
      cumMin += minWageTaxBase;
      final endOfMonthBracket = currentBracketPercent(cumEmp);

      result.add(
        TaxMonthProjection(
          month: m,
          monthName: turkishMonths[m - 1],
          grossSalary: safeGross,
          cumulativeTaxBase: cumEmp,
          bracketPercent: endOfMonthBracket,
          isTransitionMonth: m > 1 && endOfMonthBracket > prevBracket,
          incomeTaxAfterExemption: payableTax,
          netTakeHome: net,
        ),
      );
    }
    return result;
  }

  /// "Bu Hafta" kartı için gerçek 7 günlük vardiya + fazla mesai + prim + gece/UBGT toplamı
  static ({int shiftCount, double totalHours, double estimatedPay})
      calculateWeekBreakdown({
    required DateTime weekStart,
    required UserSettings settings,
    required MonthlySummary periodSummary,
    required Map<String, DayWorkEntry> entries,
    Map<String, PublicHolidayInfo>? remoteHolidays,
  }) {
    final effectiveBase = settings.effectiveBaseSalaryForMonth(
      weekStart.year,
      weekStart.month,
    );
    final hourlyRate = settings.workMode == WorkMode.dailyWage
        ? (settings.dailyWage / 7.5)
        : settings.hourlyNetRateForSalary(effectiveBase);
    final dailyBasePay = settings.workMode == WorkMode.dailyWage
        ? settings.dailyWage
        : (periodSummary.workedDays > 0
            ? periodSummary.baseEarnings / periodSummary.workedDays
            : effectiveBase / 22.0);
    final breakDeductH = settings.autoDeductBreakMinutes > 0
        ? settings.autoDeductBreakMinutes / 60.0
        : 0.0;

    int shiftCount = 0;
    double totalHours = 0;
    double totalPay = 0;

    for (int i = 0; i < 7; i++) {
      final d = weekStart.add(Duration(days: i));
      final key = formatDateKey(d);
      final e = entries[key];
      final eff = resolveEffectiveShift(
        d,
        e,
        settings.workMode,
        remoteHolidays: remoteHolidays,
      );
      final holiday = getHoliday(d, remoteHolidays);

      if (eff.isWorkingDay) {
        shiftCount++;
        totalHours += (eff == ShiftType.watch24 ? 24.0 : 7.5);
        totalPay += dailyBasePay;
      }
      if (eff == ShiftType.night || eff == ShiftType.watch24) {
        final dailyForNight = settings.workMode == WorkMode.dailyWage
            ? settings.dailyWage
            : effectiveBase / 30.0;
        totalPay += dailyForNight * (settings.nightShiftBonusPercent / 100.0);
      }
      if (e != null) {
        if (e.overtimeHours > 0) {
          final deducted = (breakDeductH > 0 && e.overtimeHours >= 3.0)
              ? breakDeductH
              : 0.0;
          final netOt = (e.overtimeHours - deducted).clamp(0.0, 24.0);
          totalHours += netOt;
          totalPay += netOt * hourlyRate * e.multiplier;
        }
        if (e.holidayWorked && holiday != null) {
          final factor = holiday.isHalfDay ? 0.5 : 1.0;
          final dailyForHol = settings.workMode == WorkMode.dailyWage
              ? settings.dailyWage
              : effectiveBase / 30.0;
          totalPay += dailyForHol * factor * (settings.holidayMultiplier - 1.0);
        }
        totalPay += e.bonusAmount;
      }
    }

    return (
      shiftCount: shiftCount,
      totalHours: totalHours,
      estimatedPay: totalPay,
    );
  }

  // FAZ 2 SÜPER SİLAHI: Akıllı Bordro & Maaş Fark Dedektörü
  static PayslipAuditResult auditBankDepositVsApp({
    required int month,
    required int year,
    required MonthlySummary summary,
    required UserSettings settings,
    required double bankDepositedAmount,
  }) {
    final expected = summary.netTakeHome;
    final rawDiff = expected - bankDepositedAmount;

    final estGross = estimateGrossFromNetJanuary(settings.baseNetSalary);
    final projections =
        simulate12MonthTaxRadar(estimatedMonthlyGross: estGross);
    final janNet = projections.first.netTakeHome;
    final monthProj = projections[(month - 1).clamp(0, 11)];
    final taxDrop = (janNet - monthProj.netTakeHome).clamp(0.0, double.infinity);

    final unexplained = (rawDiff - taxDrop).clamp(0.0, double.infinity);
    final otHourly =
        (settings.hourlyNetRate * settings.weekdayMultiplier).clamp(1.0, 1e9);
    final missingHoursEq = unexplained / otHourly;
    final monthName = turkishMonths[(month - 1).clamp(0, 11)];

    if (rawDiff <= 100) {
      return PayslipAuditResult(
        expectedNet: expected,
        bankDepositedNet: bankDepositedAmount,
        rawDifference: rawDiff,
        estimatedTaxBracketDrop: taxDrop,
        unexplainedShortfall: 0,
        missingOvertimeHoursEquivalent: 0,
        verdictTitle: 'Bordronuz Tam & Uyumlu Görünüyor ✅',
        verdictDetail:
            'Bankaya yatan tutar, kaydettiğiniz +${summary.overtimeHours.toStringAsFixed(1)} saat fazla mesai ve yan haklarınızla uyumlu.',
        hrObjectionDraft: '',
        hasUnderpayment: false,
      );
    }

    if (unexplained <= 150 && taxDrop > 100) {
      return PayslipAuditResult(
        expectedNet: expected,
        bankDepositedNet: bankDepositedAmount,
        rawDifference: rawDiff,
        estimatedTaxBracketDrop: taxDrop,
        unexplainedShortfall: unexplained,
        missingOvertimeHoursEquivalent: 0,
        verdictTitle: 'Farkın Nedeni: 2027 Vergi Dilimi Geçişi ⚠️',
        verdictDetail:
            'Hesabınıza Ocak bazına göre ${rawDiff.toStringAsFixed(0)} ₺ az yatmış ancak bunun yaklaşık ${taxDrop.toStringAsFixed(0)} ₺ kadarı %${monthProj.bracketPercent} gelir vergisi dilimine girmenizden kaynaklanıyor.',
        hrObjectionDraft: '',
        hasUnderpayment: false,
      );
    }

    final draft =
        'Sayın İnsan Kaynakları / Muhasebe Yetkilisi,\n\n'
        '$monthName $year dönemine ait maaş ödememde bireysel puantaj kayıtlarıma göre '
        'toplam +${summary.overtimeHours.toStringAsFixed(1)} saat fazla mesai ve resmi tatil/vardiya çalışmalarım bulunmaktadır. '
        'Vergi dilimi etkisi düşüldükten sonra dahi yaklaşık ${unexplained.toStringAsFixed(2)} TL '
        '(≈ ${missingHoursEq.toStringAsFixed(1)} saat fazla mesai karşılığı) eksik tahakkuk görünmektedir. '
        'İlgili dönem puantaj ve bordro kalemlerimin kontrol edilmesini rica ederim.\n\n'
        'Saygılarımla,\n${settings.fullName.trim().isEmpty ? "Ad Soyad / İmza" : settings.fullName.trim()}';

    return PayslipAuditResult(
      expectedNet: expected,
      bankDepositedNet: bankDepositedAmount,
      rawDifference: rawDiff,
      estimatedTaxBracketDrop: taxDrop,
      unexplainedShortfall: unexplained,
      missingOvertimeHoursEquivalent: missingHoursEq,
      verdictTitle:
          'Eksik Ödeme Şüphesi: -${unexplained.toStringAsFixed(0)} ₺ (≈ ${missingHoursEq.toStringAsFixed(1)}s Mesai) 🚨',
      verdictDetail:
          'Vergi dilimi kesintisi (${taxDrop.toStringAsFixed(0)} ₺) düşüldükten sonra bile ${unexplained.toStringAsFixed(0)} ₺ açıklanamayan fark bulundu! Aşağıdaki hazır İK dilekçesini tek tuşla gönderebilirsiniz.',
      hrObjectionDraft: draft,
      hasUnderpayment: true,
    );
  }

  // 2027 İşsizlik Maaşı Hesaplayıcı (ASO trafik aracı)
  static ({
    double monthlyBenefitNet,
    int durationMonths,
    double totalPayout,
  }) calculateUnemploymentBenefit2027({
    required double monthlyGross,
    required int insuredDaysLast3Years,
  }) {
    // Günlük brüt kazancın %40'ı; aylık brüt asgari ücretin %80'ini geçemez!
    final rawMonthly = monthlyGross * 0.40;
    final cap = minWageGross2027 * 0.80;
    final cappedGross = rawMonthly > cap ? cap : rawMonthly;
    final net = cappedGross * (1.0 - 0.00759); // Sadece damga vergisi kesilir

    int months = 6;
    if (insuredDaysLast3Years >= 1080) {
      months = 10;
    } else if (insuredDaysLast3Years >= 900) {
      months = 8;
    } else if (insuredDaysLast3Years >= 600) {
      months = 6;
    } else {
      months = 0;
    }

    return (
      monthlyBenefitNet: months == 0 ? 0 : net,
      durationMonths: months,
      totalPayout: months * net,
    );
  }

  // 2027 SGK Rapor Parası (İş Göremezlik Ödeneği - Ayakta 2/3, Yatarak 1/2, İlk 2 gün kesintili)
  static ({
    int payableDays,
    double totalAllowance,
    double salaryDeductionEstimate,
  }) calculateSickLeavePay2027({
    required double monthlyGross,
    required int reportDays,
    required bool isInpatient,
  }) {
    final payable = (reportDays - 2).clamp(0, 365);
    final dailyGross = monthlyGross / 30.0;
    final factor = isInpatient ? 0.5 : (2.0 / 3.0);
    final allowance = payable * dailyGross * factor;
    final estNetLoss = reportDays * ((monthlyGross * 0.80) / 30.0);
    return (
      payableDays: payable,
      totalAllowance: allowance,
      salaryDeductionEstimate: estNetLoss,
    );
  }

  static ({
    double severanceGross,
    double severanceStampTax,
    double severanceNet,
    int noticeWeeks,
    double noticeNet,
  }) calculateSeveranceAndNotice({
    required double monthlyGross,
    required double yearsWorked,
  }) {
    final effectiveBase = monthlyGross > severanceCeiling2027
        ? severanceCeiling2027
        : monthlyGross;
    final sevGross = effectiveBase * yearsWorked;
    final sevStamp = sevGross * 0.00759;
    final sevNet = sevGross - sevStamp;

    int noticeWeeks = 2;
    if (yearsWorked >= 3) {
      noticeWeeks = 8;
    } else if (yearsWorked >= 1.5) {
      noticeWeeks = 6;
    } else if (yearsWorked >= 0.5) {
      noticeWeeks = 4;
    }
    final dailyGross = monthlyGross / 30.0;
    final noticeGross = dailyGross * (noticeWeeks * 7);
    final noticeNet = noticeGross * (1.0 - 0.15 - 0.00759);

    return (
      severanceGross: sevGross,
      severanceStampTax: sevStamp,
      severanceNet: sevNet,
      noticeWeeks: noticeWeeks,
      noticeNet: noticeNet,
    );
  }
}
