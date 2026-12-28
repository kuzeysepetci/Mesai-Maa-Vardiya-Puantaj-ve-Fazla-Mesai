import 'dart:convert';
import 'package:material_ui/material_ui.dart';

enum ShiftType {
  none,
  morning,
  evening,
  night,
  watch24,
  off,
  annualLeave,
  sickLeave,
}

extension ShiftTypeExt on ShiftType {
  String get label {
    switch (this) {
      case ShiftType.none:
        return 'Normal';
      case ShiftType.morning:
        return 'Gündüz';
      case ShiftType.evening:
        return 'Akşam';
      case ShiftType.night:
        return 'Gece';
      case ShiftType.watch24:
        return '24s Nöbet';
      case ShiftType.off:
        return 'İzin / Tatil';
      case ShiftType.annualLeave:
        return 'Yıllık İzin';
      case ShiftType.sickLeave:
        return 'Raporlu';
    }
  }

  String get shortCode {
    switch (this) {
      case ShiftType.none:
        return '';
      case ShiftType.morning:
        return 'G';
      case ShiftType.evening:
        return 'A';
      case ShiftType.night:
        return 'N';
      case ShiftType.watch24:
        return '24';
      case ShiftType.off:
        return 'İZ';
      case ShiftType.annualLeave:
        return 'Yİ';
      case ShiftType.sickLeave:
        return 'RP';
    }
  }

  String get defaultStartAlarm {
    switch (this) {
      case ShiftType.none:
        return '07:30';
      case ShiftType.morning:
        return '06:45';
      case ShiftType.evening:
        return '14:45';
      case ShiftType.night:
        return '22:45';
      case ShiftType.watch24:
        return '06:30';
      case ShiftType.off:
      case ShiftType.annualLeave:
      case ShiftType.sickLeave:
        return 'Kapalı';
    }
  }

  String get hoursRange {
    switch (this) {
      case ShiftType.none:
        return '08:30 - 17:30';
      case ShiftType.morning:
        return '08:00 - 16:00';
      case ShiftType.evening:
        return '16:00 - 00:00';
      case ShiftType.night:
        return '00:00 - 08:00';
      case ShiftType.watch24:
        return '08:00 - 08:00';
      case ShiftType.off:
        return 'Dinlenme';
      case ShiftType.annualLeave:
        return 'Ücretli İzin';
      case ShiftType.sickLeave:
        return 'İstirahat';
    }
  }

  Color get badgeColor {
    switch (this) {
      case ShiftType.none:
        return const Color(0xFF64748B);
      case ShiftType.morning:
        return const Color(0xFF38BDF8);
      case ShiftType.evening:
        return const Color(0xFFFB923C);
      case ShiftType.night:
        return const Color(0xFF8B5CF6);
      case ShiftType.watch24:
        return const Color(0xFFEC4899);
      case ShiftType.off:
        return const Color(0xFF10B981);
      case ShiftType.annualLeave:
        return const Color(0xFF14B8A6);
      case ShiftType.sickLeave:
        return const Color(0xFFEF4444);
    }
  }

  IconData get icon {
    switch (this) {
      case ShiftType.none:
        return Icons.work_outline_rounded;
      case ShiftType.morning:
        return Icons.wb_sunny_rounded;
      case ShiftType.evening:
        return Icons.wb_twilight_rounded;
      case ShiftType.night:
        return Icons.nights_stay_rounded;
      case ShiftType.watch24:
        return Icons.local_hospital_rounded;
      case ShiftType.off:
        return Icons.weekend_rounded;
      case ShiftType.annualLeave:
        return Icons.beach_access_rounded;
      case ShiftType.sickLeave:
        return Icons.healing_rounded;
    }
  }

  bool get isWorkingDay =>
      this == ShiftType.none ||
      this == ShiftType.morning ||
      this == ShiftType.evening ||
      this == ShiftType.night ||
      this == ShiftType.watch24;
}

enum WorkMode {
  monthlySalary,
  shiftWorker,
  dailyWage,
}

