import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/work_models.dart';
import '../services/live_data_service.dart';
import '../services/payroll_engine_2027.dart';
import '../theme/app_themes.dart';

class AppController extends ChangeNotifier {
  static const String _kSettingsKey = 'mesai_2027_settings_v2';
  static const String _kEntriesKey = 'mesai_2027_entries_v2';
  static const String _kMarketKey = 'mesai_2027_market_v2';

  UserSettings _settings = const UserSettings();
  final Map<String, DayWorkEntry> _allEntries = {};
  LiveMarketSnapshot _market = LiveMarketSnapshot.fallback();
  Map<String, PublicHolidayInfo> _remoteHolidays = {};
  bool _isSyncingLive = false;

  int _selectedYear = 2027;
  int _selectedMonth = 1;

  // Canlı Mesai Kronometresi
  Timer? _liveTimer;
  bool _isClockRunning = false;
  DateTime? _clockStartedAt;
  int _accumulatedSeconds = 0;
  double _liveMultiplier = 1.5;

  // Kutlama / Onay sinyali ve akıllı indirim/öneri durumu
  int _celebrationSignal = 0;
  int _interactionCounter = 0;
  bool _discountBannerDismissed = false;
  bool _sponsoredCardDismissed = false;
  int _advisorIndex = 0;

  UserSettings get settings => _settings;

  // Aktif iş yerine ait kayıtları tarih anahtarıyla döndürür
  Map<String, DayWorkEntry> get entries {
    final wpId = _settings.activeWorkplaceId;
    final filtered = <String, DayWorkEntry>{};
    _allEntries.forEach((_, entry) {
      if (entry.workplaceId == wpId) {
        filtered[entry.dateKey] = entry;
      }
    });
    return Map.unmodifiable(filtered);
  }

  LiveMarketSnapshot get market => _market;
  Map<String, PublicHolidayInfo> get remoteHolidays => _remoteHolidays;
  bool get isSyncingLive => _isSyncingLive;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  bool get isClockRunning => _isClockRunning;
  double get liveMultiplier => _liveMultiplier;
  int get celebrationSignal => _celebrationSignal;
  bool get discountBannerDismissed => _discountBannerDismissed;
  bool get sponsoredCardDismissed => _sponsoredCardDismissed;
  int get advisorIndex => _advisorIndex;

  bool get shouldShowFlashDiscount =>
      !_settings.hasActivePro &&
      !_discountBannerDismissed &&
      _interactionCounter >= 1;

  bool get isEnglish => _settings.languageCode == 'en';

  String trEn(String tr, String en) => isEnglish ? en : tr;

  void toggleLanguage() {
    final nextLang = isEnglish ? 'tr' : 'en';
    _settings = _settings.copyWith(languageCode: nextLang);
    notifyListeners();
    unawaited(_persistSettings());
  }

  void toggleHideBalances() {
    _settings = _settings.copyWith(hideBalances: !_settings.hideBalances);
    notifyListeners();
    unawaited(_persistSettings());
  }

  void dismissDiscountBanner() {
    _discountBannerDismissed = true;
    notifyListeners();
  }

  void dismissSponsoredCard() {
    _sponsoredCardDismissed = true;
    notifyListeners();
  }

  void nextSmartInsight(int totalCount) {
    if (totalCount <= 0) return;
    _advisorIndex = (_advisorIndex + 1) % totalCount;
    notifyListeners();
  }

  void registerUserAction() {
    _interactionCounter++;
    notifyListeners();
  }

  AppThemePreset get currentTheme => AppThemes.byId(_settings.themeId);

  int get liveElapsedSeconds {
    if (!_isClockRunning || _clockStartedAt == null) {
      return _accumulatedSeconds;
    }
    return _accumulatedSeconds +
        DateTime.now().difference(_clockStartedAt!).inSeconds;
  }

  double get liveEarnedAmount {
    final hours = liveElapsedSeconds / 3600.0;
    return hours * _settings.hourlyNetRate * _liveMultiplier;
  }

  MonthlySummary get currentSummary => PayrollEngine2027.calculatePeriodSummary(
        year: _selectedYear,
        month: _selectedMonth,
        settings: _settings,
        entries: entries,
        remoteHolidays: _remoteHolidays,
      );

