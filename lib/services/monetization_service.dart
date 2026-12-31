import 'dart:async';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';
import '../config/monetization_config.dart';

/// Google Play Billing (Satın Alma & Abonelik) + Google AdMob (Banner & Ödüllü Video)
/// Merkezi Servisi. Web/Masaüstü testlerinde güvenle simülasyon moduna düşer.
class MonetizationService {
  MonetizationService._();
  static final MonetizationService instance = MonetizationService._();

  bool _initialized = false;
  bool _storeAvailable = false;
  bool _purchaseInProgress = false;
  final ValueNotifier<bool> adMobReady = ValueNotifier<bool>(false);
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  final Map<String, ProductDetails> _products = {};
  RewardedAd? _rewardedAd;

  VoidCallback? _onProUnlocked;
  VoidCallback? _onAdFreeUnlocked;
  ValueChanged<String>? _onStatusMessage;

  bool get isStoreAvailable => _storeAvailable;
  Map<String, ProductDetails> get products => Map.unmodifiable(_products);

  Future<void> initialize({
    required VoidCallback onProUnlocked,
    required VoidCallback onAdFreeUnlocked,
    ValueChanged<String>? onStatusMessage,
  }) async {
    _onProUnlocked = onProUnlocked;
    _onAdFreeUnlocked = onAdFreeUnlocked;
    _onStatusMessage = onStatusMessage;
    if (_initialized) return;
    _initialized = true;

    if (!MonetizationConfig.isMobilePlatform) {
      return;
    }

    // 1. Google AdMob başlat ve ilk Ödüllü Videoyu önceden yükle
    try {
      await MobileAds.instance.initialize();
      adMobReady.value = true;
      _preloadRewardedAd();
    } catch (e) {
      debugPrint('AdMob init skipped: $e');
    }

    // 2. Google Play Billing / App Store IAP dinleyicisini başlat
    await _ensureStoreConnected(silentRestore: true);
  }

  Future<bool> _ensureStoreConnected({bool silentRestore = false}) async {
    if (!MonetizationConfig.isMobilePlatform) return false;
    if (_storeAvailable && _purchaseSub != null) return true;
    try {
      final iap = InAppPurchase.instance;
      _storeAvailable = await iap.isAvailable();
      if (_storeAvailable) {
        _purchaseSub ??= iap.purchaseStream.listen(
          _handlePurchaseUpdates,
          onError: (Object err) {
            debugPrint('IAP stream error: $err');
          },
        );
        await refreshStoreProducts();
        if (silentRestore) {
          // Telefon değişimi veya yeniden kurulumda mevcut PRO/Reklamsız lisansını sessizce kurtar
          unawaited(iap.restorePurchases().catchError((Object e) {
            debugPrint('Silent restore skipped: $e');
          }));
        }
      }
      return _storeAvailable;
    } catch (e) {
      debugPrint('IAP init skipped: $e');
      return false;
    }
  }

  Future<void> refreshStoreProducts() async {
    if (!MonetizationConfig.isMobilePlatform || !_storeAvailable) return;
    try {
      final response = await InAppPurchase.instance.queryProductDetails(
        MonetizationConfig.allProductIds,
      );
      for (final p in response.productDetails) {
        final existing = _products[p.id];
        // Google Play aboneliklerde birden fazla teklif (3g ücretsiz deneme + temel plan)
        // döndürebilir; kullanıcıya en avantajlı (ücretsiz deneme/düşük ilk fiyat) teklifi koru.
        if (existing == null || p.rawPrice < existing.rawPrice) {
          _products[p.id] = p;
        }
      }
    } catch (e) {
      debugPrint('IAP queryProductDetails error: $e');
    }
  }

  String localizedPriceFor(String productId, String fallbackPrice) {
    return _products[productId]?.price ?? fallbackPrice;
  }

