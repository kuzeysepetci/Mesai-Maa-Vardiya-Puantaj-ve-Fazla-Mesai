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
    final savedGold = (json['gramGoldTry'] as num?)?.toDouble() ?? 5926.0;
    return LiveMarketSnapshot(
      usdTry: (json['usdTry'] as num?)?.toDouble() ?? 51.73,
      eurTry: (json['eurTry'] as num?)?.toDouble() ?? 55.10,
      // Eski önbellekten kalan <5000 TL altın değerini güncel 2027 piyasa bandına yükselt
      gramGoldTry: savedGold < 5100.0 ? 5926.0 : savedGold,
      fetchedAt: DateTime.tryParse((json['fetchedAt'] as String?) ?? '') ??
          DateTime.now(),
      isLiveFromInternet: (json['isLiveFromInternet'] as bool?) ?? false,
      syncedHolidayCount: (json['syncedHolidayCount'] as int?) ?? 16,
    );
  }

  static LiveMarketSnapshot fallback() => LiveMarketSnapshot(
        usdTry: 51.73,
        eurTry: 55.10,
        gramGoldTry: 5926.0,
        fetchedAt: DateTime.now(),
        isLiveFromInternet: false,
        syncedHolidayCount: PayrollEngine2027.builtInHolidays.length,
      );
}

class LiveDataService {
  static const double _troyOunceGrams = 31.1034768;

  static Future<(LiveMarketSnapshot, Map<String, PublicHolidayInfo>)>
      fetchLiveMarketAndHolidays() async {
    double usdTry = 51.73;
    double eurTry = 55.10;
    double gramGoldTry = 5926.0;
    bool gotLiveRates = false;
    bool gotDirectXau = false;
    final Map<String, PublicHolidayInfo> remoteHolidays = {};

    // 1A) Doğrudan Canlı Spot Altın (XAU -> TRY Has Gram Altın — jsDelivr Global CDN)
    try {
      final xauRes = await http
          .get(Uri.parse(
              'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/xau.json'))
          .timeout(const Duration(seconds: 5));
      if (xauRes.statusCode == 200) {
        final decoded = jsonDecode(xauRes.body) as Map<String, dynamic>;
        final xauMap = decoded['xau'] as Map<String, dynamic>?;
        final xauTry = (xauMap?['try'] as num?)?.toDouble();
        final xauUsd = (xauMap?['usd'] as num?)?.toDouble();
        final xauEur = (xauMap?['eur'] as num?)?.toDouble();
        if (xauTry != null && xauTry > 50000) {
          gramGoldTry = xauTry / _troyOunceGrams;
          gotDirectXau = true;
          gotLiveRates = true;
          if (xauUsd != null && xauUsd > 0) {
            usdTry = xauTry / xauUsd;
          }
          if (xauEur != null && xauEur > 0) {
            eurTry = xauTry / xauEur;
          }
        }
      }
    } catch (_) {
      // İkincil döviz servisine düşer
    }

    // 1B) Canlı Döviz Verisi Doğrulaması (open.er-api.com - ücretsiz HTTPS API)
    try {
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rates = data['rates'] as Map<String, dynamic>?;
        if (rates != null && rates['TRY'] != null) {
          usdTry = (rates['TRY'] as num).toDouble();
          final eurPerUsd = (rates['EUR'] as num?)?.toDouble() ?? 0.938;
          if (eurPerUsd > 0) {
            eurTry = usdTry / eurPerUsd;
          }
          if (!gotDirectXau) {
            final xauPerUsd = (rates['XAU'] as num?)?.toDouble();
            if (xauPerUsd != null && xauPerUsd > 0) {
              gramGoldTry = (usdTry / xauPerUsd) / _troyOunceGrams;
            } else {
              // Güncel ons altın (~3.565 USD/oz) referansıyla hesapla
              gramGoldTry = (usdTry * 3565.0) / _troyOunceGrams;
            }
          }
          gotLiveRates = true;
        }
      }
    } catch (_) {
      // Çevrimdışı ise güncel önbellek verisi kullanılır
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