  // Tüm iş yerlerinin birleşik aylık kazancı (Ana iş + Ek iş toplamı!)
  double get combinedAllWorkplacesNetTakeHome {
    double sum = 0;
    for (final wp in _settings.workplaces) {
      final wpEntries = <String, DayWorkEntry>{};
      _allEntries.forEach((_, entry) {
        if (entry.workplaceId == wp.id) {
          wpEntries[entry.dateKey] = entry;
        }
      });
      final wpSettings = _settings.copyWith(
        workMode: wp.workMode,
        baseNetSalary: wp.baseNetSalary,
        dailyWage: wp.dailyWage,
        monthlyAllowances: wp.monthlyAllowances,
        monthlyDeductions:
            wp.id == _settings.activeWorkplaceId ? _settings.monthlyDeductions : 0,
      );
      final s = PayrollEngine2027.calculatePeriodSummary(
        year: _selectedYear,
        month: _selectedMonth,
        settings: wpSettings,
        entries: wpEntries,
        remoteHolidays: _remoteHolidays,
      );
      sum += s.netTakeHome;
    }
    return sum;
  }

  double get currentYearTotalOvertime =>
      PayrollEngine2027.calculateYearTotalOvertime(_selectedYear, entries);

  ({int annualUsed, int sickUsed}) get currentYearLeaveStats =>
      PayrollEngine2027.calculateYearLeaveStats(_selectedYear, entries);

  String _storageKey(String wpId, String dateKey) => '$wpId|$dateKey';

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawSettings =
          prefs.getString(_kSettingsKey) ?? prefs.getString('mesai_2027_settings_v1');
      if (rawSettings != null) {
        _settings = UserSettings.decode(rawSettings);
      }

      final rawEntries =
          prefs.getString(_kEntriesKey) ?? prefs.getString('mesai_2027_entries_v1');
      if (rawEntries != null) {
        final decoded = jsonDecode(rawEntries) as Map<String, dynamic>;
        _allEntries.clear();
        decoded.forEach((key, value) {
          final entry = DayWorkEntry.fromJson(value as Map<String, dynamic>);
          _allEntries[_storageKey(entry.workplaceId, entry.dateKey)] = entry;
        });
      } else {
        _seedDemoDataFor2027();
      }

      final rawMarket =
          prefs.getString(_kMarketKey) ?? prefs.getString('mesai_2027_market_v1');
      if (rawMarket != null) {
        _market = LiveMarketSnapshot.fromJson(
          jsonDecode(rawMarket) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      _seedDemoDataFor2027();
    }
    notifyListeners();
    unawaited(refreshLiveInternetData());
  }

  void _seedDemoDataFor2027() {
    final samples = [
      const DayWorkEntry(
        dateKey: '2027-01-01',
        shift: ShiftType.morning,
        overtimeHours: 3.0,
        multiplier: 2.0,
        holidayWorked: true,
        note: 'Yılbaşı resmi tatil mesaisi',
      ),
      const DayWorkEntry(
        dateKey: '2027-01-04',
        shift: ShiftType.morning,
        overtimeHours: 2.5,
        multiplier: 1.5,
        note: 'Üretim ek vardiya',
      ),
      const DayWorkEntry(
        dateKey: '2027-01-05',
        shift: ShiftType.morning,
        overtimeHours: 2.0,
        multiplier: 1.5,
      ),
      const DayWorkEntry(
        dateKey: '2027-01-06',
        shift: ShiftType.night,
        overtimeHours: 1.5,
        multiplier: 1.5,
        note: 'Gece vardiyası devir',
      ),
      const DayWorkEntry(
        dateKey: '2027-01-07',
        shift: ShiftType.night,
      ),
      const DayWorkEntry(
        dateKey: '2027-01-08',
        shift: ShiftType.off,
      ),
      const DayWorkEntry(
        dateKey: '2027-01-09',
        shift: ShiftType.off,
        overtimeHours: 4.0,
        multiplier: 2.0,
        bonusAmount: 750.0,
        note: 'Cumartesi ek çağrı + prim',
      ),
      const DayWorkEntry(
        dateKey: '2027-01-14',
        shift: ShiftType.annualLeave,
        note: 'Yıllık izin kullanımı',
      ),
    ];
    for (final s in samples) {
      _allEntries[_storageKey(s.workplaceId, s.dateKey)] = s;
    }
  }