  /// Gerçek Google Play satın alma penceresini açar.
  /// Eğer Web/Demo ortamındaysa [true] yerine [false] döner (UI test moduna geçebilir).
  Future<bool> buyProduct(String productId) async {
    if (!MonetizationConfig.isMobilePlatform) {
      return false; // Web/Chrome test önizleme
    }
    if (!_storeAvailable) {
      await _ensureStoreConnected();
    }
    if (!_storeAvailable) {
      _onStatusMessage?.call(
        'Satın alma yalnızca Google Play üzerinden kurulan sürümde aktiftir. Google Play bağlantınızı kontrol edin.',
      );
      return true;
    }

    if (_purchaseInProgress) {
      return true;
    }

    var product = _products[productId];
    if (product == null) {
      await refreshStoreProducts();
      product = _products[productId];
    }

    if (product == null) {
      _onStatusMessage?.call(
        'Satın alma yalnızca Google Play üzerinden kurulan sürümde aktiftir ($productId mağazada henüz eşleşmedi).',
      );
      return true;
    }

    _purchaseInProgress = true;
    // Güvenlik kilidi: OS ödeme penceresi yanıt dönmezse 25 sn sonra kilidi otomatik aç
    Future<void>.delayed(const Duration(seconds: 25), () {
      _purchaseInProgress = false;
    });
    try {
      final purchaseParam = PurchaseParam(productDetails: product);
      final started = await InAppPurchase.instance
          .buyNonConsumable(purchaseParam: purchaseParam);
      if (!started) {
        _purchaseInProgress = false;
        _onStatusMessage?.call(
          'Google Play ödeme ekranı başlatılamadı. Lütfen tekrar deneyin.',
        );
      }
    } catch (e) {
      _purchaseInProgress = false;
      _onStatusMessage?.call(
        'Ödeme penceresi açılamadı. Lütfen tekrar deneyin.',
      );
      debugPrint('IAP buyNonConsumable error: $e');
    }
    return true;
  }

  /// Google Play ve App Store politikası gereği ZORUNLU "Satın Alımları Geri Yükle"
  Future<void> restorePurchases() async {
    if (!MonetizationConfig.isMobilePlatform) {
      _onStatusMessage?.call(
        'Satın alım geri yükleme yalnızca Google Play / App Store yüklü mobil cihazda çalışır.',
      );
      return;
    }
    if (!_storeAvailable) {
      await _ensureStoreConnected();
    }
    if (!_storeAvailable) {
      _onStatusMessage?.call(
        'Google Play mağaza bağlantısı kurulamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.',
      );
      return;
    }
    try {
      await InAppPurchase.instance.restorePurchases();
      _onStatusMessage?.call('Mağaza satın alım kayıtları kontrol ediliyor...');
    } catch (e) {
      debugPrint('IAP restorePurchases error: $e');
      _onStatusMessage?.call(
        'Satın alımlar şu an kontrol edilemedi. Lütfen daha sonra tekrar deneyin.',
      );
    }
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.status != PurchaseStatus.pending) {
        _purchaseInProgress = false;
      }
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        if (p.productID == MonetizationConfig.productIdRemoveAds) {
          _onAdFreeUnlocked?.call();
          _onStatusMessage?.call(
            'Tüm reklamlar ömür boyu kaldırıldı.',
          );
        } else if (MonetizationConfig.allProductIds.contains(p.productID)) {
          _onProUnlocked?.call();
          _onStatusMessage?.call(
            'Kuzey Studio Reklamsız + PRO lisansınız doğrulandı.',
          );
        }
      } else if (p.status == PurchaseStatus.canceled) {
        _onStatusMessage?.call('Satın alma işlemi iptal edildi.');
      } else if (p.status == PurchaseStatus.error) {
        _onStatusMessage?.call(
          'Ödeme tamamlanamadı: ${p.error?.message ?? "İşlem iptal edildi"}',
        );
      }

      // KRİTİK: Google Play 3 gün içinde completePurchase çağrılmazsa ödemeyi otomatik iade eder!
      if (p.pendingCompletePurchase) {
        try {
          await InAppPurchase.instance.completePurchase(p);
        } catch (e) {
          debugPrint('completePurchase error: $e');
        }
      }
    }
  }

  // ── ADMOB ÖDÜLLÜ VİDEO (+1 TEK SEFERLİK FİLİGRANSIZ ÇIKTI HAKKI) ────────────
  bool _rewardedLoading = false;

  /// Ekstre veya Ayarlar açıldığında ödüllü videoyu arka planda önceden hazırlar.
  void ensureRewardedAdPreloaded() {
    if (!MonetizationConfig.isMobilePlatform || !adMobReady.value) return;
    if (_rewardedAd != null || _rewardedLoading) return;
    _preloadRewardedAd();
  }

  void _preloadRewardedAd() {
    if (!MonetizationConfig.isMobilePlatform || _rewardedLoading) return;
    _rewardedLoading = true;
    try {
      RewardedAd.load(
        adUnitId: MonetizationConfig.rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedLoading = false;
            _rewardedAd = ad;
          },
          onAdFailedToLoad: (err) {
            _rewardedLoading = false;
            _rewardedAd = null;
            debugPrint('RewardedAd failed to load: ${err.message}');
          },
        ),
      );
    } catch (e) {
      _rewardedLoading = false;
      debugPrint('RewardedAd preload skipped: $e');
    }
  }

  /// Mobilde gerçek AdMob Ödüllü Video oynatır; yalnızca onUserEarnedReward ile hak verir.
  /// Web/Masaüstü önizlemede [false] döner.
  Future<bool> showRewardedProAd({required VoidCallback onRewardEarned}) async {
    if (!MonetizationConfig.isMobilePlatform) {
      return false;
    }
    if (!adMobReady.value) {
      try {
        await MobileAds.instance.initialize();
        adMobReady.value = true;
      } catch (_) {
        _onStatusMessage?.call(
          'Reklam hazırlanıyor, birkaç saniye sonra tekrar deneyin.',
        );
        return true;
      }
    }
    RewardedAd? ad = _rewardedAd;
    if (ad == null) {
      _onStatusMessage?.call('Ödüllü reklam hazırlanıyor...');
      final completer = Completer<RewardedAd?>();
      try {
        RewardedAd.load(
          adUnitId: MonetizationConfig.rewardedAdUnitId,
          request: const AdRequest(),
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: (loadedAd) {
              if (!completer.isCompleted) completer.complete(loadedAd);
            },
            onAdFailedToLoad: (err) {
              debugPrint('On-demand RewardedAd failed: ${err.message}');
              if (!completer.isCompleted) completer.complete(null);
            },
          ),
        );
        ad = await completer.future.timeout(
          const Duration(seconds: 6),
          onTimeout: () => null,
        );
      } catch (_) {
        ad = null;
      }
    }

    if (ad == null) {
      _preloadRewardedAd();
      _onStatusMessage?.call(
        'Reklam hazırlanıyor, birkaç saniye sonra tekrar deneyin.',
      );
      return true;
    }

    _rewardedAd = null;
    try {
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          _preloadRewardedAd();
        },
        onAdFailedToShowFullScreenContent: (a, err) {
          a.dispose();
          _preloadRewardedAd();
          _onStatusMessage?.call(
            'Reklam hazırlanıyor, birkaç saniye sonra tekrar deneyin.',
          );
        },
      );
      await ad.show(
        onUserEarnedReward: (AdWithoutView _, RewardItem _) {
          onRewardEarned();
        },
      );
    } catch (e) {
      debugPrint('RewardedAd show error: $e');
      _preloadRewardedAd();
      _onStatusMessage?.call(
        'Reklam hazırlanıyor, birkaç saniye sonra tekrar deneyin.',
      );
    }
    return true;
  }

  void dispose() {
    _purchaseSub?.cancel();
    _rewardedAd?.dispose();
  }
}

