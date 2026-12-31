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
  cncTechnician,
  healthcare,
  emergency112,
  security,
  publicWorker4D,
  marketCashier,
  cafeBarista,
  hotelTourism,
  logisticsDriver,
  warehouseCargo,
  courierDelivery,
  constructionSite,
  callCenter,
  retailSales,
  pharmacyTech,
  whiteCollar,
  softwareEngineering,
  education,
  cleaningServices,
}

extension OccupationTypeExt on OccupationType {
  String get label {
    switch (this) {
      case OccupationType.factory:
        return 'Fabrika & Üretim';
      case OccupationType.cncTechnician:
        return 'CNC / Torna & Tekniker';
      case OccupationType.healthcare:
        return 'Sağlık & Hemşire';
      case OccupationType.emergency112:
        return '112 / Acil Sağlık';
      case OccupationType.security:
        return 'Özel Güvenlik (5188)';
      case OccupationType.publicWorker4D:
        return '4/D Kamu İşçisi';
      case OccupationType.marketCashier:
        return 'Market & Kasiyer';
      case OccupationType.cafeBarista:
        return 'Kafe / Restoran / Barista';
      case OccupationType.hotelTourism:
        return 'Otel & Turizm';
      case OccupationType.logisticsDriver:
        return 'Lojistik & Tır Şoförü';
      case OccupationType.warehouseCargo:
        return 'Depo & Kargo';
      case OccupationType.courierDelivery:
        return 'Kurye & Dağıtım';
      case OccupationType.constructionSite:
        return 'Şantiye & İnşaat';
      case OccupationType.callCenter:
        return 'Çağrı Merkezi';
      case OccupationType.retailSales:
        return 'Mağaza & Satış Danışmanı';
      case OccupationType.pharmacyTech:
        return 'Eczane Teknisyeni';
      case OccupationType.whiteCollar:
        return 'Beyaz Yaka & Ofis';
      case OccupationType.softwareEngineering:
        return 'Yazılım / Mühendislik';
      case OccupationType.education:
        return 'Öğretmen & Ek Ders';
      case OccupationType.cleaningServices:
        return 'Temizlik & Hizmet';
    }
  }

  String get shortRuleNote {
    switch (this) {
      case OccupationType.factory:
        return '225s baz • 1.5x/2.0x mesai • +%10 gece • 30dk mola';
      case OccupationType.cncTechnician:
        return '225s baz • 3 vardiya • 1.5x/2.0x mesai • +%10 gece';
      case OccupationType.healthcare:
        return '24/48 nöbet • Ayın 15\'i kesim • +%15 gece • 45dk mola';
      case OccupationType.emergency112:
        return '24s nöbet • Ayın 15\'i kesim • +%15 gece • UBGT 2.0x';
      case OccupationType.security:
        return '5188 nöbet/vardiya • UBGT çift yevmiye • 30dk mola';
      case OccupationType.publicWorker4D:
        return 'Ayın 15\'i kesim • TİS 1.6x mesai • +%20 gece • 52g Tediye';
      case OccupationType.marketCashier:
        return 'Esnek vardiya • Resmi tatil 2.0x • 30dk mola';
      case OccupationType.cafeBarista:
        return 'Esnek vardiya • UBGT 2.0x • Bahşiş / prim takibi';
      case OccupationType.hotelTourism:
        return 'Turizm vardiya • Gece +%10 • UBGT 2.0x • 45dk mola';
      case OccupationType.logisticsDriver:
        return '225s baz • Sefer/yol mesaisi 1.5x • Gece +%10';
      case OccupationType.warehouseCargo:
        return '225s baz • Vardiya & gece +%10 • 30dk mola';
      case OccupationType.courierDelivery:
        return 'Günlük yevmiye/paket × fiili gün + ek mesai';
      case OccupationType.constructionSite:
        return 'Günlük yevmiye × fiili gün + saatlik mesai hesabı';
      case OccupationType.callCenter:
        return 'Esnek vardiya • Gece +%10 • 45dk vardiya molası';
      case OccupationType.retailSales:
        return 'AVM/mağaza vardiya • UBGT 2.0x • Satış primi takibi';
      case OccupationType.pharmacyTech:
        return '225s baz • Eczane nöbeti 1.5x/2.0x • 30dk mola';
      case OccupationType.whiteCollar:
        return '195s (40s/hafta) baz • 1.5x mesai • 60dk öğle molası';
      case OccupationType.softwareEngineering:
        return '195s (40s/hafta) baz • 1.5x/2.0x nöbet & mesai';
      case OccupationType.education:
        return 'Ayın 15\'i kesim • 180s baz • Saatlik ek ders hesabı';
      case OccupationType.cleaningServices:
        return '225s baz • 1.5x/2.0x mesai • +%10 gece • 30dk mola';
    }
  }