  Future<void> refreshLiveInternetData() async {
    if (_isSyncingLive) return;
    _isSyncingLive = true;
    notifyListeners();

    final (snap, holidays) = await LiveDataService.fetchLiveMarketAndHolidays();
    _market = snap;
    if (holidays.isNotEmpty) {
      _remoteHolidays = holidays;
    }
    _isSyncingLive = false;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kMarketKey, jsonEncode(_market.toJson()));
    } catch (_) {}
  }

  Future<void> _persistSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSettingsKey, _settings.encode());
    } catch (_) {}
  }

  Future<void> _persistEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _allEntries.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_kEntriesKey, jsonEncode(map));
    } catch (_) {}
  }

  void setSelectedMonth(int year, int month) {
    if (month < 1) {
      _selectedYear = year - 1;
      _selectedMonth = 12;
    } else if (month > 12) {
      _selectedYear = year + 1;
      _selectedMonth = 1;
    } else {
      _selectedYear = year;
      _selectedMonth = month;
    }
    notifyListeners();
  }

  void updateSettings(UserSettings next) {
    // Aktif iş yeri profilini de senkronize tut
    final updatedWorkplaces = next.workplaces.map((wp) {
      if (wp.id == next.activeWorkplaceId) {
        return WorkplaceProfile(
          id: wp.id,
          name: wp.name,
          workMode: next.workMode,
          baseNetSalary: next.baseNetSalary,
          dailyWage: next.dailyWage,
          monthlyAllowances: next.monthlyAllowances,
        );
      }
      return wp;
    }).toList();

    _settings = next.copyWith(workplaces: updatedWorkplaces);
    notifyListeners();
    unawaited(_persistSettings());
  }

  void switchWorkplace(String workplaceId) {
    final target = _settings.workplaces.firstWhere(
      (w) => w.id == workplaceId,
      orElse: () => _settings.workplaces.first,
    );
    _settings = _settings.copyWith(
      activeWorkplaceId: target.id,
      workMode: target.workMode,
      baseNetSalary: target.baseNetSalary,
      dailyWage: target.dailyWage,
      monthlyAllowances: target.monthlyAllowances,
    );
    notifyListeners();
    unawaited(_persistSettings());
  }

  void addWorkplaceProfile(WorkplaceProfile profile) {
    final list = [..._settings.workplaces, profile];
    _settings = _settings.copyWith(
      workplaces: list,
      activeWorkplaceId: profile.id,
      workMode: profile.workMode,
      baseNetSalary: profile.baseNetSalary,
      dailyWage: profile.dailyWage,
      monthlyAllowances: profile.monthlyAllowances,
    );
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistSettings());
  }

  void completeQuickOnboarding({
    required String fullName,
    required WorkMode workMode,
    required double baseNetSalary,
    required double dailyWage,
    required int payCutoffDay,
    List<ShiftType>? initialRotationPattern,
  }) {
    updateSettings(
      _settings.copyWith(
        fullName: fullName.trim().isEmpty ? _settings.fullName : fullName.trim(),
        workMode: workMode,
        baseNetSalary: baseNetSalary,
        dailyWage: dailyWage,
        payCutoffDay: payCutoffDay,
        hasCompletedOnboarding: true,
      ),
    );
    if (initialRotationPattern != null && initialRotationPattern.isNotEmpty) {
      applyShiftRotationPattern(
        startDate: DateTime(_selectedYear, _selectedMonth, 1),
        pattern: initialRotationPattern,
        daysToFill: 90,
      );
    } else {
      _celebrationSignal++;
      notifyListeners();
    }
  }

  void setTheme(String themeId) {
    _settings = _settings.copyWith(themeId: themeId);
    notifyListeners();
    unawaited(_persistSettings());
  }

  void activatePro({bool lifetimeOrSub = true}) {
    _settings = _settings.copyWith(isPro: lifetimeOrSub);
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistSettings());
  }

  void unlockRewardedPro24h() {
    final until = DateTime.now().add(const Duration(hours: 24));
    _settings =
        _settings.copyWith(rewardedProUntilIso: until.toIso8601String());
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistSettings());
  }

  void unlockReferralPro7Days() {
    final until = DateTime.now().add(const Duration(days: 7));
    _settings =
        _settings.copyWith(rewardedProUntilIso: until.toIso8601String());
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistSettings());
  }

  // Monzo tarzı Maaş Günü Geri Sayım & Dönem Hakediş İlerlemesi
  ({int daysUntilPayday, double periodProgress, double accruedSoFar})
      get paydayVelocityInfo {
    final now = DateTime.now();
    final payDay = _settings.payCutoffDay.clamp(1, 28);
    DateTime nextPayDate = DateTime(now.year, now.month, payDay);
    if (!nextPayDate.isAfter(DateTime(now.year, now.month, now.day))) {
      nextPayDate = DateTime(now.year, now.month + 1, payDay);
    }
    final daysLeft =
        nextPayDate.difference(DateTime(now.year, now.month, now.day)).inDays;
    final progress = ((30 - daysLeft.clamp(0, 30)) / 30.0).clamp(0.12, 1.0);
    final accrued = currentSummary.netTakeHome * progress;
    return (
      daysUntilPayday: daysLeft,
      periodProgress: progress,
      accruedSoFar: accrued,
    );
  }

  // Midas / Copilot tarzı 10 noktalı kümülatif dönem kazanç ivmesi (Sparkline)
  List<double> get currentPeriodSparkline {
    final summary = currentSummary;
    final totalDays =
        summary.periodEnd.difference(summary.periodStart).inDays + 1;
    final dailyBase =
        summary.baseEarnings / (totalDays <= 0 ? 30 : totalDays);
    final hourly = _settings.hourlyNetRate;
    final activeMap = entries;

    final dailyTotals = <double>[];
    double running = 0;
    DateTime cursor = summary.periodStart;
    while (!cursor.isAfter(summary.periodEnd)) {
      final key = PayrollEngine2027.formatDateKey(cursor);
      final e = activeMap[key];
      running += dailyBase;
      if (e != null) {
        running += e.overtimeHours * hourly * e.multiplier + e.bonusAmount;
      }
      dailyTotals.add(running);
      cursor = cursor.add(const Duration(days: 1));
    }
    if (dailyTotals.length <= 10) return dailyTotals;
    final sampled = <double>[];
    for (int i = 0; i < 10; i++) {
      final idx =
          ((i / 9.0) * (dailyTotals.length - 1)).round().clamp(0, dailyTotals.length - 1);
      sampled.add(dailyTotals[idx]);
    }
    return sampled;
  }

  // Ana ekrandan tek dokunuşla bugüne hızlı fazla mesai ekleme (Papara sürtünmesiz UX)
  DateTime _activeTargetDay() {
    final now = DateTime.now();
    final maxDay = DateTime(_selectedYear, _selectedMonth + 1, 0).day;
    return DateTime(_selectedYear, _selectedMonth, now.day.clamp(1, maxDay));
  }

  void quickAddOvertimeToActiveDay(double addHours, {double? customMult}) {
    final d = _activeTargetDay();
    final existing = entryForDate(d);
    final holiday = PayrollEngine2027.getHoliday(d, _remoteHolidays);
    final mult = customMult ??
        (holiday != null
            ? _settings.holidayMultiplier
            : (d.weekday >= DateTime.saturday
                ? _settings.weekendMultiplier
                : _settings.weekdayMultiplier));
    upsertEntry(
      existing.copyWith(
        overtimeHours: existing.overtimeHours + addHours,
        multiplier: mult,
        holidayWorked: holiday != null,
      ),
      celebrate: true,
    );
  }

  // Ay ortası hızlı Maaş Avansı ekleme (TR çalışanlarının en çok aradığı pratik özellik)
  void addCashAdvanceDeduction(double advanceAmount) {
    if (advanceAmount <= 0) return;
    updateSettings(
      _settings.copyWith(
        monthlyDeductions: _settings.monthlyDeductions + advanceAmount,
      ),
    );
  }

  // SuperShift viral özelliği: Eş / Aile / Ekip için temiz vardiya çizelgesi paylaşım metni
  String buildFamilyScheduleShareText() {
    final monthName = PayrollEngine2027.turkishMonths[_selectedMonth - 1];
    final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;
    final buf = StringBuffer();
    buf.writeln(trEn(
      '📅 $monthName $_selectedYear Vardiya & Çalışma Planım (${_settings.fullName})',
      '📅 $monthName $_selectedYear Shift & Work Roster (${_settings.fullName})',
    ));
    buf.writeln('────────────────────────');
    int listed = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_selectedYear, _selectedMonth, d);
      final key = PayrollEngine2027.formatDateKey(date);
      final e = entries[key];
      if (e != null && (e.shift != ShiftType.none || e.overtimeHours > 0)) {
        final otTxt = e.overtimeHours > 0
            ? ' (+${e.overtimeHours.toStringAsFixed(1)}s Mesai)'
            : '';
        buf.writeln(
            '• ${d.toString().padLeft(2, '0')} $monthName: ${e.shift.label} (${e.shift.hoursRange})$otTxt');
        listed++;
      }
      if (listed >= 14) break;
    }
    if (listed == 0) {
      buf.writeln(trEn(
        '• Hafta içi standart mesai düzeni (08:30 - 17:30)',
        '• Standard weekday schedule (08:30 - 17:30)',
      ));
    }
    buf.writeln('────────────────────────');
    buf.writeln('Kuzey Studio • Mesai & Maaş 2027');
    return buf.toString();
  }

  // WorkLog / Shift2Cal akıllı metinden vardiya aktarıcı (Örn: "G G A A N N İ İ")
  int importShiftsFromQuickText(String rawSequence) {
    final tokens = rawSequence
        .toUpperCase()
        .split(RegExp(r'[\s,\-;\/]+'))
        .where((t) => t.trim().isNotEmpty)
        .toList();
    final pattern = <ShiftType>[];
    for (final t in tokens) {
      if (t.startsWith('G') || t.startsWith('S') || t.startsWith('M')) {
        pattern.add(ShiftType.morning);
      } else if (t.startsWith('A') || t.startsWith('E')) {
        pattern.add(ShiftType.evening);
      } else if (t.startsWith('N')) {
        pattern.add(ShiftType.night);
      } else if (t.contains('24')) {
        pattern.add(ShiftType.watch24);
      } else if (t.startsWith('Y')) {
        pattern.add(ShiftType.annualLeave);
      } else if (t.startsWith('R')) {
        pattern.add(ShiftType.sickLeave);
      } else if (t.startsWith('İ') ||
          t.startsWith('I') ||
          t.startsWith('O') ||
          t.startsWith('T')) {
        pattern.add(ShiftType.off);
      }
    }
    if (pattern.isEmpty) return 0;
    applyShiftRotationPattern(
      startDate: DateTime(_selectedYear, _selectedMonth, 1),
      pattern: pattern,
      daysToFill: 90,
    );
    return pattern.length;
  }

  void triggerCelebration() {
    _celebrationSignal++;
    notifyListeners();
  }

  DayWorkEntry entryForDate(DateTime date) {
    final key = PayrollEngine2027.formatDateKey(date);
    final wpId = _settings.activeWorkplaceId;
    return _allEntries[_storageKey(wpId, key)] ??
        DayWorkEntry(
          dateKey: key,
          workplaceId: wpId,
          multiplier: date.weekday >= DateTime.saturday
              ? _settings.weekendMultiplier
              : _settings.weekdayMultiplier,
        );
  }

  void upsertEntry(DayWorkEntry entry, {bool celebrate = false}) {
    final wpEntry = entry.copyWith(workplaceId: _settings.activeWorkplaceId);
    _allEntries[_storageKey(wpEntry.workplaceId, wpEntry.dateKey)] = wpEntry;
    _interactionCounter++;
    if (celebrate) {
      _celebrationSignal++;
    }
    notifyListeners();
    unawaited(_persistEntries());
  }

  void deleteEntryByDateKey(String dateKey) {
    _allEntries.remove(_storageKey(_settings.activeWorkplaceId, dateKey));
    notifyListeners();
    unawaited(_persistEntries());
  }

  void paintShiftOnDate(DateTime date, ShiftType shift) {
    final existing = entryForDate(date);
    upsertEntry(existing.copyWith(shift: shift));
  }

  void quickPaintOvertimeOnDate(DateTime date, double hours) {
    final existing = entryForDate(date);
    final holiday = PayrollEngine2027.getHoliday(date, _remoteHolidays);
    final mult = holiday != null
        ? _settings.holidayMultiplier
        : (date.weekday >= DateTime.saturday
            ? _settings.weekendMultiplier
            : _settings.weekdayMultiplier);
    upsertEntry(
      existing.copyWith(
        overtimeHours: hours,
        multiplier: mult,
        holidayWorked: holiday != null && hours > 0,
      ),
    );
  }

  void applyShiftRotationPattern({
    required DateTime startDate,
    required List<ShiftType> pattern,
    required int daysToFill,
  }) {
    if (pattern.isEmpty) return;
    final wpId = _settings.activeWorkplaceId;
    for (int i = 0; i < daysToFill; i++) {
      final d = startDate.add(Duration(days: i));
      final shift = pattern[i % pattern.length];
      final existing = entryForDate(d);
      final dateKey = PayrollEngine2027.formatDateKey(d);
      _allEntries[_storageKey(wpId, dateKey)] =
          existing.copyWith(workplaceId: wpId, shift: shift);
    }
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistEntries());
  }

  void clearMonthEntries(int year, int month) {
    final wpId = _settings.activeWorkplaceId;
    final prefix = '$wpId|$year-${month.toString().padLeft(2, '0')}-';
    _allEntries.removeWhere((k, _) => k.startsWith(prefix));
    notifyListeners();
    unawaited(_persistEntries());
  }

  // Canlı Kronometre Kontrolleri
  void setLiveMultiplier(double mult) {
    _liveMultiplier = mult;
    notifyListeners();
  }

  void toggleLiveClock() {
    if (_isClockRunning) {
      _accumulatedSeconds = liveElapsedSeconds;
      _clockStartedAt = null;
      _isClockRunning = false;
      _liveTimer?.cancel();
    } else {
      _clockStartedAt = DateTime.now();
      _isClockRunning = true;
      _liveTimer?.cancel();
      _liveTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void resetLiveClock() {
    _liveTimer?.cancel();
    _isClockRunning = false;
    _clockStartedAt = null;
    _accumulatedSeconds = 0;
    notifyListeners();
  }

  double finishAndSaveLiveClockToSelectedDate(DateTime targetDate) {
    final secs = liveElapsedSeconds;
    final hours = secs < 180 ? 1.0 : ((secs / 3600.0) * 4).round() / 4.0;
    final existing = entryForDate(targetDate);
    upsertEntry(
      existing.copyWith(
        overtimeHours: existing.overtimeHours + hours,
        multiplier: _liveMultiplier,
        note: existing.note.isEmpty
            ? 'Canlı sayaç kaydı'
            : '${existing.note} • Canlı sayaç',
      ),
      celebrate: true,
    );
    resetLiveClock();
    return hours;
  }

  // Excel Uyumlu UTF-8 CSV Puantaj Çıktısı (Muhasebe ve İK için birebir!)
  String exportPeriodCsvForExcel() {
    final summary = currentSummary;
    final hourly = _settings.hourlyNetRate;
    final buffer = StringBuffer();
    // UTF-8 BOM + Noktalı virgül ayırıcı (Türkiye Excel standardı!)
    buffer.write('\uFEFF');
    buffer.writeln(
        'Tarih;İş Yeri;Vardiya;Fazla Mesai (Saat);Katsayı;Mesai Tutarı (TL);Ek Prim (TL);Resmi Tatil;Not');

    DateTime cursor = summary.periodStart;
    while (!cursor.isAfter(summary.periodEnd)) {
      final key = PayrollEngine2027.formatDateKey(cursor);
      final e = entries[key];
      final holiday = PayrollEngine2027.getHoliday(cursor, _remoteHolidays);
      if (e != null && e.hasAnyActivity) {
        final otPay = e.overtimeHours * hourly * e.multiplier;
        final cleanNote = e.note.replaceAll(';', ',');
        buffer.writeln(
          '$key;${_settings.activeWorkplace.name};${e.shift.label};'
          '${e.overtimeHours.toStringAsFixed(2)};${e.multiplier.toStringAsFixed(2)};'
          '${otPay.toStringAsFixed(2)};${e.bonusAmount.toStringAsFixed(2)};'
          '${holiday != null && e.holidayWorked ? holiday.name : "-"};$cleanNote',
        );
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    buffer.writeln('');
    buffer.writeln(
        'ÖZET;${_settings.fullName};Çalışılan: ${summary.workedDays} Gün;'
        'Toplam Mesai: ${summary.overtimeHours.toStringAsFixed(1)}s;;'
        'Ek Kazanç: ${summary.totalExtraEarnings.toStringAsFixed(2)} TL;'
        'Net Ele Geçen: ${summary.netTakeHome.toStringAsFixed(2)} TL;;');
    return buffer.toString();
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'Mesai & Maaş 2027',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': _settings.toJson(),
      'entries': _allEntries.map((k, v) => MapEntry(k, v.toJson())),
    });
  }

  bool importBackupJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      if (decoded['settings'] != null) {
        _settings =
            UserSettings.fromJson(decoded['settings'] as Map<String, dynamic>);
      }
      if (decoded['entries'] != null) {
        final map = decoded['entries'] as Map<String, dynamic>;
        _allEntries.clear();
        map.forEach((_, value) {
          final e = DayWorkEntry.fromJson(value as Map<String, dynamic>);
          _allEntries[_storageKey(e.workplaceId, e.dateKey)] = e;
        });
      }
      _celebrationSignal++;
      notifyListeners();
      unawaited(_persistSettings());
      unawaited(_persistEntries());
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }
}
