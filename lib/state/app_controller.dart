import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/work_models.dart';
import '../services/live_data_service.dart';
import '../services/occupation_matcher.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../theme/app_themes.dart';

class AppController extends ChangeNotifier {
  static const String _kSettingsKey = 'mesai_2027_settings_v3';
  static const String _kEntriesKey = 'mesai_2027_entries_v3';
  static const String _kMarketKey = 'mesai_2027_market_v3';
  static const String _kLiveClockKey = 'mesai_2027_live_clock_v3';
  static const String _kReviewPromptedKey = 'mesai_2027_review_prompted_v1';
  static const String _kExportCountKey = 'mesai_2027_export_count_v1';
  static const String storeDownloadUrl =
      'https://play.google.com/store/apps/details?id=com.mesaimaas.mesai_maas_2027';

  UserSettings _settings = const UserSettings();
  final Map<String, DayWorkEntry> _allEntries = {};
  LiveMarketSnapshot _market = LiveMarketSnapshot.fallback();
  Map<String, PublicHolidayInfo> _remoteHolidays = {};
  bool _isSyncingLive = false;
  bool _reviewPrompted = false;
  int _successfulExportCount = 0;

  int _selectedYear = 2027;
  int _selectedMonth = 1;

  // Kalıcı (Persistent) Canlı Mesai Kronometresi
  Timer? _liveTimer;
  Timer? _scheduledAlarmTimer;
  bool _isClockRunning = false;
  DateTime? _clockStartedAt;
  int _accumulatedSeconds = 0;
  double _liveMultiplier = 1.5;

  // Onay sinyali, üst bildirim kapsülü, tema canlı önizleme ve kampanya kontrolleri
  int _celebrationSignal = 0;
  int _notificationSignal = 0;
  String? _lastNotificationTitle;
  String? _lastNotificationBody;
  int _interactionCounter = 0;
  bool _discountBannerDismissed = false;
  bool _sponsoredCardDismissed = false;
  int _advisorIndex = 0;
  String? _previewThemeId;
  Timer? _previewThemeTimer;

  UserSettings get settings => _settings;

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
  int get notificationSignal => _notificationSignal;
  String? get lastNotificationTitle => _lastNotificationTitle;
  String? get lastNotificationBody => _lastNotificationBody;
  bool get discountBannerDismissed => _discountBannerDismissed;
  bool get sponsoredCardDismissed => _sponsoredCardDismissed;
  int get advisorIndex => _advisorIndex;

  // Sadece kullanıcı birkaç işlem yaptıktan sonra sade şekilde görünür (ilk açılışta ekranı boğmaz)
  bool get shouldShowFlashDiscount =>
      !_settings.hasActivePro &&
      !_discountBannerDismissed &&
      _interactionCounter >= 2;

  bool get isEnglish => _settings.languageCode == 'en';
  String trEn(String tr, String en) => isEnglish ? en : tr;

  bool get isPreviewingProTheme =>
      _previewThemeId != null && !_settings.hasActivePro;

  AppThemePreset get currentTheme {
    if (_previewThemeId != null) {
      return AppThemes.byId(_previewThemeId!);
    }
    final preset = AppThemes.byId(_settings.themeId);
    if (preset.isProTheme && !_settings.hasActivePro) {
      return AppThemes.presets.first;
    }
    return preset;
  }

  /// Ücretsiz kullanıcıların Gece Siyahı (PRO) temasını 15 saniye boyunca canlı deneyimlemesini sağlar
  void startProDarkThemePreview({int seconds = 15}) {
    _previewThemeTimer?.cancel();
    _previewThemeId = 'night_oled_dark';
    notifyListeners();
    _previewThemeTimer = Timer(Duration(seconds: seconds), () {
      _previewThemeId = null;
      notifyListeners();
    });
  }

  void endThemePreview() {
    _previewThemeTimer?.cancel();
    if (_previewThemeId != null) {
      _previewThemeId = null;
      notifyListeners();
    }
  }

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

  // Akıllı 5 Yıldız Geri Bildirim Tetikleyicisi: En az 5 vardiya/mesai kaydı VEYA ilk başarılı dışa aktarım
  bool get hasPromptedReview => _reviewPrompted;
  int get successfulExportCount => _successfulExportCount;
  bool get shouldTriggerSmartReviewPrompt =>
      !_reviewPrompted &&
      (entries.length >= 5 || _successfulExportCount >= 1);

  void markExportSucceeded() {
    _successfulExportCount++;
    notifyListeners();
    unawaited(_persistReviewMeta());
  }

  void markReviewPromptShown() {
    if (_reviewPrompted) return;
    _reviewPrompted = true;
    notifyListeners();
    unawaited(_persistReviewMeta());
  }

