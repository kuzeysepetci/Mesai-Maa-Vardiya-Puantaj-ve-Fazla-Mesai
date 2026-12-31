/// 2027 Yılı Merkezi Bordro, Vergi ve 4857 İş Kanunu Parametreleri.
///
/// ÖNEMLİ: Yayın öncesi Resmi Gazete 2027 nihai rakamlarıyla son teyit edilmelidir.
/// Tüm uygulama ekranları (Bordro, Vergi Radarı, Hesaplayıcılar ve Ayarlar > Mevzuat)
/// tek kaynak olarak yalnızca bu sınıftaki sabitleri kullanır.
class Legislation2027Config {
  Legislation2027Config._();

  // ── 2027 ASGARİ ÜCRET VE İŞÇİ PRİM ORANLARI ────────────────────────────────
  /// 2027 Aylık Brüt Asgari Ücret (TL)
  static const double minWageGross2027 = 42966.00;

  /// İşçi SGK Primi (%14) + İşçi İşsizlik Sigortası Primi (%1) = Toplam %15
  static const double sgkEmployeeRate = 0.14;
  static const double unemploymentEmployeeRate = 0.01;
  static const double totalWorkerPremiumRate =
      sgkEmployeeRate + unemploymentEmployeeRate;

  /// 2027 Aylık Net Asgari Ücret (Asgari ücret gelir ve damga vergisinden muaf olduğu için
  /// brüt ücretten yalnızca %14 SGK + %1 İşsizlik = %15 kesilerek kuruşu kuruşuna elde edilir)
  /// 42.966,00 × 0,85 = 36.521,10 TL
  static const double minWageNet2027 =
      minWageGross2027 * (1.0 - totalWorkerPremiumRate);

  static const double minWageDailyGross2027 = minWageGross2027 / 30.0;
  static const double minWageHourlyGross2027 = minWageGross2027 / 225.0;

  // ── DAMGA VERGİSİ, KIDEM TAVANI VE İSTİSNALAR ──────────────────────────────
  /// Ücret Damga Vergisi Oranı (binde 7,59)
  static const double stampTaxRate = 0.00759;

  /// 4857 Sayılı İş Kanunu Yıllık Yasal Fazla Çalışma Üst Sınırı (Saat)
  static const double legalAnnualOvertimeLimit = 270.0;

  /// 2027 Kıdem Tazminatı Tavanı (TL)
  static const double severanceCeiling2027 = 79500.0;

  /// 2027 Günlük Gelir Vergisinden Müstesna Yemek Bedeli (TL + KDV)
  static const double dailyMealTaxExemption2027 = 382.0;

  // ── 2027 ÜCRET GELİR VERGİSİ DİLİMLERİ (TL) ────────────────────────────────
  static const List<(double limit, double rate)> taxBrackets2027 = [
    (240000.0, 0.15),
    (500000.0, 0.20),
    (1900000.0, 0.27),
    (6700000.0, 0.35),
    (double.infinity, 0.40),
  ];
}
