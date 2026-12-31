import '../models/work_models.dart';

/// Kullanıcının serbest yazdığı meslek adını (ör. "CNC operatörü", "aşçı", "forklift", "bekçi")
/// en uygun Türkiye sektör ve 4857 bordro/vardiya profiliyle eşleştiren akıllı motor.
class OccupationMatcher {
  OccupationMatcher._();

  static String _norm(String raw) {
    return raw
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c')
        .toLowerCase()
        .trim();
  }

  static ({OccupationType occupation, String reason}) matchCustomProfession(
      String input) {
    final q = _norm(input);
    if (q.isEmpty) {
      return (
        occupation: OccupationType.factory,
        reason: 'Standart 4857 vardiya ve fazla mesai kuralları uygulandı.',
      );
    }

    bool any(List<String> words) => words.any((w) => q.contains(w));

    if (any(['112', 'paramedik', 'att', 'ambulans', 'acil tip', 'acil saglik'])) {
      return (
        occupation: OccupationType.emergency112,
        reason: '112 / Acil Sağlık 24 saat nöbet ve ayın 15\'i kesim profili uygulandı.',
      );
    }
    if (any(['eczac', 'eczane', 'kalfa'])) {
      return (
        occupation: OccupationType.pharmacyTech,
        reason: 'Eczane Teknisyeni nöbet ve 225s baz kuralları uygulandı.',
      );
    }
    if (any([
      'hemsir',
      'doktor',
      'ebe',
      'saglik',
      'hastane',
      'laborant',
      'radyoloji',
      'anestezi',
      'hasta bakic',
      'bakici',
      'veteriner',
      'dis hekim',
      'tip'
    ])) {
      return (
        occupation: OccupationType.healthcare,
        reason: 'Sağlık & Nöbet profili (ayın 15\'i kesim, +%15 gece) uygulandı.',
      );
    }
    if (any(['guvenlik', '5188', 'bekci', 'koruma', 'bodyguard', 'nizamiye'])) {
      return (
        occupation: OccupationType.security,
        reason: 'Özel Güvenlik (5188) nöbet, UBGT 2.0x ve gece farkı uygulandı.',
      );
    }
    if (any(['4/d', '4d', 'kamu', 'belediye', 'tediye', 'memur', 'karayol', 'dsi'])) {
      return (
        occupation: OccupationType.publicWorker4D,
        reason: '4/D Kamu İşçisi (ayın 15\'i kesim, 1.6x TİS, +%20 gece) uygulandı.',
      );
    }
    if (any([
      'cnc',
      'torna',
      'freze',
      'kaynak',
      'tekniker',
      'teknisyen',
      'bakim',
      'elektrikci',
      'mekanik',
      'tesisat',
      'otomasyon',
      'kalip',
      'pres',
      'operator'
    ])) {
      return (
        occupation: OccupationType.cncTechnician,
        reason: 'CNC / Tekniker 3 vardiya (225s baz, 1.5x mesai, +%10 gece) uygulandı.',
      );
    }
    if (any(['kurye', 'moto', 'paketci', 'dagitim', 'getir', 'trendyol go', 'yemeksepeti'])) {
      return (
        occupation: OccupationType.courierDelivery,
        reason: 'Kurye & Dağıtım günlük yevmiye/paket kazanç profili uygulandı.',
      );
    }
    if (any(['forklift', 'depo', 'kargo', 'antrepo', 'sevkiyat', 'stok', 'paketleme'])) {
      return (
        occupation: OccupationType.warehouseCargo,
        reason: 'Depo & Kargo vardiyalı çalışma ve gece farkı profili uygulandı.',
      );
    }
    if (any(['tir', 'kamyon', 'sofor', 'surucu', 'otobus', 'servis', 'lojistik', 'nakliye'])) {
      return (
        occupation: OccupationType.logisticsDriver,
        reason: 'Lojistik & Şoför sefer primi ve yol mesaisi profili uygulandı.',
      );
    }
    if (any(['kasiyer', 'market', 'reyon', 'bim', 'a101', 'sok', 'migros', 'manav', 'kasap'])) {
      return (
        occupation: OccupationType.marketCashier,
        reason: 'Market & Kasiyer esnek vardiya ve resmi tatil 2.0x profili uygulandı.',
      );
    }
    if (any([
      'barista',
      'kafe',
      'cafe',
      'garson',
      'komi',
      'asci',
      'mutfak',
      'restoran',
      'lokanta',
      'barmen',
      'pastaci',
      'firinci'
    ])) {
      return (
        occupation: OccupationType.cafeBarista,
        reason: 'Kafe / Restoran esnek vardiya, UBGT 2.0x ve bahşiş profili uygulandı.',
      );
    }
    if (any(['otel', 'turizm', 'resepsiyon', 'bellboy', 'housekeeping', 'kat gorev'])) {
      return (
        occupation: OccupationType.hotelTourism,
        reason: 'Otel & Turizm vardiyalı çalışma ve resmi tatil 2.0x profili uygulandı.',
      );
    }
    if (any(['cagri', 'call center', 'musteri temsil', 'destek uzman'])) {
      return (
        occupation: OccupationType.callCenter,
        reason: 'Çağrı Merkezi vardiya ve gece farkı profili uygulandı.',
      );
    }
    if (any(['magaza', 'satis', 'danisman', 'tezgahtar', 'avm', 'butik', 'kasiyer'])) {
      return (
        occupation: OccupationType.retailSales,
        reason: 'Mağaza & Satış Danışmanı vardiya + prim takip profili uygulandı.',
      );
    }
    if (any(['santiye', 'insaat', 'usta', 'kalipci', 'demirci', 'boyaci', 'sivaci', 'amele', 'saha'])) {
      return (
        occupation: OccupationType.constructionSite,
        reason: 'Şantiye & İnşaat günlük yevmiye × fiili gün profili uygulandı.',
      );
    }
    if (any(['yazilim', 'muhendis', 'developer', 'bilisim', 'it ', 'analist', 'tasarim', 'mimar'])) {
      return (
        occupation: OccupationType.softwareEngineering,
        reason: 'Yazılım / Mühendislik 195s (40s/hafta) sabit maaş profili uygulandı.',
      );
    }
    if (any(['ogretmen', 'egitmen', 'hoca', 'akademisyen', 'okutman', 'etut', 'dershane'])) {
      return (
        occupation: OccupationType.education,
        reason: 'Öğretmen & Ek Ders (ayın 15\'i kesim, 180s baz) profili uygulandı.',
      );
    }
    if (any(['temizlik', 'hizmetli', 'cayci', 'hadame', 'meydanci', 'yikama', 'otel kat'])) {
      return (
        occupation: OccupationType.cleaningServices,
        reason: 'Temizlik & Hizmet 4857 standart vardiya ve mesai profili uygulandı.',
      );
    }
    if (any(['ofis', 'sekreter', 'muhasebe', 'finans', 'ik ', 'insan kaynak', 'yonetici', 'plaza', 'banka', 'avukat'])) {
      return (
        occupation: OccupationType.whiteCollar,
        reason: 'Beyaz Yaka & Ofis 195s (40s/hafta) sabit maaş profili uygulandı.',
      );
    }
    if (any(['fabrika', 'uretim', 'montaj', 'tekstil', 'konfeksiyon', 'kalite', 'osb', 'sanayi'])) {
      return (
        occupation: OccupationType.factory,
        reason: 'Fabrika & Üretim 225s baz, 1.5x/2.0x mesai ve +%10 gece profili uygulandı.',
      );
    }

    return (
      occupation: OccupationType.factory,
      reason: '4857 standart vardiya & mesai kuralları (225s, 1.5x/2.0x) uygulandı.',
    );
  }

  /// 20+ sektör kütüphanesinde Türkçe karakter duyarsız canlı arama yapar.
  static List<OccupationType> filterLibrary(String query) {
    final q = _norm(query);
    if (q.isEmpty) return OccupationType.values;
    final direct = OccupationType.values.where((occ) {
      final lbl = _norm(occ.label);
      final tip = _norm(occ.helperTip);
      return lbl.contains(q) || tip.contains(q);
    }).toList();
    if (direct.isNotEmpty) return direct;
    return [matchCustomProfession(query).occupation];
  }
}
