import 'dart:async';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/work_models.dart';
import '../services/live_data_service.dart';
import '../services/payroll_engine_2027.dart';
import '../theme/app_themes.dart';

class AppController extends ChangeNotifier {
  static const String _kSettingsKey = 'mesai_2027_settings_v1';
  static const String _kEntriesKey = 'mesai_2027_entries_v1';
  static const String _kMarketKey = 'mesai_2027_market_v1';

  UserSettings _settings = const UserSettings();
  final Map<String, DayWorkEntry> _entries = {};
  LiveMarketSnapshot _market = LiveMarketSnapshot.fallback();
  Map<String, PublicHolidayInfo> _remoteHolidays = {};
  bool _isSyncingLive = false;

  // Seçili ay/yıl (2027 Ocak ile veya bugünün ayıyla başlar)
  int _selectedYear = 2027;
  int _selectedMonth = 1;

  // Canlı Mesai Kronometresi (Live Earning Ticker)
  Timer? _liveTimer;
  bool _isClockRunning = false;
  DateTime? _clockStartedAt;
  int _accumulatedSeconds = 0;
  double _liveMultiplier = 1.5;

  // Kutlama / Konfeti tetikleyici
  int _celebrationSignal = 0;

  UserSettings get settings => _settings;
  Map<String, DayWorkEntry> get entries => Map.unmodifiable(_entries);
  LiveMarketSnapshot get market => _market;
  Map<String, PublicHolidayInfo> get remoteHolidays => _remoteHolidays;
  bool get isSyncingLive => _isSyncingLive;
  int get selectedYear => _selectedYear;
  int get selectedMonth => _selectedMonth;
  bool get isClockRunning => _isClockRunning;
  double get liveMultiplier => _liveMultiplier;
  int get celebrationSignal => _celebrationSignal;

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
        entries: _entries,
        remoteHolidays: _remoteHolidays,
      );

  double get currentYearTotalOvertime =>
      PayrollEngine2027.calculateYearTotalOvertime(_selectedYear, _entries);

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
        _entries.clear();
        decoded.forEach((key, value) {
          _entries[key] =
              DayWorkEntry.fromJson(value as Map<String, dynamic>);
        });
      } else {
        _seedDemoDataFor2027();
      }

      final rawMarket = prefs.getString(_kMarketKey);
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
    // İlk açılışta uygulamanın grafik ve kartlarının dolu & canlı görünmesi için örnek Ocak 2027 verisi
    _entries['2027-01-01'] = const DayWorkEntry(
      dateKey: '2027-01-01',
      shift: ShiftType.morning,
      overtimeHours: 3.0,
      multiplier: 2.0,
      holidayWorked: true,
      note: 'Yılbaşı resmi tatil mesaisi',
    );
    _entries['2027-01-04'] = const DayWorkEntry(
      dateKey: '2027-01-04',
      shift: ShiftType.morning,
      overtimeHours: 2.5,
      multiplier: 1.5,
      note: 'Üretim ek vardiya',
    );
    _entries['2027-01-05'] = const DayWorkEntry(
      dateKey: '2027-01-05',
      shift: ShiftType.morning,
      overtimeHours: 2.0,
      multiplier: 1.5,
    );
    _entries['2027-01-06'] = const DayWorkEntry(
      dateKey: '2027-01-06',
      shift: ShiftType.night,
      overtimeHours: 1.5,
      multiplier: 1.5,
    );
    _entries['2027-01-07'] = const DayWorkEntry(
      dateKey: '2027-01-07',
      shift: ShiftType.night,
      overtimeHours: 0.0,
      multiplier: 1.5,
    );
    _entries['2027-01-08'] = const DayWorkEntry(
      dateKey: '2027-01-08',
      shift: ShiftType.off,
    );
    _entries['2027-01-09'] = const DayWorkEntry(
      dateKey: '2027-01-09',
      shift: ShiftType.off,
      overtimeHours: 4.0,
      multiplier: 2.0,
      bonusAmount: 750.0,
      note: 'Cumartesi ek çağrı + prim',
    );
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
      final map = _entries.map((k, v) => MapEntry(k, v.toJson()));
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
    _settings = next;
    notifyListeners();
    unawaited(_persistSettings());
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

  void triggerCelebration() {
    _celebrationSignal++;
    notifyListeners();
  }

  DayWorkEntry entryForDate(DateTime date) {
    final key = PayrollEngine2027.formatDateKey(date);
    return _entries[key] ??
        DayWorkEntry(
          dateKey: key,
          multiplier: date.weekday >= DateTime.saturday
              ? _settings.weekendMultiplier
              : _settings.weekdayMultiplier,
        );
  }

  void upsertEntry(DayWorkEntry entry, {bool celebrate = false}) {
    _entries[entry.dateKey] = entry;
    if (celebrate) {
      _celebrationSignal++;
    }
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
    for (int i = 0; i < daysToFill; i++) {
      final d = startDate.add(Duration(days: i));
      final shift = pattern[i % pattern.length];
      final existing = entryForDate(d);
      _entries[PayrollEngine2027.formatDateKey(d)] =
          existing.copyWith(shift: shift);
    }
    _celebrationSignal++;
    notifyListeners();
    unawaited(_persistEntries());
  }

  void clearMonthEntries(int year, int month) {
    final prefix = '$year-${month.toString().padLeft(2, '0')}-';
    _entries.removeWhere((k, _) => k.startsWith(prefix));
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
    // Demo kolaylığı: çok kısa testlerde bile en az 0.5 saat olarak kaydedebilme seçeneği veya gerçek saat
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

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'Mesai & Maaş 2027',
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': _settings.toJson(),
      'entries': _entries.map((k, v) => MapEntry(k, v.toJson())),
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }
}
