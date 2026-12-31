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
        return const Color(0xFF0284C7);
      case ShiftType.evening:
        return const Color(0xFFEA580C);
      case ShiftType.night:
        return const Color(0xFF7C3AED);
      case ShiftType.watch24:
        return const Color(0xFFDB2777);
      case ShiftType.off:
        return const Color(0xFF059669);
      case ShiftType.annualLeave:
        return const Color(0xFF0D9488);
      case ShiftType.sickLeave:
        return const Color(0xFFDC2626);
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

enum OccupationType {
  factory,
  healthcare,
  security,
  publicWorker4D,
  retail,
  whiteCollar,
  dailyContractor,
  logisticsDriver,
  callCenter,
  hospitality,
  education,
}

extension OccupationTypeExt on OccupationType {
  String get label {
    switch (this) {
      case OccupationType.factory:
        return 'Fabrika & Sanayi';
      case OccupationType.healthcare:
        return 'Sağlık & Hemşire';
      case OccupationType.security:
        return 'Özel Güvenlik (5188)';
      case OccupationType.publicWorker4D:
        return 'Kamu İşçisi (4/D)';
      case OccupationType.retail:
        return 'Perakende & Market';
      case OccupationType.whiteCollar:
        return 'Beyaz Yaka & Ofis';
      case OccupationType.dailyContractor:
        return 'Şantiye & Kurye';
      case OccupationType.logisticsDriver:
        return 'Lojistik & Şoför';
      case OccupationType.callCenter:
        return 'Çağrı Merkezi';
      case OccupationType.hospitality:
        return 'Otel, Kafe & Turizm';
      case OccupationType.education:
        return 'Öğretmen & Ek Ders';
    }
  }

  String get shortRuleNote {
    switch (this) {
      case OccupationType.factory:
        return '225s baz • 1.5x/2.0x mesai • +%10 gece • 30dk mola';
      case OccupationType.healthcare:
        return '24/48 nöbet • Ayın 15\'i kesim • +%15 gece • 45dk mola';
      case OccupationType.security:
        return '5188 nöbet/vardiya • UBGT çift yevmiye • 30dk mola';
      case OccupationType.publicWorker4D:
        return 'Ayın 15\'i kesim • TİS 1.6x mesai • +%20 gece • 52g Tediye';
      case OccupationType.retail:
        return 'Esnek vardiya • Resmi tatil 2.0x • 30dk mola';
      case OccupationType.whiteCollar:
        return '195s (40s/hafta) baz • 1.5x mesai • 60dk öğle molası';
      case OccupationType.dailyContractor:
        return 'Günlük yevmiye × fiili gün + saatlik mesai hesabı';
      case OccupationType.logisticsDriver:
        return '225s baz • Sefer/yol mesaisi 1.5x • Gece +%10';
      case OccupationType.callCenter:
        return 'Esnek vardiya • Gece +%10 • 45dk vardiya molası';
      case OccupationType.hospitality:
        return 'Turizm vardiya • UBGT 2.0x + bahşiş/prim takibi';
      case OccupationType.education:
        return 'Ayın 15\'i kesim • 180s baz • Saatlik ek ders hesabı';
    }
  }