extension WorkModeExt on WorkMode {
  String get title {
    switch (this) {
      case WorkMode.monthlySalary:
        return 'Maaşlı + Mesai';
      case WorkMode.shiftWorker:
        return 'Vardiyalı / Nöbet';
      case WorkMode.dailyWage:
        return 'Yevmiye / Saatlik';
    }
  }

  String get subtitle {
    switch (this) {
      case WorkMode.monthlySalary:
        return 'Ofis, kurumsal, sabit maaş + fazla mesai';
      case WorkMode.shiftWorker:
        return 'Fabrika, sağlık, güvenlik, 3 vardiya & nöbet';
      case WorkMode.dailyWage:
        return 'Şantiye, usta, kurye, günlük yevmiye hesabı';
    }
  }

  IconData get icon {
    switch (this) {
      case WorkMode.monthlySalary:
        return Icons.work_outline_rounded;
      case WorkMode.shiftWorker:
        return Icons.access_time_filled_rounded;
      case WorkMode.dailyWage:
        return Icons.bolt_rounded;
    }
  }
}

class WorkplaceProfile {
  final String id;
  final String name;
  final WorkMode workMode;
  final double baseNetSalary;
  final double dailyWage;
  final double monthlyAllowances;

  const WorkplaceProfile({
    required this.id,
    required this.name,
    required this.workMode,
    required this.baseNetSalary,
    required this.dailyWage,
    this.monthlyAllowances = 0.0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'workMode': workMode.name,
        'baseNetSalary': baseNetSalary,
        'dailyWage': dailyWage,
        'monthlyAllowances': monthlyAllowances,
      };

  factory WorkplaceProfile.fromJson(Map<String, dynamic> json) {
    return WorkplaceProfile(
      id: (json['id'] as String?) ?? 'main',
      name: (json['name'] as String?) ?? 'Ana İş Yerim',
      workMode: WorkMode.values.firstWhere(
        (w) => w.name == json['workMode'],
        orElse: () => WorkMode.shiftWorker,
      ),
      baseNetSalary: (json['baseNetSalary'] as num?)?.toDouble() ?? 44500.0,
      dailyWage: (json['dailyWage'] as num?)?.toDouble() ?? 1850.0,
      monthlyAllowances:
          (json['monthlyAllowances'] as num?)?.toDouble() ?? 4200.0,
    );
  }
}

class DayWorkEntry {
  final String dateKey; // YYYY-MM-DD
  final String workplaceId;
  final ShiftType shift;
  final double overtimeHours;
  final double multiplier; // 1.25, 1.5, 2.0, 2.5
  final double bonusAmount; // Prim / Bahşiş / Ek kazanç
  final String note;
  final bool holidayWorked;

  const DayWorkEntry({
    required this.dateKey,
    this.workplaceId = 'main',
    this.shift = ShiftType.none,
    this.overtimeHours = 0.0,
    this.multiplier = 1.5,
    this.bonusAmount = 0.0,
    this.note = '',
    this.holidayWorked = false,
  });

  bool get hasAnyActivity =>
      shift != ShiftType.none ||
      overtimeHours > 0 ||
      bonusAmount > 0 ||
      holidayWorked ||
      note.isNotEmpty;

  DayWorkEntry copyWith({
    String? workplaceId,
    ShiftType? shift,
    double? overtimeHours,
    double? multiplier,
    double? bonusAmount,
    String? note,
    bool? holidayWorked,
  }) {
    return DayWorkEntry(
      dateKey: dateKey,
      workplaceId: workplaceId ?? this.workplaceId,
      shift: shift ?? this.shift,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      multiplier: multiplier ?? this.multiplier,
      bonusAmount: bonusAmount ?? this.bonusAmount,
      note: note ?? this.note,
      holidayWorked: holidayWorked ?? this.holidayWorked,
    );
  }

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'workplaceId': workplaceId,
        'shift': shift.name,
        'overtimeHours': overtimeHours,
        'multiplier': multiplier,
        'bonusAmount': bonusAmount,
        'note': note,
        'holidayWorked': holidayWorked,
      };

