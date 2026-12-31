/// 2027 Yılı Resmi Gazete Kesinleşen Merkezi Bordro, Vergi ve 4857 İş Kanunu Parametreleri
/// (31 Aralık 2026 Resmi Gazete Nihai 2027 Rakamları).
///
/// Tüm uygulama ekranları (Özet, Bordro, Vergi Radarı, Hesaplayıcılar, Ekstre,
/// PDF/PNG/Excel ve Ayarlar > Mevzuat) tek kaynak olarak yalnızca bu sabitleri kullanır.
class Legislation2027Config {
  Legislation2027Config._();

  // ── 2027 ASGARİ ÜCRET, SGK TAVANI VE İŞÇİ PRİM ORANLARI ─────────────────────
  /// 2027 Aylık Brüt Asgari Ücret (TL)
  static const double minWageGross2027 = 42966.00;

  /// İşçi SGK Primi (%14) + İşçi İşsizlik Sigortası Primi (%1) = Toplam %15
  static const double sgkEmployeeRate = 0.14;
  static const double unemploymentEmployeeRate = 0.01;
  static const double totalWorkerPremiumRate =
      sgkEmployeeRate + unemploymentEmployeeRate;

  /// 2027 Aylık Net Asgari Ücret: 42.966,00 × 0,85 = 36.521,10 TL
  static const double minWageNet2027 =
      minWageGross2027 * (1.0 - totalWorkerPremiumRate);

  /// 2027 Günlük Brüt Asgari Ücret: 42.966,00 / 30 = 1.432,20 TL
  static const double minWageDailyGross2027 = minWageGross2027 / 30.0;
  static const double minWageHourlyGross2027 = minWageGross2027 / 225.0;

  /// 2027 SGK Prime Esas Kazanç Üst Sınırı (Aylık Tavan = Brüt Asgari Ücretin 9 Katı)
  /// 42.966,00 × 9 = 386.694,00 TL  ->  Aylık Maksimum İşçi Primi (%15) = 58.004,10 TL
  static const double sgkCeilingMonthly2027 = minWageGross2027 * 9.0;
  static const double maxWorkerPremiumMonthly2027 =
      sgkCeilingMonthly2027 * totalWorkerPremiumRate;

  // ── DAMGA VERGİSİ, KIDEM TAVANI VE YEMEK / YOL İSTİSNALARI ──────────────────
  /// Ücret Damga Vergisi Oranı (binde 7,59)
  static const double stampTaxRate = 0.00759;

  /// 4857 Sayılı İş Kanunu Yıllık Yasal Fazla Çalışma Üst Sınırı (Saat)
  static const double legalAnnualOvertimeLimit = 270.0;

  /// 2027 Kıdem Tazminatı Tavanı (TL)
  static const double severanceCeiling2027 = 79500.0;

  /// 2027 Günlük Gelir Vergisinden Müstesna Yemek Bedeli (380,00 TL + %10 KDV = 418,00 TL)
  static const double dailyMealTaxExemption2027 = 380.00;
  static const double dailyMealTaxExemptionInclKdv2027 = 418.00;

  /// 2027 Günlük Gelir Vergisinden Müstesna Yol / Ulaşım Bedeli (200,00 TL)
  static const double dailyCommuteTaxExemption2027 = 200.00;

  // ── 2027 ÜCRETLİ GELİR VERGİSİ DİLİMLERİ (TL) ───────────────────────────────
  static const List<(double limit, double rate)> taxBrackets2027 = [
    (240000.0, 0.15),
    (500000.0, 0.20),
    (1900000.0, 0.27),
    (6700000.0, 0.35),
    (double.infinity, 0.40),
  ];
}