  /// Kullanıcıya meslek seçtiğinde gösterilen samimi, öğretici yardımcı açıklama
  String get helperTip {
    switch (this) {
      case OccupationType.factory:
        return '4857 İş Kanunu\'na göre aylık maaş 225 saate bölünerek 1 saatlik net ücret bulunur; hafta içi mesai %50 (1.5x), resmi tatil %100 (2.0x) hesaplanır.';
      case OccupationType.cncTechnician:
        return 'CNC, torna ve bakım teknikerleri için 3 vardiya (08-16 / 16-24 / 24-08) ve +%10 gece farkı hazır tanımlandı.';
      case OccupationType.healthcare:
        return 'Hastane ve sağlık personeli için kesim günü Ayın 15\'i yapıldı. Takvimden "24s Nöbet" fırçasıyla nöbetlerinizi tek dokunuşla boyayabilirsiniz.';
      case OccupationType.emergency112:
        return '112 ve acil sağlık ekipleri için 24 saatlik nöbet + +%15 gece farkı + Ayın 15\'i kesim düzeni aktif edildi.';
      case OccupationType.security:
        return '5188 Özel Güvenlik çalışanlarında resmi tatil (UBGT) mesaileri çift yevmiye (2.0x) sayılır; 8/12/24 saatlik döngünüzü 90 güne yayabilirsiniz.';
      case OccupationType.publicWorker4D:
        return '4/D Sürekli İşçiler için kesim günü Ayın 15\'i, TİS mesai 1.6x ve gece farkı +%20 ayarlandı. Ekstre -> 2027 Hesaplayıcılar altından 52 günlük Tediye tutarınızı görebilirsiniz.';
      case OccupationType.marketCashier:
        return 'Zincir market ve kasiyer vardiyalarında resmi tatil (2.0x) ve kapanış uzamalarını gün bazında işleyerek bordro farkını anında yakalayabilirsiniz.';
      case OccupationType.cafeBarista:
        return 'Kafe, restoran ve barista çalışanları günlük bahşiş/prim tutarlarını takvimde "Ek Prim (₺)" kutusuna girerek gerçek net gelirini takip edebilir.';
      case OccupationType.hotelTourism:
        return 'Otel ve turizm sektöründe yoğun sezon mesaileri ve resmi bayram çalışmaları (2.0x) otomatik hesaplanır.';
      case OccupationType.logisticsDriver:
        return 'Tır/kamyon şoförleri ve lojistik personeli sefer primlerini gün içine "Ek Prim" olarak ekleyebilir.';
      case OccupationType.warehouseCargo:
        return 'Depo, forklift ve kargo çalışanları için gece vardiyası farkı (+%10) ve 30 dk otomatik mola düşümü hazır.';
      case OccupationType.courierDelivery:
        return 'Kurye & dağıtım modunda günlük yevmiye/kazanç × fiili gün toplanır; üzerine saatlik mesai ve paket primleri eklenir.';
      case OccupationType.constructionSite:
        return 'Şantiye & inşaat yevmiye modunda yalnızca fiili çalıştığınız günler × günlük yevmiye toplanır; ek saatler ayrıca hesaplanır.';
      case OccupationType.callCenter:
        return 'Çağrı merkezi gece vardiyaları ve resmi tatil çağrı nöbetleri otomatik zamlı hesaplanır; hedef primlerinizi Özel Kalem olarak ekleyebilirsiniz.';
      case OccupationType.retailSales:
        return 'AVM ve mağaza satış danışmanları aylık satış primlerini Özel Kalem veya günlük Ek Prim olarak kaydedebilir.';
      case OccupationType.pharmacyTech:
        return 'Eczane teknisyenleri nöbetçi eczane akşam/gece mesailerini ve resmi tatil çalışmalarını tek dokunuşla bordroya işleyebilir.';
      case OccupationType.whiteCollar:
        return 'Haftalık 40 saat çalışan kurumsal ofislerde baz süre 195 saattir; fazla mesai yerine 1.5 kat serbest zaman iznini Ekstre sekmesinden görebilirsiniz.';
      case OccupationType.softwareEngineering:
        return 'Yazılım ve mühendislik ekipleri için 195s baz (40s/hafta) ve çağrı/on-call mesailerini takip düzeni ayarlandı.';
      case OccupationType.education:
        return 'Ek ders ve etüt saatlerinizi takvime mesai saati olarak işleyerek ayın 15\'i kesimli net ek ders hakedişinizi takip edebilirsiniz.';
      case OccupationType.cleaningServices:
        return 'Temizlik ve hizmet personeli için 4857 standart 225s baz, hafta içi 1.5x ve resmi tatil 2.0x kuralları tanımlandı.';
    }
  }

