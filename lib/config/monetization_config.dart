import 'package:flutter/foundation.dart';

/// Google Play Console & AdMob Kimliklerini Tek Noktadan Yöneten Yapılandırma Dosyası.
///
/// ÖNEMLİ:
/// 1. Geliştirme ve 14 günlük kapalı test sırasında [useTestAdUnits] = true kalsın.
///    (Kendi gerçek reklamına tıklamak AdMob hesabını askıya aldırır!)
/// 2. Üretim (.aab) yayınına geçmeden hemen önce kendi AdMob birim ID'lerini aşağıya
///    yapıştırıp [useTestAdUnits] = false yapman yeterlidir.
class MonetizationConfig {
  /// Test aşamasında true, Google Play Üretim (Production) yayınında
  /// `--dart-define=USE_TEST_ADS=false` ile otomatik gerçek reklama geçer.
  static const bool useTestAdUnits =
      bool.fromEnvironment('USE_TEST_ADS', defaultValue: true);

  // ── GOOGLE PLAY CONSOLE ÜRÜN / ABONELİK KİMLİKLERİ ──────────────────────────
  // Play Console -> Para kazan -> Ürünler bölümünde BU 4 ID'Yİ birebir aynı oluştur:
  static const String productIdRemoveAds = 'mesai_remove_ads_lifetime';
  static const String productIdMonthly = 'mesai_pro_monthly';
  static const String productIdYearly = 'mesai_pro_yearly';
  static const String productIdLifetime = 'mesai_pro_lifetime';

  static const Set<String> allProductIds = {
    productIdRemoveAds,
    productIdMonthly,
    productIdYearly,
    productIdLifetime,
  };

  // ── GOOGLE ADMOB GERÇEK REKLAM BİRİMİ KİMLİKLERİ ────────────────────────────
  // AdMob panelinden (admob.google.com) oluşturduğun gerçek birim ID'leri:
  static const String _liveAndroidBannerId =
      'ca-app-pub-7010155636847835/5023042484';
  static const String _liveAndroidRewardedId =
      'ca-app-pub-7010155636847835/5986292871';

  static const String _liveIosBannerId =
      'ca-app-pub-XXXXXXXXXXXXXXXX/3333333333';
  static const String _liveIosRewardedId =
      'ca-app-pub-XXXXXXXXXXXXXXXX/4444444444';

  // ── GOOGLE RESMİ TEST REKLAM KİMLİKLERİ (Güvenli Test İçin) ────────────────
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testAndroidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';

  static const String _testIosBannerId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String _testIosRewardedId =
      'ca-app-pub-3940256099942544/1712485313';

  static bool get isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get bannerAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return useTestAdUnits ? _testIosBannerId : _liveIosBannerId;
    }
    return useTestAdUnits ? _testAndroidBannerId : _liveAndroidBannerId;
  }

  static String get rewardedAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return useTestAdUnits ? _testIosRewardedId : _liveIosRewardedId;
    }
    return useTestAdUnits ? _testAndroidRewardedId : _liveAndroidRewardedId;
  }
}