  Future<void> _persistReviewMeta() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kReviewPromptedKey, _reviewPrompted);
      await prefs.setInt(_kExportCountKey, _successfulExportCount);
    } catch (_) {}
  }

  /// PRO Yıllık Toplu Özet Raporu (12 Aylık Tek Kaynaklı Hesaplama)
  List<({int month, String monthName, MonthlySummary summary})>
      calculateAnnualSummaries(int year) {
    final activeEntries = entries;
    return [
      for (int m = 1; m <= 12; m++)
        (
          month: m,
          monthName: PayrollEngine2027.turkishMonths[m - 1],
          summary: PayrollEngine2027.calculatePeriodSummary(
            year: year,
            month: m,
            settings: _settings,
            entries: activeEntries,
            remoteHolidays: _remoteHolidays,
          ),
        ),
    ];
  }

  void _syncAndroidHomeWidget() {
    final sum = currentSummary;
    final today = _activeTargetDay();
    final todayShift = PayrollEngine2027.resolveEffectiveShift(
      today,
      entries[PayrollEngine2027.formatDateKey(today)],
      _settings.workMode,
      remoteHolidays: _remoteHolidays,
    );
    final netFormatted =
        '${sum.netTakeHome.toStringAsFixed(0)} ₺ Net • ${sum.workedDays} Gün';
    final sub =
        'Bugün: ${todayShift.label} (${todayShift.hoursRange}) • +${sum.overtimeHours.toStringAsFixed(1)}s Mesai';
    unawaited(
      PlatformBridge.syncAndroidHomeWidget(
        title: netFormatted,
        subtitle: sub,
      ),
    );
  }

  MonthlySummary get currentSummary => PayrollEngine2027.calculatePeriodSummary(
        year: _selectedYear,
        month: _selectedMonth,
        settings: _settings,
        entries: entries,
        remoteHolidays: _remoteHolidays,
      );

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
        monthlyDeductions: wp.id == _settings.activeWorkplaceId
            ? _settings.monthlyDeductions
            : 0,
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
      final rawSettings = prefs.getString(_kSettingsKey);
      if (rawSettings != null) {
        _settings = UserSettings.decode(rawSettings);
      }

      final rawEntries = prefs.getString(_kEntriesKey);
      if (rawEntries != null) {
        final decoded = jsonDecode(rawEntries) as Map<String, dynamic>;
        _allEntries.clear();
        decoded.forEach((_, value) {
          final entry = DayWorkEntry.fromJson(value as Map<String, dynamic>);
          _allEntries[_storageKey(entry.workplaceId, entry.dateKey)] = entry;
        });
      }

      final rawMarket = prefs.getString(_kMarketKey);
      if (rawMarket != null) {
        _market = LiveMarketSnapshot.fromJson(
          jsonDecode(rawMarket) as Map<String, dynamic>,
        );
      }
      _reviewPrompted = prefs.getBool(_kReviewPromptedKey) ?? false;
      _successfulExportCount = prefs.getInt(_kExportCountKey) ?? 0;

      // Uygulama kapatılmış olsa bile canlı kronometreyi kaldığı saniyeden kurtar!
      final rawClock = prefs.getString(_kLiveClockKey);
      if (rawClock != null) {
        final cMap = jsonDecode(rawClock) as Map<String, dynamic>;
        _isClockRunning = (cMap['isRunning'] as bool?) ?? false;
        _accumulatedSeconds = (cMap['accumulatedSeconds'] as int?) ?? 0;
        _liveMultiplier =
            (cMap['liveMultiplier'] as num?)?.toDouble() ?? 1.5;
        final startedIso = cMap['clockStartedAt'] as String?;
        if (_isClockRunning && startedIso != null) {
          _clockStartedAt = DateTime.tryParse(startedIso);
          _startUiTicker();
        }
      }
    } catch (_) {
      // İlk açılış temiz 0 TL ve boş takvim ile başlar
    }
    notifyListeners();
    unawaited(refreshLiveInternetData());
  }

  Future<void> _persistLiveClock() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kLiveClockKey,
        jsonEncode({
          'isRunning': _isClockRunning,
          'clockStartedAt': _clockStartedAt?.toIso8601String(),
          'accumulatedSeconds': _accumulatedSeconds,
          'liveMultiplier': _liveMultiplier,
        }),
      );
    } catch (_) {}
  }

  void _startUiTicker() {
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      notifyListeners();
    });
  }

  /// Gerçek Sistem Bildirimi (Masaüstü/Mobil Bildirim + Ses + Üst Bildirim Kapsülü)
  Future<bool> dispatchRealNotification({
    required String title,
    required String body,
    bool playSound = true,
  }) async {
    _lastNotificationTitle = title;
    _lastNotificationBody = body;
    _notificationSignal++;
    notifyListeners();

    return PlatformBridge.sendSystemNotification(
      title: title,
      body: body,
      playChime: playSound,
    );
  }

  /// Kullanıcının gerçek zamanlı vardiya alarmını 5 saniye sonrasına kurup test edebilmesi
  Future<void> scheduleRealShiftReminderCountdown({int seconds = 5}) async {
    await PlatformBridge.requestNotificationPermission();
    _lastNotificationTitle = trEn(
      'Vardiya Alarmı Kuruldu ($seconds sn)',
      'Shift Alarm Armed ($seconds sec)',
    );
    _lastNotificationBody = trEn(
      'Tarayıcıyı arka plana alsanız dahi sistem bildirimi ve sesli uyarı gönderilecek.',
      'A real OS/browser push notification with chime will fire shortly.',
    );
    _notificationSignal++;
    notifyListeners();

    _scheduledAlarmTimer?.cancel();
    _scheduledAlarmTimer = Timer(Duration(seconds: seconds), () {
      final todayEntry = entryForDate(_activeTargetDay());
      final shiftName = todayEntry.shift == ShiftType.none
          ? trEn('Gündüz Vardiyası (08:00)', 'Morning Shift (08:00)')
          : '${todayEntry.shift.label} (${todayEntry.shift.hoursRange})';
      dispatchRealNotification(
        title: trEn(
          'Mesai & Maaş • Vardiya Hatırlatıcı',
          'Shift & Pay Vault • Shift Reminder',
        ),
        body: trEn(
          '$shiftName başlangıcına ${_settings.alarmMinutesBeforeShift} dk kaldı. Canlı mesai sayacını başlatmayı unutmayın.',
          '$shiftName starts in ${_settings.alarmMinutesBeforeShift} min. Tap to start your live accrual timer.',
        ),
        playSound: true,
      );
    });
  }

  /// Yalnızca kullanıcı kurulumda "Örnek veriyle göz at" seçeneğine basarsa örnek veri yükler
  void loadSampleDemoData() {
    updateSettings(
      _settings.copyWith(
        fullName: 'Örnek Çalışan',
        occupation: OccupationType.factory,
        customOccupationLabel: '',
        workMode: WorkMode.shiftWorker,
        baseNetSalary: 44500.0,
        dailyWage: 1483.0,
        monthlyAllowances: 4200.0,
        hasCompletedOnboarding: true,
      ),
      protectHistoryOnRaise: false,
    );
    _seedDemoDataFor2027();
    notifyListeners();
    unawaited(_persistEntries());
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

  void updateSettings(UserSettings next, {bool protectHistoryOnRaise = true}) {
    Map<String, double> updatedHistory = Map<String, double>.from(
      next.monthlySalaryHistory,
    );
    // Maaşa zam geldiğinde veya güncellendiğinde önceki ayların saatlik/baz maaşını koru
    if (protectHistoryOnRaise &&
        (next.baseNetSalary - _settings.baseNetSalary).abs() >= 1.0) {
      for (int m = 1; m < _selectedMonth; m++) {
        final key = '$_selectedYear-${m.toString().padLeft(2, '0')}';
        updatedHistory.putIfAbsent(key, () => _settings.baseNetSalary);
      }
    }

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

    _settings = next.copyWith(
      workplaces: updatedWorkplaces,
      monthlySalaryHistory: updatedHistory,
    );
    notifyListeners();
    unawaited(_persistSettings());
    _syncAndroidHomeWidget();
  }

  void applyOccupationPreset(
    OccupationType occ, {
    bool applySuggestedBreak = false,
    bool notify = true,
  }) {
    updateSettings(
      _settings.copyWith(
        occupation: occ,
        customOccupationLabel: '',
        jobTitle: occ.label,
        workMode: occ.defaultWorkMode,
        payCutoffDay: occ.defaultCutoffDay,
        monthlyStandardHours: occ.defaultMonthlyHours,
        weekdayMultiplier: occ.defaultWeekdayMult,
        nightShiftBonusPercent: occ.defaultNightBonusPercent,
        autoDeductBreakMinutes: applySuggestedBreak
            ? occ.suggestedBreakMinutes
            : _settings.autoDeductBreakMinutes,
      ),
      protectHistoryOnRaise: false,
    );
    _celebrationSignal++;
    notifyListeners();
    if (notify) {
      unawaited(dispatchRealNotification(
        title: trEn(
          '${occ.label} Profili Uygulandı',
          '${occ.label} Preset Applied',
        ),
        body: occ.shortRuleNote,
      ));
    }
  }

  void addCustomPayrollItem({
    required String title,
    required double amount,
    required bool isDeduction,
  }) {
    if (title.trim().isEmpty || amount <= 0) return;
    final item = CustomPayrollItem(
      id: 'ci_${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      amount: amount,
      isDeduction: isDeduction,
    );
    updateSettings(
      _settings.copyWith(customItems: [..._settings.customItems, item]),
      protectHistoryOnRaise: false,
    );
  }

  void removeCustomPayrollItem(String id) {
    updateSettings(
      _settings.copyWith(
        customItems:
            _settings.customItems.where((item) => item.id != id).toList(),
      ),
      protectHistoryOnRaise: false,
    );
  }

  void lockSelectedMonthSalary() {
    final key =
        '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}';
    final updated =
        Map<String, double>.from(_settings.monthlySalaryHistory);
    updated[key] = _settings.baseNetSalary;
    updateSettings(
      _settings.copyWith(monthlySalaryHistory: updated),
      protectHistoryOnRaise: false,
    );
    unawaited(dispatchRealNotification(
      title: trEn('Dönem Maaşı Kilitlendi', 'Period Salary Locked'),
      body: trEn(
        '$key dönemi ${ _settings.baseNetSalary.toStringAsFixed(0)} ₺ baz maaşla arşivlendi. Gelecek zamlar bu ayı etkilemez.',
        '$key archived at ${_settings.baseNetSalary.toStringAsFixed(0)} ₺. Future raises won\'t alter this month.',
      ),
    ));
  }

  void toggleDashboardWidget(String widgetId) {
    final current = List<String>.from(_settings.enabledDashboardWidgets);
    if (current.contains(widgetId)) {
      if (current.length <= 1) return;
      current.remove(widgetId);
    } else {
      current.add(widgetId);
    }
    updateSettings(
      _settings.copyWith(enabledDashboardWidgets: current),
      protectHistoryOnRaise: false,
    );
  }

  void executeAdvisorQuickAction(String actionId) {
    switch (actionId) {
      case 'set_cutoff_15':
        updateSettings(
          _settings.copyWith(payCutoffDay: 15),
          protectHistoryOnRaise: false,
        );
        unawaited(dispatchRealNotification(
          title: trEn('Kesim Günü Güncellendi', 'Cutoff Day Updated'),
          body: trEn(
            'Hesap kesim gününüz Ayın 15\'i olarak otomatik ayarlandı.',
            'Payroll cutoff automatically set to the 15th of each month.',
          ),
        ));
        break;
      case 'enable_break_30':
        updateSettings(
          _settings.copyWith(autoDeductBreakMinutes: 30),
          protectHistoryOnRaise: false,
        );
        unawaited(dispatchRealNotification(
          title: trEn('30dk Otomatik Mola Açıldı', '30m Auto-Break Enabled'),
          body: trEn(
            '3 saat ve üzeri fazla mesailerde 30 dk ara dinlenmesi otomatik düşülecek.',
            '30 minutes break will be automatically deducted on 3h+ overtime shifts.',
          ),
        ));
        break;
      case 'add_meal_exemption':
        addCustomPayrollItem(
          title: trEn('Yemek Kartı (2027 İstisna)', 'Meal Card (Tax-Exempt)'),
          amount: 4500.0,
          isDeduction: false,
        );
        unawaited(dispatchRealNotification(
          title: trEn('Yemek Desteği Eklendi', 'Meal Allowance Added'),
          body: trEn(
            '+4.500 ₺ vergiden muaf yemek kartı kalemi hakedişinize eklendi.',
            '+4,500 ₺ tax-exempt meal card added to your monthly items.',
          ),
        ));
        break;
      case 'lock_month_salary':
        lockSelectedMonthSalary();
        break;
    }
    _celebrationSignal++;
    notifyListeners();
  }

  /// Kullanıcının serbest yazdığı mesleği analiz edip en uygun sektör kurallarını otomatik uygular
  ({OccupationType occupation, String reason}) applyCustomProfessionText(
    String customLabel, {
    bool notify = true,
  }) {
    final trimmed = customLabel.trim();
    final match = OccupationMatcher.matchCustomProfession(trimmed);
    final occ = match.occupation;
    updateSettings(
      _settings.copyWith(
        occupation: occ,
        customOccupationLabel: trimmed,
        workMode: occ.defaultWorkMode,
        payCutoffDay: occ.defaultCutoffDay,
        monthlyStandardHours: occ.defaultMonthlyHours,
        weekdayMultiplier: occ.defaultWeekdayMult,
        nightShiftBonusPercent: occ.defaultNightBonusPercent,
        autoDeductBreakMinutes: occ.suggestedBreakMinutes,
      ),
      protectHistoryOnRaise: false,
    );
    if (notify) {
      unawaited(dispatchRealNotification(
        title: trEn(
          'Mesleğine Göre Kurallar Ayarlandı',
          'Sector Rules Auto-Configured',
        ),
        body: '${trimmed.isEmpty ? occ.label : trimmed} • ${match.reason}',
      ));
    }
    return match;
  }

  /// Çoklu personel içeren OCR çizelge metninde personel satırlarını otomatik algılar
  List<({String name, String rawRow})> extractRosterRowsFromOcrText(
    String rawOcrText,
  ) {
    final lines = rawOcrText
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final rows = <({String name, String rawRow})>[];
    final nameRowRegex = RegExp(
      r'^([A-Za-zÇĞİÖŞÜçğıöşü]{2,}(?:\s+[A-Za-zÇĞİÖŞÜçğıöşü\.]{2,}){0,3})\s*[:|\-\t]+\s*(.+)$',
    );
    for (final line in lines) {
      final m = nameRowRegex.firstMatch(line);
      if (m != null) {
        final name = m.group(1)!.trim();
        final rest = m.group(2)!.trim();
        final upperName = name.toUpperCase();
        // Tarih başlığı veya tek harfli kod satırlarını personel adı sanma
        if (upperName == 'TARIH' ||
            upperName == 'GUN' ||
            upperName == 'AD SOYAD' ||
            upperName == 'PERSONEL' ||
            name.length < 3) {
          continue;
        }
        // Satırın geri kalanında en az 3 vardiya kodu/saat tokenı olmalı
        final tokens = rest
            .split(RegExp(r'[\s,;|]+'))
            .where((t) => t.isNotEmpty)
            .toList();
        if (tokens.length >= 3) {
          rows.add((name: name, rawRow: rest));
        }
      }
    }
    return rows;
  }

  /// Fotoğraftan / OCR metninden gün-gün vardiya çizelgesi ayrıştırıcı motoru
  /// Ayın tüm günlerini (1..daysInMonth) döner; okunamayan/belirsiz günleri [uncertain] = true işaretler.
  List<({int day, ShiftType shift, double overtime, bool uncertain})>
      parseScheduleFromOcrText(
    String rawOcrText, {
    int? year,
    int? month,
  }) {
    final y = year ?? _selectedYear;
    final m = month ?? _selectedMonth;
    final daysInMonth = DateTime(y, m + 1, 0).day;
    final cleaned = rawOcrText.trim();
    final parsedByDay =
        <int, ({ShiftType shift, double overtime, bool uncertain})>{};

    String normAscii(String input) {
      return input
          .replaceAll('İ', 'I')
          .replaceAll('ı', 'I')
          .replaceAll('i', 'I')
          .replaceAll('ğ', 'G')
          .replaceAll('Ğ', 'G')
          .replaceAll('ü', 'U')
          .replaceAll('Ü', 'U')
          .replaceAll('ş', 'S')
          .replaceAll('Ş', 'S')
          .replaceAll('ö', 'O')
          .replaceAll('Ö', 'O')
          .replaceAll('ç', 'C')
          .replaceAll('Ç', 'C')
          .toUpperCase();
    }

    ShiftType? matchShiftToken(String token) {
      final u = normAscii(token).replaceAll(RegExp(r'[()\[\]]'), '');
      if (u.isEmpty) return null;
      if (u.contains('24S') ||
          u.contains('NOB') ||
          u == '24' ||
          u.contains('08-08') ||
          u.contains('8-8') ||
          u.contains('08:00-08:00')) {
        return ShiftType.watch24;
      }
      if (u.contains('YIL') || u == 'YI' || u.contains('ANNUAL')) {
        return ShiftType.annualLeave;
      }
      if (u.contains('RAP') || u == 'RP' || u == 'R' || u.contains('SICK')) {
        return ShiftType.sickLeave;
      }
      if (u.contains('IZIN') ||
          u.contains('OFF') ||
          u.contains('TAT') ||
          u.contains('HAFTA') ||
          u == 'HT' ||
          u == 'I' ||
          u == 'IZ' ||
          u == 'X' ||
          u == '-') {
        return ShiftType.off;
      }
      if (u.contains('GECE') ||
          u.contains('NIGHT') ||
          u.contains('00:00') ||
          u.contains('24:00') ||
          u.contains('23:00') ||
          u.contains('24-8') ||
          u.contains('24-08') ||
          u.contains('23-07') ||
          u.contains('23-7') ||
          u.contains('00-08') ||
          u.contains('20-08') ||
          u.contains('20:00-08:00') ||
          u.contains('3.VAR') ||
          u == 'V3' ||
          u == 'N' ||
          u == 'C') {
        return ShiftType.night;
      }
      if (u.contains('AKS') ||
          u.contains('16:00') ||
          u.contains('15:00') ||
          u.contains('14:00') ||
          u.contains('16-24') ||
          u.contains('16-00') ||
          u.contains('15-23') ||
          u.contains('2.VAR') ||
          u == 'V2' ||
          u == 'A' ||
          u == 'B') {
        return ShiftType.evening;
      }
      if (u.contains('GUN') ||
          u.contains('SAB') ||
          u.contains('08:00') ||
          u.contains('07:00') ||
          u.contains('8-16') ||
          u.contains('08-16') ||
          u.contains('07-15') ||
          u.contains('7-15') ||
          u.contains('08-18') ||
          u.contains('08-20') ||
          u.contains('08:00-20:00') ||
          u.contains('1.VAR') ||
          u == 'V1' ||
          u == 'G' ||
          u == 'S' ||
          u == 'M') {
        return ShiftType.morning;
      }
      return null;
    }

    double extractOvertime(String raw) {
      final norm = normAscii(raw);
      final plusMatch =
          RegExp(r'\+(\d+(?:[.,]\d+)?)\s*S?').firstMatch(norm);
      if (plusMatch != null) {
        return double.tryParse(plusMatch.group(1)!.replaceAll(',', '.')) ??
            0.0;
      }
      final fmMatch = RegExp(r'FM\s*[:=]?\s*(\d+(?:[.,]\d+)?)').firstMatch(norm);
      if (fmMatch != null) {
        return double.tryParse(fmMatch.group(1)!.replaceAll(',', '.')) ?? 0.0;
      }
      if (norm.contains('FM')) return 2.0;
      return 0.0;
    }

    // 1) Satır bazlı "01.01 Pzt Gündüz +2" veya "1: 08-16 FM3" eşleşmesi
    final lines = cleaned
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    final lineDayRegex = RegExp(
        r'^(\d{1,2})(?:[./-]\d{1,2}(?:[./-]\d{2,4})?)?\b[\s.:\-|/]*(.+)$');
    for (final line in lines) {
      final match = lineDayRegex.firstMatch(line);
      if (match != null) {
        final d = int.tryParse(match.group(1) ?? '');
        final rest = match.group(2) ?? '';
        if (d != null && d >= 1 && d <= daysInMonth) {
          ShiftType? found;
          for (final tok in rest.split(RegExp(r'[\s,;|]+'))) {
            if (tok.startsWith('+') || normAscii(tok).startsWith('FM')) {
              continue;
            }
            found = matchShiftToken(tok);
            if (found != null) break;
          }
          found ??= matchShiftToken(rest);
          if (found != null) {
            parsedByDay[d] = (
              shift: found,
              overtime: extractOvertime(rest),
              uncertain: false,
            );
          }
        }
      }
    }

    // 2) Yatay tablo / kısa kod dizisi ("G G A A N N İ İ ...")
    if (parsedByDay.isEmpty) {
      final seq = <({ShiftType shift, double overtime})>[];
      for (final tok in cleaned.split(RegExp(r'[\s,;|\t]+'))) {
        if (tok.isEmpty) continue;
        final ot = extractOvertime(tok);
        if (ot > 0 && seq.isNotEmpty && matchShiftToken(tok) == null) {
          final prev = seq.removeLast();
          seq.add((shift: prev.shift, overtime: prev.overtime + ot));
          continue;
        }
        if (int.tryParse(tok) != null && tok != '24') continue;
        final s = matchShiftToken(tok);
        if (s != null) {
          seq.add((shift: s, overtime: ot));
        }
      }
      if (seq.isNotEmpty) {
        for (int d = 1; d <= daysInMonth; d++) {
          final exact = d <= seq.length;
          final picked = seq[(d - 1) % seq.length];
          parsedByDay[d] = (
            shift: picked.shift,
            overtime: exact ? picked.overtime : 0.0,
            // 15+ gün doğrudan okunduysa kalan günleri belirsiz işaretle, kısa döngüyse (<=10) tüm aya yay
            uncertain: seq.length > 10 && !exact,
          );
        }
      }
    }

    // 3) Eksik kalan günleri (1..daysInMonth) sarı "belirsiz" işaretli taslak olarak tamamla
    final result =
        <({int day, ShiftType shift, double overtime, bool uncertain})>[];
    for (int d = 1; d <= daysInMonth; d++) {
      final item = parsedByDay[d];
      if (item != null) {
        result.add((
          day: d,
          shift: item.shift,
          overtime: item.overtime,
          uncertain: item.uncertain,
        ));
      } else {
        final date = DateTime(y, m, d);
        result.add((
          day: d,
          shift:
              date.weekday >= DateTime.saturday ? ShiftType.off : ShiftType.morning,
          overtime: 0.0,
          uncertain: true,
        ));
      }
    }
    return result;
  }

  void applyVerifiedOcrSchedule(
    List<({int day, ShiftType shift, double overtime, bool uncertain})>
        verifiedDays,
  ) {
    final wpId = _settings.activeWorkplaceId;
    for (final item in verifiedDays) {
      final date = DateTime(_selectedYear, _selectedMonth, item.day);
      final existing = entryForDate(date);
      final key = PayrollEngine2027.formatDateKey(date);
      final holiday = PayrollEngine2027.getHoliday(date, _remoteHolidays);
      final mult = holiday != null
          ? _settings.holidayMultiplier
          : (date.weekday >= DateTime.saturday
              ? _settings.weekendMultiplier
              : _settings.weekdayMultiplier);
      _allEntries[_storageKey(wpId, key)] = existing.copyWith(
        workplaceId: wpId,
        shift: item.shift,
        overtimeHours: item.overtime > 0 ? item.overtime : existing.overtimeHours,
        multiplier: mult,
      );
    }
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistEntries());
    unawaited(dispatchRealNotification(
      title: trEn(
        'Çizelge Takvime Aktarıldı',
        'Photo Roster Applied to Calendar',
      ),
      body: trEn(
        '${verifiedDays.length} günlük doğrulanmış vardiya planınız 2027 takvimine işlendi.',
        '${verifiedDays.length} verified shift entries imported into your calendar.',
      ),
    ));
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
        fullName:
            fullName.trim().isEmpty ? _settings.fullName : fullName.trim(),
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
    final cutoffLabel = payCutoffDay == 1 ? 'Ayın 1\'i' : 'Ayın $payCutoffDay\'i';
    unawaited(dispatchRealNotification(
      title: trEn('Kişisel Bordro Profili Hazır', 'Personal Payroll Ready'),
      body: trEn(
        '${_settings.effectiveOccupationLabel} • ${workMode.title} • Hesap kesim: $cutoffLabel',
        '${_settings.effectiveOccupationLabel} • ${workMode.title} • Cutoff: Day $payCutoffDay',
      ),
    ));
  }

  void setTheme(String themeId) {
    _settings = _settings.copyWith(themeId: themeId);
    notifyListeners();
    unawaited(_persistSettings());
  }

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

  void activatePro({bool lifetimeOrSub = true}) {
    _settings = _settings.copyWith(isPro: lifetimeOrSub);
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistSettings());
  }

  void activateLifetimeAdFree({bool enabled = true}) {
    _settings = _settings.copyWith(adsRemovedLifetime: enabled);
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistSettings());
  }

  /// Ödüllü video izleyen kullanıcıya 1 seferlik filigransız PDF / Excel / PNG hakkı tanımla
  void grantOneWatermarkFreeExport() {
    _settings = _settings.copyWith(
      freeWatermarkFreeExports: _settings.freeWatermarkFreeExports + 1,
    );
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistSettings());
  }

  /// Tek seferlik filigransız çıktı hakkını kullan (PRO aktifse hak harcamaz)
  bool consumeWatermarkFreeExportIfAvailable() {
    if (_settings.hasActivePro) return true;
    if (_settings.freeWatermarkFreeExports <= 0) return false;
    _settings = _settings.copyWith(
      freeWatermarkFreeExports: _settings.freeWatermarkFreeExports - 1,
    );
    notifyListeners();
    unawaited(_persistSettings());
    return true;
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

  List<double> get currentPeriodSparkline {
    final summary = currentSummary;
    final totalDays =
        summary.periodEnd.difference(summary.periodStart).inDays + 1;
    final dailyBase = summary.baseEarnings / (totalDays <= 0 ? 30 : totalDays);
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
      final idx = ((i / 9.0) * (dailyTotals.length - 1))
          .round()
          .clamp(0, dailyTotals.length - 1);
      sampled.add(dailyTotals[idx]);
    }
    return sampled;
  }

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
    final earned = addHours * _settings.hourlyNetRate * mult;
    upsertEntry(
      existing.copyWith(
        overtimeHours: existing.overtimeHours + addHours,
        multiplier: mult,
        holidayWorked: holiday != null,
      ),
      celebrate: true,
    );
    unawaited(dispatchRealNotification(
      title: trEn(
        '+${addHours.toStringAsFixed(0)} Saat Mesai İşlendi',
        '+${addHours.toStringAsFixed(0)}h Overtime Credited',
      ),
      body: trEn(
        'Dönem hakedişinize +${earned.toStringAsFixed(0)} ₺ eklendi.',
        '+${earned.toStringAsFixed(0)} ₺ added to your net period payout.',
      ),
    ));
  }

  void addCashAdvanceDeduction(double advanceAmount) {
    if (advanceAmount <= 0) return;
    updateSettings(
      _settings.copyWith(
        monthlyDeductions: _settings.monthlyDeductions + advanceAmount,
      ),
    );
    unawaited(dispatchRealNotification(
      title: trEn('Maaş Avansı Kaydedildi', 'Cash Advance Recorded'),
      body: trEn(
        '-${advanceAmount.toStringAsFixed(0)} ₺ dönem sonu net bakiyeden düşüldü.',
        '-${advanceAmount.toStringAsFixed(0)} ₺ deducted from period payout.',
      ),
    ));
  }

  /// Bugün, Sıradaki Vardiya, Sıradaki İzin ve Ay Dağılımı Özeti
  ({
    String greeting,
    ShiftType todayShift,
    String todayText,
    String nextShiftText,
    String nextOffText,
    int morningCount,
    int eveningCount,
    int nightCount,
    int offCount,
  }) get shiftGlanceSummary {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? trEn('Günaydın', 'Good morning')
        : (hour < 18
            ? trEn('İyi çalışmalar', 'Good afternoon')
            : trEn('İyi akşamlar', 'Good evening'));

    final now = DateTime.now();
    final isViewingCurrentCalendarMonth =
        now.year == _selectedYear && now.month == _selectedMonth;
    final todayDate = isViewingCurrentCalendarMonth
        ? DateTime(_selectedYear, _selectedMonth, now.day)
        : DateTime(_selectedYear, _selectedMonth, 1);
    final periodSummary = currentSummary;

    ShiftType effectiveShift(DateTime d) {
      return PayrollEngine2027.resolveEffectiveShift(
        d,
        entries[PayrollEngine2027.formatDateKey(d)],
        _settings.workMode,
        remoteHolidays: _remoteHolidays,
      );
    }

    final todayS = effectiveShift(todayDate);
    final todayHoliday = PayrollEngine2027.getHoliday(todayDate, _remoteHolidays);
    final todayEntry = entryForDate(todayDate);
    final todayOt = todayEntry.overtimeHours > 0
        ? ' (+${todayEntry.overtimeHours.toStringAsFixed(1)}s)'
        : '';
    final todayLabel = (todayS == ShiftType.off &&
            todayHoliday != null &&
            !todayHoliday.isHalfDay &&
            todayEntry.shift == ShiftType.none)
        ? trEn('Resmi Tatil', 'Public Holiday')
        : todayS.label;
    final todayText = '$todayLabel • ${todayS.hoursRange}$todayOt';

    String nextShiftText = trEn('Planlı vardiya yok', 'No upcoming shift');
    for (int i = 1; i <= 14; i++) {
      final cand = todayDate.add(Duration(days: i));
      final s = effectiveShift(cand);
      if (s.isWorkingDay) {
        final dayLbl = (i == 1 && isViewingCurrentCalendarMonth)
            ? trEn('Yarın', 'Tomorrow')
            : PayrollEngine2027.formatShortDateRange(cand, cand);
        nextShiftText = '$dayLbl • ${s.label}';
        break;
      }
    }

    String nextOffText = trEn('Hafta sonu dinlenme', 'Weekend rest');
    for (int i = 1; i <= 21; i++) {
      final cand = todayDate.add(Duration(days: i));
      final s = effectiveShift(cand);
      if (!s.isWorkingDay) {
        int streak = 1;
        while (streak < 7 &&
            !effectiveShift(cand.add(Duration(days: streak))).isWorkingDay) {
          streak++;
        }
        final endD = cand.add(Duration(days: streak - 1));
        final rangeText = PayrollEngine2027.formatShortDateRange(cand, endD);
        if (streak > 1) {
          nextOffText = '$rangeText • $streak ${trEn("Gün", "Days")}';
        } else {
          final singleLbl = (i == 1 && isViewingCurrentCalendarMonth)
              ? trEn('Yarın', 'Tomorrow')
              : rangeText;
          nextOffText = '$singleLbl • 1 ${trEn("Gün", "Day")}';
        }
        break;
      }
    }

    // Tek Merkezi Kaynak (Single Source of Truth): Dönem gün sayıları doğrudan currentSummary'den okunur!
    return (
      greeting: greeting,
      todayShift: todayS,
      todayText: todayText,
      nextShiftText: nextShiftText,
      nextOffText: nextOffText,
      morningCount: periodSummary.morningCount,
      eveningCount: periodSummary.eveningCount,
      nightCount: periodSummary.nightShiftCount,
      offCount: periodSummary.totalLeaveAndOffDays,
    );
  }

  /// Google Takvim / Apple Takvim / Outlook uyumlu (.ICS) Dışa Aktarım
  String exportMonthIcsForCalendar() {
    final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;
    final buf = StringBuffer();
    buf.writeln('BEGIN:VCALENDAR');
    buf.writeln('VERSION:2.0');
    buf.writeln('PRODID:-//Kuzey Studio//Mesai ve Maas 2027//TR');
    buf.writeln('CALSCALE:GREGORIAN');
    buf.writeln('METHOD:PUBLISH');

    String fmtIcsDate(DateTime d, int h, int m) {
      final y = d.year.toString().padLeft(4, '0');
      final mo = d.month.toString().padLeft(2, '0');
      final da = d.day.toString().padLeft(2, '0');
      final hh = h.toString().padLeft(2, '0');
      final mm = m.toString().padLeft(2, '0');
      return '$y$mo${da}T$hh${mm}00';
    }

    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_selectedYear, _selectedMonth, d);
      final key = PayrollEngine2027.formatDateKey(date);
      final e = entries[key];
      final shift = (e != null && e.shift != ShiftType.none)
          ? e.shift
          : (date.weekday >= DateTime.saturday
              ? ShiftType.off
              : ShiftType.morning);

      if (!shift.isWorkingDay && (e == null || e.overtimeHours <= 0)) {
        continue;
      }

      int sh = 8, sm = 0, eh = 16, em = 0;
      DateTime endDate = date;
      if (shift == ShiftType.evening) {
        sh = 16;
        eh = 23;
        em = 59;
      } else if (shift == ShiftType.night) {
        sh = 0;
        eh = 8;
      } else if (shift == ShiftType.watch24) {
        sh = 8;
        eh = 8;
        endDate = date.add(const Duration(days: 1));
      }

      final otSuffix = (e != null && e.overtimeHours > 0)
          ? ' (+${e.overtimeHours.toStringAsFixed(1)}s Mesai)'
          : '';
      final noteClean =
          (e?.note ?? '').replaceAll('\n', ' ').replaceAll(',', ' ');

      buf.writeln('BEGIN:VEVENT');
      buf.writeln('UID:mesai2027-$key-${_settings.activeWorkplaceId}@kuzeystudio');
      buf.writeln('DTSTAMP:${fmtIcsDate(DateTime.now().toUtc(), 8, 0)}Z');
      buf.writeln('DTSTART:${fmtIcsDate(date, sh, sm)}');
      buf.writeln('DTEND:${fmtIcsDate(endDate, eh, em)}');
      buf.writeln('SUMMARY:${shift.label} Vardiyası$otSuffix');
      buf.writeln(
          'DESCRIPTION:${_settings.activeWorkplace.name} • ${shift.hoursRange}${noteClean.isNotEmpty ? " • $noteClean" : ""}');
      buf.writeln('END:VEVENT');
    }

    buf.writeln('END:VCALENDAR');
    return buf.toString();
  }

  bool downloadMonthIcsFile() {
    final ics = exportMonthIcsForCalendar();
    final monthName = PayrollEngine2027.turkishMonths[_selectedMonth - 1];
    final bytes = Uint8List.fromList(utf8.encode(ics));
    return PlatformBridge.downloadBytesAsFile(
      bytes: bytes,
      fileName: 'Vardiya_${monthName}_$_selectedYear.ics',
      mimeType: 'text/calendar;charset=utf-8',
    );
  }

  String buildFamilyScheduleShareText({bool? forceWatermarkFree}) {
    final cleanShare = forceWatermarkFree ?? _settings.hasActivePro;
    final monthName = PayrollEngine2027.turkishMonths[_selectedMonth - 1];
    final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;
    final glance = shiftGlanceSummary;
    final dayNames = isEnglish
        ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
        : ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

    final buf = StringBuffer();
    buf.writeln(trEn(
      'AYLIK VARDİYA & ÇALIŞMA PLANI — $monthName $_selectedYear',
      'MONTHLY SHIFT & WORK ROSTER — $monthName $_selectedYear',
    ));
    final headerParts = [
      if (_settings.fullName.trim().isNotEmpty) _settings.fullName.trim(),
      _settings.activeWorkplace.name,
    ];
    buf.writeln(headerParts.join(' • '));
    buf.writeln(trEn(
      'Özet: ${glance.morningCount} Gündüz | ${glance.eveningCount} Akşam | ${glance.nightCount} Gece/Nöbet | ${glance.offCount} İzin',
      'Summary: ${glance.morningCount} Day | ${glance.eveningCount} Eve | ${glance.nightCount} Night | ${glance.offCount} Off',
    ));
    buf.writeln('────────────────────────────');
    int listed = 0;
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_selectedYear, _selectedMonth, d);
      final key = PayrollEngine2027.formatDateKey(date);
      final e = entries[key];
      if (e != null && (e.shift != ShiftType.none || e.overtimeHours > 0)) {
        final otTxt = e.overtimeHours > 0
            ? ' (+${e.overtimeHours.toStringAsFixed(1)}s)'
            : '';
        final noteTxt = e.note.isNotEmpty ? ' [${e.note}]' : '';
        final dName = dayNames[date.weekday - 1];
        buf.writeln(
          '${d.toString().padLeft(2, '0')} $monthName $dName  •  ${e.shift.label} (${e.shift.hoursRange})$otTxt$noteTxt',
        );
        listed++;
      }
      if (listed >= 20) break;
    }
    if (listed == 0) {
      buf.writeln(trEn(
        'Hafta içi düzenli çalışma (08:00 - 16:00) • Hafta sonu izin',
        'Standard weekday schedule (08:00 - 16:00) • Weekends off',
      ));
    }
    if (!cleanShare) {
      buf.writeln('────────────────────────────');
      buf.writeln(trEn(
        '[FİLİGRAN] Kuzey Studio • Mesai & Maaş 2027 Standart Sürüm: $storeDownloadUrl',
        '[WATERMARK] Created with Shift & Pay Vault 2027: $storeDownloadUrl',
      ));
    }
    return buf.toString();
  }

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

  // Kalıcı (Disk Destekli) Canlı Kronometre Kontrolleri
  void setLiveMultiplier(double mult) {
    _liveMultiplier = mult;
    notifyListeners();
    unawaited(_persistLiveClock());
  }

  void toggleLiveClock() {
    if (_isClockRunning) {
      _accumulatedSeconds = liveElapsedSeconds;
      _clockStartedAt = null;
      _isClockRunning = false;
      _liveTimer?.cancel();
      unawaited(dispatchRealNotification(
        title: trEn('Mesai Sayacı Duraklatıldı', 'Overtime Timer Paused'),
        body: trEn(
          'Biriken tutar: +${liveEarnedAmount.toStringAsFixed(2)} ₺. Uygulama kapansa da kaydınız korunur.',
          'Accrued so far: +${liveEarnedAmount.toStringAsFixed(2)} ₺. Persisted safely on device.',
        ),
      ));
    } else {
      _clockStartedAt = DateTime.now();
      _isClockRunning = true;
      _startUiTicker();
      unawaited(dispatchRealNotification(
        title:
            trEn('Canlı Mesai Sayacı Başladı', 'Live Overtime Timer Started'),
        body: trEn(
          '${_liveMultiplier}x katsayı ile saniye bazlı hakediş hesaplanıyor. Sekmeyi kapatsanız da arka planda süre korunur.',
          'Accruing at ${_liveMultiplier}x rate. Safe against app close or backgrounding.',
        ),
      ));
    }
    notifyListeners();
    unawaited(_persistLiveClock());
  }

  void resetLiveClock() {
    _liveTimer?.cancel();
    _isClockRunning = false;
    _clockStartedAt = null;
    _accumulatedSeconds = 0;
    notifyListeners();
    unawaited(_persistLiveClock());
  }

  double finishAndSaveLiveClockToSelectedDate(DateTime targetDate) {
    final secs = liveElapsedSeconds;
    final hours = secs < 180 ? 1.0 : ((secs / 3600.0) * 4).round() / 4.0;
    final earned = hours * _settings.hourlyNetRate * _liveMultiplier;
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
    unawaited(dispatchRealNotification(
      title: trEn('Mesai Hesaba İşlendi', 'Overtime Saved to Payroll'),
      body: trEn(
        '+${hours.toStringAsFixed(2)} saat (+${earned.toStringAsFixed(0)} ₺) takvime kaydedildi.',
        '+${hours.toStringAsFixed(2)}h (+${earned.toStringAsFixed(0)} ₺) added to your timesheet.',
      ),
    ));
    return hours;
  }

  String exportPeriodCsvForExcel({bool? forceWatermarkFree}) {
    final summary = currentSummary;
    final cleanExport = forceWatermarkFree ?? _settings.hasActivePro;
    final hourly = _settings.hourlyNetRateForSalary(
      _settings.effectiveBaseSalaryForMonth(_selectedYear, _selectedMonth),
    );
    final monthName = PayrollEngine2027.turkishMonths[_selectedMonth - 1];
    final dayNames = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
    final buffer = StringBuffer();
    buffer.write('\uFEFF'); // Excel UTF-8 Türkçe karakter BOM

    if (!cleanExport) {
      buffer.writeln(
          'FİLİGRAN [ÜCRETSİZ ÖNİZLEME];Mesai & Maaş 2027 • Ücretsiz Önizleme;Filigransız resmi kurumsal çıktı için PRO pakete geçin veya ödüllü video izleyin;;;;;;');
      buffer.writeln('');
    }

    final now = DateTime.now();
    final createdDateStr =
        '${now.day.toString().padLeft(2, "0")}.${now.month.toString().padLeft(2, "0")}.${now.year}';
    final deptVal = _settings.department.trim().isEmpty
        ? '-'
        : _settings.department.trim().replaceAll(';', ',');
    final empIdVal = _settings.employeeId.trim().isEmpty
        ? '-'
        : _settings.employeeId.trim().replaceAll(';', ',');

    buffer.writeln(
        'AYLIK PUANTAJ VE BORDRO ÖZETİ;$monthName $_selectedYear;Oluşturma Tarihi;$createdDateStr;;;;;');
    buffer.writeln(
        'Ad Soyad;${_settings.fullName.replaceAll(";", ",")};Departman;$deptVal;Sicil No;$empIdVal;İş Yeri;${_settings.activeWorkplace.name.replaceAll(";", ",")};');
    buffer.writeln(
        'Meslek Grubu;${_settings.occupation.label};Dönem;${PayrollEngine2027.formatDateKey(summary.periodStart)} / ${PayrollEngine2027.formatDateKey(summary.periodEnd)};Fiili Gün;${summary.workedDays};Saatlik Net;${hourly.toStringAsFixed(2)} TL;');
    buffer.writeln('');
    buffer.writeln(
        'Tarih;Gün;Vardiya;Fazla Mesai (Saat);Katsayı;Mesai Hakedişi (TL);Ek Prim (TL);Resmi Tatil (UBGT);Açıklama / Not');

    DateTime cursor = summary.periodStart;
    while (!cursor.isAfter(summary.periodEnd)) {
      final key = PayrollEngine2027.formatDateKey(cursor);
      final e = entries[key];
      final holiday = PayrollEngine2027.getHoliday(cursor, _remoteHolidays);
      if (e != null && e.hasAnyActivity) {
        final otPay = e.overtimeHours * hourly * e.multiplier;
        final cleanNote = e.note.replaceAll(';', ',');
        buffer.writeln(
          '$key;${dayNames[cursor.weekday - 1]};${e.shift.label};'
          '${e.overtimeHours.toStringAsFixed(2)};${e.multiplier.toStringAsFixed(2)}x;'
          '${otPay.toStringAsFixed(2)};${e.bonusAmount.toStringAsFixed(2)};'
          '${holiday != null && e.holidayWorked ? holiday.name : "-"};$cleanNote',
        );
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    buffer.writeln('');
    buffer.writeln('BORDRO ÖZET KIRILIMI;Tutar (TL);Açıklama;;;;;;');
    buffer.writeln(
        'Ana Maaş / Yevmiye;${summary.baseEarnings.toStringAsFixed(2)};${summary.usesHistoricalSalaryLock ? "Zam geçmişi korumalı sabit maaş" : "Aktif dönem baz maaş"};;;;;;');
    buffer.writeln(
        'Fazla Çalışma Hakedişi;${summary.overtimePay.toStringAsFixed(2)};+${summary.overtimeHours.toStringAsFixed(2)} net saat${summary.breakDeductedHours > 0 ? " (-${summary.breakDeductedHours.toStringAsFixed(1)}s oto-mola)" : ""};;;;;;');
    buffer.writeln(
        'Resmi Tatil (UBGT) + Gece + Prim;${(summary.holidayExtraPay + summary.nightShiftBonusPay + summary.totalBonuses).toStringAsFixed(2)};4857 İş Kanunu ek hakedişleri;;;;;;');
    buffer.writeln(
        'Yol, Yemek & Özel Ek Kalemler;${summary.allowances.toStringAsFixed(2)};Özel gelir kalemleri dahil;;;;;;');
    if (summary.deductions > 0) {
      buffer.writeln(
          'Kesintiler (Avans / BES / İzin);-${summary.deductions.toStringAsFixed(2)};Toplam dönem kesintileri;;;;;;');
    }
    buffer.writeln(
        'NET ÖDENECEK TOPLAM;${summary.netTakeHome.toStringAsFixed(2)};$monthName $_selectedYear Net Hakediş;;;;;;');

    if (!cleanExport) {
      buffer.writeln('');
      buffer.writeln(
          'FİLİGRAN;Mesai & Maaş 2027 • Ücretsiz Önizleme. Bilgilendirme amaçlı tahmini hesaptır.;;;;;;;');
    } else {
      buffer.writeln('');
      buffer.writeln(
          'Çalışan İmzası;______________________;İK / Birim Onayı;______________________;Not;Bilgilendirme amaçlı tahmini hesaptır.;;;');
    }
    return buffer.toString();
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'Mesai & Maaş 2027',
      'version': 5,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': _settings.toJson(),
      'entries': _allEntries.map((k, v) => MapEntry(k, v.toJson())),
    });
  }

  bool downloadBackupFileDirectly() {
    final jsonStr = exportBackupJson();
    final bytes = Uint8List.fromList(utf8.encode(jsonStr));
    return PlatformBridge.downloadBytesAsFile(
      bytes: bytes,
      fileName: 'Mesai_Ve_Maas_2027_Yedek.json',
      mimeType: 'application/json',
    );
  }

  Future<bool> pickAndRestoreBackupFile() async {
    final content = await PlatformBridge.pickJsonFileContent();
    if (content == null || content.trim().isEmpty) return false;
    final ok = importBackupJson(content);
    if (ok) {
      unawaited(dispatchRealNotification(
        title: trEn('Yedek Geri Yüklendi', 'Backup Restored'),
        body: trEn(
          'Tüm vardiya ve maaş kayıtlarınız dosyadan başarıyla aktarıldı.',
          'All shift and payroll records restored from file.',
        ),
      ));
    }
    return ok;
  }

  bool importBackupJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      if (decoded['settings'] != null) {
        final imported =
            UserSettings.fromJson(decoded['settings'] as Map<String, dynamic>);
        // GÜVENLİK: Yedek JSON dosyası düzenlenerek bedava PRO / Reklamsız / Çıktı Hakkı açılmasını engelle!
        _settings = imported.copyWith(
          isPro: _settings.isPro,
          adsRemovedLifetime: _settings.adsRemovedLifetime,
          freeWatermarkFreeExports: _settings.freeWatermarkFreeExports,
          rewardedProUntilIso: _settings.rewardedProUntilIso,
        );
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
    _scheduledAlarmTimer?.cancel();
    _previewThemeTimer?.cancel();
    super.dispose();
  }
}