  factory DayWorkEntry.fromJson(Map<String, dynamic> json) {
    return DayWorkEntry(
      dateKey: json['dateKey'] as String,
      workplaceId: (json['workplaceId'] as String?) ?? 'main',
      shift: ShiftType.values.firstWhere(
        (s) => s.name == json['shift'],
        orElse: () => ShiftType.none,
      ),
      overtimeHours: (json['overtimeHours'] as num?)?.toDouble() ?? 0.0,
      multiplier: (json['multiplier'] as num?)?.toDouble() ?? 1.5,
      bonusAmount: (json['bonusAmount'] as num?)?.toDouble() ?? 0.0,
      note: (json['note'] as String?) ?? '',
      holidayWorked: (json['holidayWorked'] as bool?) ?? false,
    );
  }
}

class UserSettings {
  final String fullName;
  final String jobTitle;
  final String activeWorkplaceId;
  final List<WorkplaceProfile> workplaces;
  final WorkMode workMode;
  final double baseNetSalary;
  final double dailyWage;
  final int monthlyStandardHours;
  final int payCutoffDay;
  final double weekdayMultiplier;
  final double weekendMultiplier;
  final double holidayMultiplier;
  final double nightShiftBonusPercent;
  final double monthlyAllowances; // Yol + Yemek
  final double monthlyDeductions; // Avans + BES + Sendika
  final int annualLeaveEntitlement;
  final String goalTitle;
  final double goalTargetAmount;
  final String workplaceLocationName;
  final bool smartShiftAlarmEnabled;
  final int alarmMinutesBeforeShift;
  final bool geofenceReminderEnabled;
  final bool hasCompletedOnboarding;
  final bool hideBalances;
  final String languageCode;
  final String themeId;
  final bool isPro;
  final String? rewardedProUntilIso;

  const UserSettings({
    this.fullName = 'Çalışan Profili',
    this.jobTitle = 'Vardiya & Üretim Uzmanı',
    this.activeWorkplaceId = 'main',
    this.workplaces = const [
      WorkplaceProfile(
        id: 'main',
        name: 'Ana İş Yerim',
        workMode: WorkMode.shiftWorker,
        baseNetSalary: 44500.0,
        dailyWage: 1850.0,
        monthlyAllowances: 4200.0,
      ),
    ],
    this.workMode = WorkMode.shiftWorker,
    this.baseNetSalary = 44500.0,
    this.dailyWage = 1850.0,
    this.monthlyStandardHours = 225,
    this.payCutoffDay = 1,
    this.weekdayMultiplier = 1.5,
    this.weekendMultiplier = 2.0,
    this.holidayMultiplier = 2.0,
    this.nightShiftBonusPercent = 10.0,
    this.monthlyAllowances = 4200.0,
    this.monthlyDeductions = 0.0,
    this.annualLeaveEntitlement = 14,
    this.goalTitle = 'Yaz Tatili & Yeni Telefon',
    this.goalTargetAmount = 35000.0,
    this.workplaceLocationName = 'Organize Sanayi / Merkez Kampüs',
    this.smartShiftAlarmEnabled = true,
    this.alarmMinutesBeforeShift = 60,
    this.geofenceReminderEnabled = false,
    this.hasCompletedOnboarding = false,
    this.hideBalances = false,
    this.languageCode = 'tr',
    this.themeId = 'private_banking_dark',
    this.isPro = false,
    this.rewardedProUntilIso,
  });

  WorkplaceProfile get activeWorkplace {
    return workplaces.firstWhere(
      (w) => w.id == activeWorkplaceId,
      orElse: () => WorkplaceProfile(
        id: 'main',
        name: 'Ana İş Yerim',
        workMode: workMode,
        baseNetSalary: baseNetSalary,
        dailyWage: dailyWage,
        monthlyAllowances: monthlyAllowances,
      ),
    );
  }

  bool get hasActivePro {
    if (isPro) return true;
    if (rewardedProUntilIso == null) return false;
    final until = DateTime.tryParse(rewardedProUntilIso!);
    if (until == null) return false;
    return until.isAfter(DateTime.now());
  }

