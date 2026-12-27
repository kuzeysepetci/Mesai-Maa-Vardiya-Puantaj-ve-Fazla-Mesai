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

class MonthlySummary {
  final DateTime periodStart;
  final DateTime periodEnd;
  final double baseEarnings;
  final double overtimeHours;
  final double overtimePay;
  final double holidayExtraPay;
  final double nightShiftBonusPay;
  final double totalBonuses;
  final double allowances;
  final double deductions;
  final int workedDays;
  final int nightShiftCount;
  final int annualLeaveUsed;
  final int sickDays;

  const MonthlySummary({
    required this.periodStart,
    required this.periodEnd,
    required this.baseEarnings,
    required this.overtimeHours,
    required this.overtimePay,
    required this.holidayExtraPay,
    required this.nightShiftBonusPay,
    required this.totalBonuses,
    required this.allowances,
    required this.deductions,
    required this.workedDays,
    required this.nightShiftCount,
    required this.annualLeaveUsed,
    required this.sickDays,
  });

  double get totalExtraEarnings =>
      overtimePay + holidayExtraPay + nightShiftBonusPay + totalBonuses;

  double get netTakeHome =>
      baseEarnings + totalExtraEarnings + allowances - deductions;

  double get freeTimeEquivalentHours => overtimeHours * 1.5;
}

class TaxMonthProjection {
  final int month;
  final String monthName;
  final double grossSalary;
  final double cumulativeTaxBase;
  final int bracketPercent;
  final double incomeTaxAfterExemption;
  final double netTakeHome;

  const TaxMonthProjection({
    required this.month,
    required this.monthName,
    required this.grossSalary,
    required this.cumulativeTaxBase,
    required this.bracketPercent,
    required this.incomeTaxAfterExemption,
    required this.netTakeHome,
  });
}

class PayrollEngine2027 {
  // 2027 Resmi Veriler
  static const double minWageGross2027 = 42966.00;
  static const double minWageNet2027 = 36521.10;
  static const double minWageDailyGross2027 = 1432.20;
  static const double minWageHourlyGross2027 = 190.96;
  static const double legalAnnualOvertimeLimit = 270.0;

  // 2027 Ücret Gelir Vergisi Dilimleri (TL)
  static const List<(double limit, double rate)> taxBrackets2027 = [
    (240000.0, 0.15),
    (500000.0, 0.20),
    (1900000.0, 0.27),
    (6700000.0, 0.35),
    (double.infinity, 0.40),
  ];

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