  IconData get icon {
    switch (this) {
      case OccupationType.factory:
        return Icons.precision_manufacturing_rounded;
      case OccupationType.cncTechnician:
        return Icons.build_circle_outlined;
      case OccupationType.healthcare:
        return Icons.local_hospital_rounded;
      case OccupationType.emergency112:
        return Icons.medical_services_outlined;
      case OccupationType.security:
        return Icons.shield_outlined;
      case OccupationType.publicWorker4D:
        return Icons.account_balance_rounded;
      case OccupationType.marketCashier:
        return Icons.shopping_cart_outlined;
      case OccupationType.cafeBarista:
        return Icons.local_cafe_outlined;
      case OccupationType.hotelTourism:
        return Icons.hotel_outlined;
      case OccupationType.logisticsDriver:
        return Icons.local_shipping_outlined;
      case OccupationType.warehouseCargo:
        return Icons.inventory_2_outlined;
      case OccupationType.courierDelivery:
        return Icons.delivery_dining_outlined;
      case OccupationType.constructionSite:
        return Icons.engineering_rounded;
      case OccupationType.callCenter:
        return Icons.headset_mic_outlined;
      case OccupationType.retailSales:
        return Icons.storefront_rounded;
      case OccupationType.pharmacyTech:
        return Icons.medication_outlined;
      case OccupationType.whiteCollar:
        return Icons.business_center_outlined;
      case OccupationType.softwareEngineering:
        return Icons.code_rounded;
      case OccupationType.education:
        return Icons.school_outlined;
      case OccupationType.cleaningServices:
        return Icons.cleaning_services_outlined;
    }
  }

  WorkMode get defaultWorkMode {
    switch (this) {
      case OccupationType.whiteCollar:
      case OccupationType.softwareEngineering:
      case OccupationType.education:
        return WorkMode.monthlySalary;
      case OccupationType.constructionSite:
      case OccupationType.courierDelivery:
        return WorkMode.dailyWage;
      default:
        return WorkMode.shiftWorker;
    }
  }

  int get defaultCutoffDay {
    if (this == OccupationType.publicWorker4D ||
        this == OccupationType.healthcare ||
        this == OccupationType.emergency112 ||
        this == OccupationType.education) {
      return 15;
    }
    return 1;
  }