  double get hourlyNetRate {
    if (workMode == WorkMode.dailyWage) {
      return dailyWage / 7.5;
    }
    return baseNetSalary /
        (monthlyStandardHours <= 0 ? 225 : monthlyStandardHours);
  }

  UserSettings copyWith({
    String? fullName,
    String? jobTitle,
    String? activeWorkplaceId,
    List<WorkplaceProfile>? workplaces,
    WorkMode? workMode,
    double? baseNetSalary,
    double? dailyWage,
    int? monthlyStandardHours,
    int? payCutoffDay,
    double? weekdayMultiplier,
    double? weekendMultiplier,
    double? holidayMultiplier,
    double? nightShiftBonusPercent,
    double? monthlyAllowances,
    double? monthlyDeductions,
    int? annualLeaveEntitlement,
    String? goalTitle,
    double? goalTargetAmount,
    String? workplaceLocationName,
    bool? smartShiftAlarmEnabled,
    int? alarmMinutesBeforeShift,
    bool? geofenceReminderEnabled,
    bool? hasCompletedOnboarding,
    bool? hideBalances,
    String? languageCode,
    String? themeId,
    bool? isPro,
    String? rewardedProUntilIso,
  }) {
    return UserSettings(
      fullName: fullName ?? this.fullName,
      jobTitle: jobTitle ?? this.jobTitle,
      activeWorkplaceId: activeWorkplaceId ?? this.activeWorkplaceId,
      workplaces: workplaces ?? this.workplaces,
      workMode: workMode ?? this.workMode,
      baseNetSalary: baseNetSalary ?? this.baseNetSalary,
      dailyWage: dailyWage ?? this.dailyWage,
      monthlyStandardHours: monthlyStandardHours ?? this.monthlyStandardHours,
      payCutoffDay: payCutoffDay ?? this.payCutoffDay,
      weekdayMultiplier: weekdayMultiplier ?? this.weekdayMultiplier,
      weekendMultiplier: weekendMultiplier ?? this.weekendMultiplier,
      holidayMultiplier: holidayMultiplier ?? this.holidayMultiplier,
      nightShiftBonusPercent:
          nightShiftBonusPercent ?? this.nightShiftBonusPercent,
      monthlyAllowances: monthlyAllowances ?? this.monthlyAllowances,
      monthlyDeductions: monthlyDeductions ?? this.monthlyDeductions,
      annualLeaveEntitlement:
          annualLeaveEntitlement ?? this.annualLeaveEntitlement,
      goalTitle: goalTitle ?? this.goalTitle,
      goalTargetAmount: goalTargetAmount ?? this.goalTargetAmount,
      workplaceLocationName:
          workplaceLocationName ?? this.workplaceLocationName,
      smartShiftAlarmEnabled:
          smartShiftAlarmEnabled ?? this.smartShiftAlarmEnabled,
      alarmMinutesBeforeShift:
          alarmMinutesBeforeShift ?? this.alarmMinutesBeforeShift,
      geofenceReminderEnabled:
          geofenceReminderEnabled ?? this.geofenceReminderEnabled,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      hideBalances: hideBalances ?? this.hideBalances,
      languageCode: languageCode ?? this.languageCode,
      themeId: themeId ?? this.themeId,
      isPro: isPro ?? this.isPro,
      rewardedProUntilIso: rewardedProUntilIso ?? this.rewardedProUntilIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'jobTitle': jobTitle,
        'activeWorkplaceId': activeWorkplaceId,
        'workplaces': workplaces.map((w) => w.toJson()).toList(),
        'workMode': workMode.name,
        'baseNetSalary': baseNetSalary,
        'dailyWage': dailyWage,
        'monthlyStandardHours': monthlyStandardHours,
        'payCutoffDay': payCutoffDay,
        'weekdayMultiplier': weekdayMultiplier,
        'weekendMultiplier': weekendMultiplier,
        'holidayMultiplier': holidayMultiplier,
        'nightShiftBonusPercent': nightShiftBonusPercent,
        'monthlyAllowances': monthlyAllowances,
        'monthlyDeductions': monthlyDeductions,
        'annualLeaveEntitlement': annualLeaveEntitlement,
        'goalTitle': goalTitle,
        'goalTargetAmount': goalTargetAmount,
        'workplaceLocationName': workplaceLocationName,
        'smartShiftAlarmEnabled': smartShiftAlarmEnabled,
        'alarmMinutesBeforeShift': alarmMinutesBeforeShift,
        'geofenceReminderEnabled': geofenceReminderEnabled,
        'hasCompletedOnboarding': hasCompletedOnboarding,
        'hideBalances': hideBalances,
        'languageCode': languageCode,
        'themeId': themeId,
        'isPro': isPro,
        'rewardedProUntilIso': rewardedProUntilIso,
      };

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    final rawWorkplaces = json['workplaces'] as List<dynamic>?;
    final parsedWorkplaces = rawWorkplaces != null && rawWorkplaces.isNotEmpty
        ? rawWorkplaces
            .map((e) => WorkplaceProfile.fromJson(e as Map<String, dynamic>))
            .toList()
        : const [
            WorkplaceProfile(
              id: 'main',
              name: 'Ana İş Yerim',
              workMode: WorkMode.shiftWorker,
              baseNetSalary: 44500.0,
              dailyWage: 1850.0,
              monthlyAllowances: 4200.0,
            ),
          ];

    return UserSettings(
      fullName: (json['fullName'] as String?) ?? 'Çalışan Profili',
      jobTitle: (json['jobTitle'] as String?) ?? 'Vardiya & Üretim Uzmanı',
      activeWorkplaceId: (json['activeWorkplaceId'] as String?) ?? 'main',
      workplaces: parsedWorkplaces,
      workMode: WorkMode.values.firstWhere(
        (m) => m.name == json['workMode'],
        orElse: () => WorkMode.shiftWorker,
      ),
      baseNetSalary: (json['baseNetSalary'] as num?)?.toDouble() ?? 44500.0,
      dailyWage: (json['dailyWage'] as num?)?.toDouble() ?? 1850.0,
      monthlyStandardHours: (json['monthlyStandardHours'] as int?) ?? 225,
      payCutoffDay: (json['payCutoffDay'] as int?) ?? 1,
      weekdayMultiplier:
          (json['weekdayMultiplier'] as num?)?.toDouble() ?? 1.5,
      weekendMultiplier:
          (json['weekendMultiplier'] as num?)?.toDouble() ?? 2.0,
      holidayMultiplier:
          (json['holidayMultiplier'] as num?)?.toDouble() ?? 2.0,
      nightShiftBonusPercent:
          (json['nightShiftBonusPercent'] as num?)?.toDouble() ?? 10.0,
      monthlyAllowances:
          (json['monthlyAllowances'] as num?)?.toDouble() ?? 4200.0,
      monthlyDeductions:
          (json['monthlyDeductions'] as num?)?.toDouble() ?? 0.0,
      annualLeaveEntitlement: (json['annualLeaveEntitlement'] as int?) ?? 14,
      goalTitle: (json['goalTitle'] as String?) ?? 'Yaz Tatili & Yeni Telefon',
      goalTargetAmount:
          (json['goalTargetAmount'] as num?)?.toDouble() ?? 35000.0,
      workplaceLocationName: (json['workplaceLocationName'] as String?) ??
          'Organize Sanayi / Merkez Kampüs',
      smartShiftAlarmEnabled:
          (json['smartShiftAlarmEnabled'] as bool?) ?? true,
      alarmMinutesBeforeShift:
          (json['alarmMinutesBeforeShift'] as int?) ?? 60,
      geofenceReminderEnabled:
          (json['geofenceReminderEnabled'] as bool?) ?? false,
      hasCompletedOnboarding:
          (json['hasCompletedOnboarding'] as bool?) ?? false,
      hideBalances: (json['hideBalances'] as bool?) ?? false,
      languageCode: (json['languageCode'] as String?) ?? 'tr',
      themeId: (json['themeId'] as String?) ?? 'private_banking_dark',
      isPro: (json['isPro'] as bool?) ?? false,
      rewardedProUntilIso: json['rewardedProUntilIso'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  static UserSettings decode(String raw) =>
      UserSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