/// Mobilde gerçek Google AdMob Banner, Web'de ise zarif önizleme şeridi gösteren bileşen.
class RealAdBannerWidget extends StatefulWidget {
  final Widget webFallback;
  const RealAdBannerWidget({super.key, required this.webFallback});

  @override
  State<RealAdBannerWidget> createState() => _RealAdBannerWidgetState();
}

class _RealAdBannerWidgetState extends State<RealAdBannerWidget> {
  BannerAd? _bannerAd;
  bool _loaded = false;
  bool _loadRequested = false;

  @override
  void initState() {
    super.initState();
    if (MonetizationConfig.isMobilePlatform) {
      if (MonetizationService.instance.adMobReady.value) {
        _loadBannerSafely();
      } else {
        MonetizationService.instance.adMobReady.addListener(_onAdMobReady);
      }
    }
  }

  void _onAdMobReady() {
    if (MonetizationService.instance.adMobReady.value) {
      MonetizationService.instance.adMobReady.removeListener(_onAdMobReady);
      _loadBannerSafely();
    }
  }

  void _loadBannerSafely() {
    if (_loadRequested || !mounted) return;
    _loadRequested = true;
    try {
      _bannerAd = BannerAd(
        adUnitId: MonetizationConfig.bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            if (!mounted) {
              ad.dispose();
              return;
            }
            setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, err) {
            ad.dispose();
            _bannerAd = null;
            if (mounted && _loaded) {
              setState(() => _loaded = false);
            }
          },
        ),
      )..load();
    } catch (e) {
      debugPrint('BannerAd load skipped: $e');
      _bannerAd = null;
    }
  }

  @override
  void dispose() {
    MonetizationService.instance.adMobReady.removeListener(_onAdMobReady);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!MonetizationConfig.isMobilePlatform) {
      return widget.webFallback;
    }
    if (!_loaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return Center(
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