  /// Kullanıcıya meslek seçtiğinde gösterilen samimi, öğretici yardımcı açıklama
  String get helperTip {
    switch (this) {
      case OccupationType.factory:
        return 'İpucu: 4857 İş Kanunu\'na göre aylık maaşınız 225 saate bölünerek 1 saatlik net ücretiniz bulunur; hafta içi mesai %50 zamlı (1.5x) hesaplanır.';
      case OccupationType.healthcare:
        return 'İpucu: Hastane ve kamu sağlık personeli için hesap kesim günü otomatik Ayın 15\'i yapıldı. Takvimden "24s Nöbet" fırçasıyla nöbetlerinizi tek dokunuşla boyayabilirsiniz.';
      case OccupationType.security:
        return 'İpucu: 5188 Özel Güvenlik çalışanlarında resmi tatil (UBGT) mesaileri çift yevmiye (2.0x) sayılır; 8/12/24 saatlik nöbetlerinizi döngü sihirbazından 90 güne yayabilirsiniz.';
      case OccupationType.publicWorker4D:
        return 'İpucu: 4/D Sürekli İşçiler için kesim günü Ayın 15\'i, TİS mesai çarpanı 1.6x ve gece farkı +%20 ayarlandı. Ekstre -> Hesaplama Araçları altından 52 günlük İlave Tediye taksitinizi de görebilirsiniz.';
      case OccupationType.retail:
        return 'İpucu: Zincir market ve AVM vardiyalarında AVM kapanış uzamalarını ve resmi bayram mesailerini (2.0x) gün bazında ekleyerek eksik ödemeyi bordro denetçisinde yakalayabilirsiniz.';
      case OccupationType.whiteCollar:
        return 'İpucu: Haftalık 40 saat çalışan kurumsal ofislerde baz süre 195 saattir (saatlik mesai birim ücretiniz daha yüksektir). Fazla mesai yerine 1.5 kat serbest zaman iznini Ekstre sekmesinden görebilirsiniz.';
      case OccupationType.dailyContractor:
        return 'İpucu: Yevmiye modunda yalnızca fiili çalıştığınız günler × günlük yevmiye toplanır; üzerine yaptığınız saatlik mesailer ve primler eklenir.';
      case OccupationType.logisticsDriver:
        return 'İpucu: Depo, sevkiyat ve uzun yol şoförleri için sefer primlerinizi takvimde gün içine "Ek Prim (₺)" olarak girebilir, yükleme beklemelerini mesaiye dahil edebilirsiniz.';
      case OccupationType.callCenter:
        return 'İpucu: Çağrı merkezi gece vardiyaları ve resmi tatil çağrı nöbetleri otomatik zamlı hesaplanır; hedef primlerinizi Özel Kalem olarak ekleyebilirsiniz.';
      case OccupationType.hospitality:
        return 'İpucu: Otel, restoran ve kafe çalışanları günlük bahşiş / kuver paylarını takvimde "Ek Prim" kutusuna girerek ay sonu gerçek toplam gelirini net görebilir.';
      case OccupationType.education:
        return 'İpucu: Ek ders ve özel ders saatlerinizi takvime mesai saati olarak işleyerek ayın 15\'i kesimli net ek ders hakedişinizi ve vergi dilimi etkisini takip edebilirsiniz.';
    }
  }

  IconData get icon {
    switch (this) {
      case OccupationType.factory:
        return Icons.precision_manufacturing_rounded;
      case OccupationType.healthcare:
        return Icons.local_hospital_rounded;
      case OccupationType.security:
        return Icons.shield_outlined;
      case OccupationType.publicWorker4D:
        return Icons.account_balance_rounded;
      case OccupationType.retail:
        return Icons.storefront_rounded;
      case OccupationType.whiteCollar:
        return Icons.business_center_outlined;
      case OccupationType.dailyContractor:
        return Icons.engineering_rounded;
      case OccupationType.logisticsDriver:
        return Icons.local_shipping_outlined;
      case OccupationType.callCenter:
        return Icons.headset_mic_outlined;
      case OccupationType.hospitality:
        return Icons.restaurant_outlined;
      case OccupationType.education:
        return Icons.school_outlined;
    }
  }

  WorkMode get defaultWorkMode {
    switch (this) {
      case OccupationType.whiteCollar:
      case OccupationType.education:
        return WorkMode.monthlySalary;
      case OccupationType.dailyContractor:
        return WorkMode.dailyWage;
      default:
        return WorkMode.shiftWorker;
    }
  }

  int get defaultCutoffDay {
    if (this == OccupationType.publicWorker4D ||
        this == OccupationType.healthcare ||
        this == OccupationType.education) {
      return 15;
    }
    return 1;
  }

  int get defaultMonthlyHours {
    if (this == OccupationType.whiteCollar) return 195;
    if (this == OccupationType.education) return 180;
    return 225;
  }

  double get defaultWeekdayMult =>
      this == OccupationType.publicWorker4D ? 1.6 : 1.5;

  double get defaultNightBonusPercent {
    switch (this) {
      case OccupationType.publicWorker4D:
        return 20.0;
      case OccupationType.healthcare:
        return 15.0;
      case OccupationType.whiteCollar:
      case OccupationType.dailyContractor:
      case OccupationType.education:
        return 0.0;
      default:
        return 10.0;
    }
  }

  int get suggestedBreakMinutes {
    switch (this) {
      case OccupationType.whiteCollar:
        return 60;
      case OccupationType.healthcare:
      case OccupationType.callCenter:
        return 45;
      default:
        return 30;
    }
  }
}