  int get defaultMonthlyHours {
    if (this == OccupationType.whiteCollar ||
        this == OccupationType.softwareEngineering) {
      return 195;
    }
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
      case OccupationType.emergency112:
        return 15.0;
      case OccupationType.whiteCollar:
      case OccupationType.softwareEngineering:
      case OccupationType.constructionSite:
      case OccupationType.courierDelivery:
      case OccupationType.education:
        return 0.0;
      default:
        return 10.0;
    }
  }

  int get suggestedBreakMinutes {
    switch (this) {
      case OccupationType.whiteCollar:
      case OccupationType.softwareEngineering:
        return 60;
      case OccupationType.healthcare:
      case OccupationType.emergency112:
      case OccupationType.callCenter:
      case OccupationType.hotelTourism:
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
      baseNetSalary: (json['baseNetSalary'] as num?)?.toDouble() ?? 0.0,
      dailyWage: (json['dailyWage'] as num?)?.toDouble() ?? 0.0,
      monthlyAllowances:
          (json['monthlyAllowances'] as num?)?.toDouble() ?? 0.0,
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
  ];

  final String fullName;
  final String department;
  final String employeeId;
  final String jobTitle;
  final OccupationType occupation;
  final String customOccupationLabel;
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
    this.fullName = '',
    this.department = '',
    this.employeeId = '',
    this.jobTitle = '',
    this.occupation = OccupationType.factory,
    this.customOccupationLabel = '',
    this.activeWorkplaceId = 'main',
    this.workplaces = const [
      WorkplaceProfile(
        id: 'main',
        name: 'Ana İş Yerim',
        workMode: WorkMode.shiftWorker,
        baseNetSalary: 0.0,
        dailyWage: 0.0,
        monthlyAllowances: 0.0,
      ),
    ],
    this.workMode = WorkMode.shiftWorker,
    this.baseNetSalary = 0.0,
    this.dailyWage = 0.0,
    this.monthlyStandardHours = 225,
    this.payCutoffDay = 1,
    this.weekdayMultiplier = 1.5,
    this.weekendMultiplier = 2.0,
    this.holidayMultiplier = 2.0,
    this.nightShiftBonusPercent = 10.0,
    this.monthlyAllowances = 0.0,
    this.monthlyDeductions = 0.0,
    this.customItems = const [],
    this.autoDeductBreakMinutes = 0,
    this.autoBesDeduction = false,
    this.unpaidLeaveDays = 0,
    this.monthlySalaryHistory = const {},
    this.enabledDashboardWidgets = defaultDashboardWidgets,
    this.annualLeaveEntitlement = 14,
    this.goalTitle = '',
    this.goalTargetAmount = 0.0,
    this.workplaceLocationName = '',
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

  String get effectiveOccupationLabel => customOccupationLabel.trim().isNotEmpty
      ? customOccupationLabel.trim()
      : occupation.label;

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
    String? customOccupationLabel,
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
      customOccupationLabel:
          customOccupationLabel ?? this.customOccupationLabel,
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
        'customOccupationLabel': customOccupationLabel,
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
              baseNetSalary: 0.0,
              dailyWage: 0.0,
              monthlyAllowances: 0.0,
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

    OccupationType resolveOccupation(dynamic rawOcc) {
      final s = rawOcc?.toString() ?? '';
      if (s == 'retail') return OccupationType.marketCashier;
      if (s == 'hospitality') return OccupationType.cafeBarista;
      if (s == 'dailyContractor') return OccupationType.constructionSite;
      return OccupationType.values.firstWhere(
        (o) => o.name == s,
        orElse: () => OccupationType.factory,
      );
    }

    final rawFullName = (json['fullName'] as String?) ?? '';
    final normalizedFullName =
        rawFullName.trim().toLowerCase() == 'çalışan profili'
            ? ''
            : rawFullName;

    return UserSettings(
      fullName: normalizedFullName,
      department: (json['department'] as String?) ?? '',
      employeeId: (json['employeeId'] as String?) ?? '',
      jobTitle: (json['jobTitle'] as String?) ?? '',
      occupation: resolveOccupation(json['occupation']),
      customOccupationLabel: (json['customOccupationLabel'] as String?) ?? '',
      activeWorkplaceId: (json['activeWorkplaceId'] as String?) ?? 'main',
      workplaces: parsedWorkplaces,
      workMode: WorkMode.values.firstWhere(
        (m) => m.name == json['workMode'],
        orElse: () => WorkMode.shiftWorker,
      ),
      baseNetSalary: (json['baseNetSalary'] as num?)?.toDouble() ?? 0.0,
      dailyWage: (json['dailyWage'] as num?)?.toDouble() ?? 0.0,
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
          (json['monthlyAllowances'] as num?)?.toDouble() ?? 0.0,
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
      goalTitle: (json['goalTitle'] as String?) ?? '',
      goalTargetAmount:
          (json['goalTargetAmount'] as num?)?.toDouble() ?? 0.0,
      workplaceLocationName: (json['workplaceLocationName'] as String?) ?? '',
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