  static MonthlySummary calculatePeriodSummary({
    required int year,
    required int month,
    required UserSettings settings,
    required Map<String, DayWorkEntry> entries,
    Map<String, PublicHolidayInfo>? remoteHolidays,
  }) {
    final (start, end) = getPayPeriod(year, month, settings.payCutoffDay);
    final hourlyRate = settings.hourlyNetRate;
    final dailyNet = settings.workMode == WorkMode.dailyWage
        ? settings.dailyWage
        : settings.baseNetSalary / 30.0;

    double overtimeHours = 0;
    double overtimePay = 0;
    double holidayExtraPay = 0;
    double nightShiftBonusPay = 0;
    double totalBonuses = 0;
    int workedDays = 0;
    int nightShiftCount = 0;
    int annualLeaveUsed = 0;
    int sickDays = 0;

    DateTime cursor = start;
    while (!cursor.isAfter(end)) {
      final key = formatDateKey(cursor);
      final entry = entries[key];
      final holiday = getHoliday(cursor, remoteHolidays);

      if (entry != null) {
        if (entry.shift.isWorkingDay && entry.shift != ShiftType.none) {
          workedDays++;
        } else if (entry.overtimeHours > 0) {
          workedDays++;
        }

        if (entry.shift == ShiftType.night) {
          nightShiftCount++;
          nightShiftBonusPay +=
              dailyNet * (settings.nightShiftBonusPercent / 100.0);
        } else if (entry.shift == ShiftType.watch24) {
          nightShiftCount++;
          nightShiftBonusPay +=
              dailyNet * (settings.nightShiftBonusPercent / 100.0);
        } else if (entry.shift == ShiftType.annualLeave) {
          annualLeaveUsed++;
        } else if (entry.shift == ShiftType.sickLeave) {
          sickDays++;
        }

        if (entry.overtimeHours > 0) {
          overtimeHours += entry.overtimeHours;
          overtimePay += entry.overtimeHours * hourlyRate * entry.multiplier;
        }

        if (entry.holidayWorked && holiday != null) {
          // 4857 m.47 UBGT: çalışılan resmi tatilde +1 günlük (arife yarım gün +0.5) ilave yevmiye
          final factor = holiday.isHalfDay ? 0.5 : 1.0;
          holidayExtraPay +=
              dailyNet * factor * (settings.holidayMultiplier - 1.0);
        }

        totalBonuses += entry.bonusAmount;
      } else {
        if (cursor.weekday <= DateTime.friday &&
            settings.workMode != WorkMode.dailyWage) {
          workedDays++;
        }
      }

      cursor = cursor.add(const Duration(days: 1));
    }

    final baseEarnings = settings.workMode == WorkMode.dailyWage
        ? workedDays * settings.dailyWage
        : settings.baseNetSalary;

    return MonthlySummary(
      periodStart: start,
      periodEnd: end,
      baseEarnings: baseEarnings,
      overtimeHours: overtimeHours,
      overtimePay: overtimePay,
      holidayExtraPay: holidayExtraPay,
      nightShiftBonusPay: nightShiftBonusPay,
      totalBonuses: totalBonuses,
      allowances: settings.monthlyAllowances,
      deductions: settings.monthlyDeductions,
      workedDays: workedDays,
      nightShiftCount: nightShiftCount,
      annualLeaveUsed: annualLeaveUsed,
      sickDays: sickDays,
    );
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
    if (targetNet <= minWageNet2027) {
      return (targetNet / 0.85).clamp(0, double.infinity);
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
    final sgk = gross * 0.14;
    final unemployment = gross * 0.01;
    final taxBase = gross - sgk - unemployment;

    final rawIncomeTax =
        calculateProgressiveTax(prevCumulativeEmployee, taxBase);
    final minWageTaxBase = minWageGross2027 * 0.85;
    final minWageTaxExemption =
        calculateProgressiveTax(prevCumulativeMinWage, minWageTaxBase);

    final payableIncomeTax =
        (rawIncomeTax - minWageTaxExemption).clamp(0.0, double.infinity);

    final rawStampTax = gross * 0.00759;
    final minWageStampExemption = minWageGross2027 * 0.00759;
    final payableStampTax =
        (rawStampTax - minWageStampExemption).clamp(0.0, double.infinity);

    return gross - sgk - unemployment - payableIncomeTax - payableStampTax;
  }

  static List<TaxMonthProjection> simulate12MonthTaxRadar({
    required double estimatedMonthlyGross,
  }) {
    final List<TaxMonthProjection> result = [];
    double cumEmp = 0;
    double cumMin = 0;
    final minWageTaxBase = minWageGross2027 * 0.85;

    for (int m = 1; m <= 12; m++) {
      final sgk = estimatedMonthlyGross * 0.14;
      final unemp = estimatedMonthlyGross * 0.01;
      final taxBase = estimatedMonthlyGross - sgk - unemp;

      final rawTax = calculateProgressiveTax(cumEmp, taxBase);
      final exemptTax = calculateProgressiveTax(cumMin, minWageTaxBase);
      final payableTax = (rawTax - exemptTax).clamp(0.0, double.infinity);

      final stamp = ((estimatedMonthlyGross - minWageGross2027) * 0.00759)
          .clamp(0.0, double.infinity);
      final net = estimatedMonthlyGross - sgk - unemp - payableTax - stamp;

      cumEmp += taxBase;
      cumMin += minWageTaxBase;

      result.add(
        TaxMonthProjection(
          month: m,
          monthName: turkishMonths[m - 1],
          grossSalary: estimatedMonthlyGross,
          cumulativeTaxBase: cumEmp,
          bracketPercent: currentBracketPercent(cumEmp),
          incomeTaxAfterExemption: payableTax,
          netTakeHome: net,
        ),
      );
    }
    return result;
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
    // 2027 tahmini kıdem tazminatı tavanı korumalı hesap
    const double severanceCeiling2027 = 64500.0;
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