class CustomPayrollItem {
  final String id;
  final String title;
  final double amount;
  final bool isDeduction;

  const CustomPayrollItem({
    required this.id,
    required this.title,
    required this.amount,
    this.isDeduction = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'isDeduction': isDeduction,
      };

  factory CustomPayrollItem.fromJson(Map<String, dynamic> json) {
    return CustomPayrollItem(
      id: (json['id'] as String?) ??
          'item_${DateTime.now().microsecondsSinceEpoch}',
      title: (json['title'] as String?) ?? 'Özel Kalem',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      isDeduction: (json['isDeduction'] as bool?) ?? false,
    );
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
  final double multiplier; // 1.25, 1.5, 1.6, 2.0, 2.5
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
  static const List<String> defaultDashboardWidgets = [
    'week_strip',
    'advisor',
  ];

  final String fullName;
  final String department;
  final String employeeId;
  final String jobTitle;
  final OccupationType occupation;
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
  final double monthlyAllowances; // Sabit Yol + Yemek
  final double monthlyDeductions; // Sabit Avans / Kesinti
  final List<CustomPayrollItem> customItems; // Kullanıcının eklediği özel kalemler
  final int autoDeductBreakMinutes; // 0, 30, 45, 60 dk otomatik mola düşümü
  final bool autoBesDeduction; // 2027 OKS %3 BES otomatik kesintisi
  final int unpaidLeaveDays; // Ücretsiz izin gün sayısı
  final Map<String, double> monthlySalaryHistory; // YYYY-MM -> Kilitli maaş geçmişi
  final List<String> enabledDashboardWidgets; // Özet ekranı widget tercihleri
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
  final int uiThemeMigrationVersion;
  final bool isPro;
  final bool adsRemovedLifetime;
  final int freeWatermarkFreeExports;
  final String? rewardedProUntilIso;

  const UserSettings({
    this.fullName = 'Çalışan Profili',
    this.department = '',
    this.employeeId = '',
    this.jobTitle = 'Vardiya & Üretim Uzmanı',
    this.occupation = OccupationType.factory,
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
    this.customItems = const [],
    this.autoDeductBreakMinutes = 0,
    this.autoBesDeduction = false,
    this.unpaidLeaveDays = 0,
    this.monthlySalaryHistory = const {},
    this.enabledDashboardWidgets = defaultDashboardWidgets,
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
    this.themeId = 'corporate_bank_light',
    this.uiThemeMigrationVersion = 6,
    this.isPro = false,
    this.adsRemovedLifetime = false,
    this.freeWatermarkFreeExports = 0,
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

  /// PRO paket aktifse veya "Reklamları Ömür Boyu Kapat" alındıysa tüm reklamlar gizlenir
  bool get isAdFree => hasActivePro || adsRemovedLifetime;

  double effectiveBaseSalaryForMonth(int year, int month) {
    final key = '$year-${month.toString().padLeft(2, '0')}';
    return monthlySalaryHistory[key] ?? baseNetSalary;
  }

  double hourlyNetRateForSalary(double salary) {
    if (workMode == WorkMode.dailyWage) {
      return (dailyWage <= 0 ? 0.0 : dailyWage) / 7.5;
    }
    final safeSalary = salary <= 0 ? 0.0 : salary;
    return safeSalary / (monthlyStandardHours <= 0 ? 225 : monthlyStandardHours);
  }

  double get hourlyNetRate => hourlyNetRateForSalary(baseNetSalary);

  bool isWidgetEnabled(String widgetId) =>
      enabledDashboardWidgets.contains(widgetId);

  UserSettings copyWith({
    String? fullName,
    String? department,
    String? employeeId,
    String? jobTitle,
    OccupationType? occupation,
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
    List<CustomPayrollItem>? customItems,
    int? autoDeductBreakMinutes,
    bool? autoBesDeduction,
    int? unpaidLeaveDays,
    Map<String, double>? monthlySalaryHistory,
    List<String>? enabledDashboardWidgets,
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
    int? uiThemeMigrationVersion,
    bool? isPro,
    bool? adsRemovedLifetime,
    int? freeWatermarkFreeExports,
    String? rewardedProUntilIso,
  }) {
    return UserSettings(
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      employeeId: employeeId ?? this.employeeId,
      jobTitle: jobTitle ?? this.jobTitle,
      occupation: occupation ?? this.occupation,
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
      customItems: customItems ?? this.customItems,
      autoDeductBreakMinutes:
          autoDeductBreakMinutes ?? this.autoDeductBreakMinutes,
      autoBesDeduction: autoBesDeduction ?? this.autoBesDeduction,
      unpaidLeaveDays: unpaidLeaveDays ?? this.unpaidLeaveDays,
      monthlySalaryHistory: monthlySalaryHistory ?? this.monthlySalaryHistory,
      enabledDashboardWidgets:
          enabledDashboardWidgets ?? this.enabledDashboardWidgets,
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
      uiThemeMigrationVersion:
          uiThemeMigrationVersion ?? this.uiThemeMigrationVersion,
      isPro: isPro ?? this.isPro,
      adsRemovedLifetime: adsRemovedLifetime ?? this.adsRemovedLifetime,
      freeWatermarkFreeExports:
          freeWatermarkFreeExports ?? this.freeWatermarkFreeExports,
      rewardedProUntilIso: rewardedProUntilIso ?? this.rewardedProUntilIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'department': department,
        'employeeId': employeeId,
        'jobTitle': jobTitle,
        'occupation': occupation.name,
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
        'customItems': customItems.map((c) => c.toJson()).toList(),
        'autoDeductBreakMinutes': autoDeductBreakMinutes,
        'autoBesDeduction': autoBesDeduction,
        'unpaidLeaveDays': unpaidLeaveDays,
        'monthlySalaryHistory': monthlySalaryHistory,
        'enabledDashboardWidgets': enabledDashboardWidgets,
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
        'uiThemeMigrationVersion': uiThemeMigrationVersion,
        'isPro': isPro,
        'adsRemovedLifetime': adsRemovedLifetime,
        'freeWatermarkFreeExports': freeWatermarkFreeExports,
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

    final rawCustom = json['customItems'] as List<dynamic>?;
    final parsedCustom = rawCustom != null
        ? rawCustom
            .map((e) => CustomPayrollItem.fromJson(e as Map<String, dynamic>))
            .toList()
        : const <CustomPayrollItem>[];

    final rawHist = json['monthlySalaryHistory'] as Map<String, dynamic>?;
    final parsedHist = <String, double>{};
    rawHist?.forEach((k, v) {
      if (v is num) parsedHist[k] = v.toDouble();
    });

    final rawWidgets = json['enabledDashboardWidgets'] as List<dynamic>?;
    final parsedWidgets = rawWidgets != null && rawWidgets.isNotEmpty
        ? rawWidgets.map((e) => e.toString()).toList()
        : defaultDashboardWidgets;

    final storedMigration = (json['uiThemeMigrationVersion'] as int?) ?? 0;
    final resolvedTheme = storedMigration < 6
        ? 'corporate_bank_light'
        : ((json['themeId'] as String?) ?? 'corporate_bank_light');

    return UserSettings(
      fullName: (json['fullName'] as String?) ?? 'Çalışan Profili',
      department: (json['department'] as String?) ?? '',
      employeeId: (json['employeeId'] as String?) ?? '',
      jobTitle: (json['jobTitle'] as String?) ?? 'Vardiya & Üretim Uzmanı',
      occupation: OccupationType.values.firstWhere(
        (o) => o.name == json['occupation'],
        orElse: () => OccupationType.factory,
      ),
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
      customItems: parsedCustom,
      autoDeductBreakMinutes:
          (json['autoDeductBreakMinutes'] as int?) ?? 0,
      autoBesDeduction: (json['autoBesDeduction'] as bool?) ?? false,
      unpaidLeaveDays: (json['unpaidLeaveDays'] as int?) ?? 0,
      monthlySalaryHistory: parsedHist,
      enabledDashboardWidgets: parsedWidgets,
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
      themeId: resolvedTheme,
      uiThemeMigrationVersion: 6,
      isPro: (json['isPro'] as bool?) ?? false,
      adsRemovedLifetime: (json['adsRemovedLifetime'] as bool?) ?? false,
      freeWatermarkFreeExports:
          (json['freeWatermarkFreeExports'] as int?) ?? 0,
      rewardedProUntilIso: json['rewardedProUntilIso'] as String?,
    );
  }

  String encode() => jsonEncode(toJson());

  static UserSettings decode(String raw) =>
      UserSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
