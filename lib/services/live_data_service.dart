import 'dart:convert';
import 'package:http/http.dart' as http;
import 'payroll_engine_2027.dart';

class LiveMarketSnapshot {
  final double usdTry;
  final double eurTry;
  final double gramGoldTry;
  final DateTime fetchedAt;
  final bool isLiveFromInternet;
  final int syncedHolidayCount;

  const LiveMarketSnapshot({
    required this.usdTry,
    required this.eurTry,
    required this.gramGoldTry,
    required this.fetchedAt,
    required this.isLiveFromInternet,
    required this.syncedHolidayCount,
  });

  double get quarterGoldTry => gramGoldTry * 1.63;

  Map<String, dynamic> toJson() => {
        'usdTry': usdTry,
        'eurTry': eurTry,
        'gramGoldTry': gramGoldTry,
        'fetchedAt': fetchedAt.toIso8601String(),
        'isLiveFromInternet': isLiveFromInternet,
        'syncedHolidayCount': syncedHolidayCount,
      };

  factory LiveMarketSnapshot.fromJson(Map<String, dynamic> json) {
    return LiveMarketSnapshot(
      usdTry: (json['usdTry'] as num?)?.toDouble() ?? 51.65,
      eurTry: (json['eurTry'] as num?)?.toDouble() ?? 55.40,
      gramGoldTry: (json['gramGoldTry'] as num?)?.toDouble() ?? 4680.0,
      fetchedAt: DateTime.tryParse((json['fetchedAt'] as String?) ?? '') ??
          DateTime.now(),
      isLiveFromInternet: (json['isLiveFromInternet'] as bool?) ?? false,
      syncedHolidayCount: (json['syncedHolidayCount'] as int?) ?? 16,
    );
  }

  static LiveMarketSnapshot fallback() => LiveMarketSnapshot(
        usdTry: 51.65,
        eurTry: 55.40,
        gramGoldTry: 4680.0,
        fetchedAt: DateTime.now(),
        isLiveFromInternet: false,
        syncedHolidayCount: PayrollEngine2027.builtInHolidays.length,
      );
}

class LiveDataService {
  static Future<(LiveMarketSnapshot, Map<String, PublicHolidayInfo>)>
      fetchLiveMarketAndHolidays() async {
    double usdTry = 51.65;
    double eurTry = 55.40;
    double gramGoldTry = 4680.0;
    bool gotLiveRates = false;
    final Map<String, PublicHolidayInfo> remoteHolidays = {};

    // 1) Canlı Döviz Verisi (open.er-api.com - ücretsiz, anahtarsız HTTPS API)
    try {
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rates = data['rates'] as Map<String, dynamic>?;
        if (rates != null && rates['TRY'] != null) {
          usdTry = (rates['TRY'] as num).toDouble();
          final eurPerUsd = (rates['EUR'] as num?)?.toDouble() ?? 0.93;
          if (eurPerUsd > 0) {
            eurTry = usdTry / eurPerUsd;
          }
          // Ons altın bazlı canlı gram altın referans hesabı (XAU varsa doğrudan, yoksa USD çarpanlı)
          final xauPerUsd = (rates['XAU'] as num?)?.toDouble();
          if (xauPerUsd != null && xauPerUsd > 0) {
            final ounceTry = usdTry / xauPerUsd;
            gramGoldTry = ounceTry / 31.1035;
          } else {
            gramGoldTry = (usdTry * 2820.0) / 31.1035;
          }
          gotLiveRates = true;
        }
      }
    } catch (_) {
      // Çevrimdışı ise varsayılan/önbellek verisi kullanılır
    }

    // 2) Canlı 2027 Türkiye Resmi Tatiller Doğrulaması (date.nager.at)
    try {
      final hRes = await http
          .get(
              Uri.parse('https://date.nager.at/api/v3/PublicHolidays/2027/TR'))
          .timeout(const Duration(seconds: 5));
      if (hRes.statusCode == 200 && hRes.body.trim().isNotEmpty) {
        final list = jsonDecode(hRes.body) as List<dynamic>;
        for (final item in list) {
          final map = item as Map<String, dynamic>;
          final date = map['date'] as String?;
          final localName = map['localName'] as String?;
          if (date != null && localName != null) {
            remoteHolidays[date] = PublicHolidayInfo(
              dateKey: date,
              name: localName,
            );
          }
        }
      }
    } catch (_) {
      // Yerleşik 2027 resmi tatil veritabanı her zaman aktif kalır
    }

    final mergedCount = {
      ...PayrollEngine2027.builtInHolidays.keys,
      ...remoteHolidays.keys,
    }.length;

    return (
      LiveMarketSnapshot(
        usdTry: usdTry,
        eurTry: eurTry,
        gramGoldTry: gramGoldTry,
        fetchedAt: DateTime.now(),
        isLiveFromInternet: gotLiveRates,
        syncedHolidayCount: mergedCount,
      ),
      remoteHolidays,
    );
  }
}
