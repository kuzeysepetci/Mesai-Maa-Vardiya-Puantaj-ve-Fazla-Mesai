import '../models/work_models.dart';
import 'live_data_service.dart';
import 'payroll_engine_2027.dart';

class SmartInsightItem {
  final String category;
  final String title;
  final String body;
  final String actionLabel;
  final int targetTabIndex;
  final String? quickActionId;
  final String? quickActionLabel;

  const SmartInsightItem({
    required this.category,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.targetTabIndex,
    this.quickActionId,
    this.quickActionLabel,
  });
}

class SmartAdvisorService {
  static List<SmartInsightItem> generateInsights({
    required int year,
    required int month,
    required UserSettings settings,
    required MonthlySummary summary,
    required LiveMarketSnapshot market,
    required double annualOvertime,
  }) {
    final en = settings.languageCode == 'en';
    String trEn(String tr, String e) => en ? e : tr;

    final insights = <SmartInsightItem>[];

    // 0) İnsanı Düşünen Sağlık & 4857 m.69 Gece Vardiyası / Yoğun Mesai Hatırlatması
    if (summary.nightShiftCount >= 3 || summary.overtimeHours >= 20) {
      insights.add(
        SmartInsightItem(
          category: trEn('SAĞLIK & HAK KORUMA (4857 M.69)', 'WELLBEING & RIGHTS'),
          title: trEn(
            summary.nightShiftCount >= 3
                ? 'Bu ay ${summary.nightShiftCount} gece vardiyası yaptın — dinlenmene özen göster'
                : 'Bu ay +${summary.overtimeHours.toStringAsFixed(1)} saat yoğun mesai yaptın, emeğine sağlık',
            summary.nightShiftCount >= 3
                ? '${summary.nightShiftCount} night shifts logged this month — protect your rest'
                : '+${summary.overtimeHours.toStringAsFixed(1)}h heavy overtime this month — pace yourself',
          ),
          body: trEn(
            '4857 İş Kanunu m.69 gereği gece çalışmaları (turizm/özel güvenlik/sağlık hariç yazılı onay olmadan) 7,5 saati aşamaz. Emeğinin karşılığını kuruşuna kadar takip ederken uyku ve sağlığını da ihmal etme.',
            'Track every overtime minute accurately while making sure you get adequate recovery sleep between rotations.',
          ),
          actionLabel: trEn('İzin Planına Bak', 'Plan Rest Days'),
          targetTabIndex: 1,
        ),
      );
    }

    // 1) Meslek Grubuna Özel Otomatik Kesim Günü / Parametre Önerisi
    if ((settings.occupation == OccupationType.publicWorker4D ||
            settings.occupation == OccupationType.healthcare) &&
        settings.payCutoffDay != 15) {
      insights.add(
        SmartInsightItem(
          category: trEn('MESLEK KURALI (${settings.occupation.label.toUpperCase()})',
              'SECTOR RULE (${settings.occupation.label.toUpperCase()})'),
          title: trEn(
            '${settings.occupation.label} bordroları genelde ayın 15\'inde kesilir',
            '${settings.occupation.label} payroll periods typically close on the 15th',
          ),
          body: trEn(
            'Hesap kesim gününüz şu an ayın ${settings.payCutoffDay}\'i görünüyor. Tek dokunuşla 15\'i – 14\'ü dönemine geçerek gerçek bordronuzla birebir eşitleyin.',
            'Switch your cutoff day to the 15th with one tap so overtime periods match your official slip.',
          ),
          actionLabel: trEn('Ayarları Gör', 'View Settings'),
          targetTabIndex: 4,
          quickActionId: 'set_cutoff_15',
          quickActionLabel:
              trEn('Oto-Uygula: Ayın 15\'i Yap', 'Auto-Set 15th Cutoff'),
        ),
      );
    }

    // 2) 4857 m.68 Otomatik Ara Dinlenmesi (Mola) Önerisi
    if (summary.overtimeHours >= 8 && settings.autoDeductBreakMinutes == 0) {
      insights.add(
        SmartInsightItem(
          category: trEn('4857 M.68 OTOMATİK MOLA', 'AUTO BREAK RULE'),
          title: trEn(
            'Muhasebe 3+ saatlik mesailerde ara dinlenmesi (mola) düşüyor mu?',
            'Does your employer deduct break minutes on 3h+ overtime shifts?',
          ),
          body: trEn(
            'Birçok işletme uzun mesailerde 30 dk yemek/çay molasını otomatik düşer. Bordroyla kuruşu kuruşuna uyum için otomatik mola düşümünü açabilirsiniz.',
            'Enable automatic 30-minute break deduction on 3h+ shifts to match strict HR timesheet rules.',
          ),
          actionLabel: trEn('Parametreler', 'Payroll Rules'),
          targetTabIndex: 4,
          quickActionId: 'enable_break_30',
          quickActionLabel:
              trEn('30dk Oto-Mola Aç', 'Enable 30m Auto-Break'),
        ),
      );
    }

    // 3) 2027 Vergi Dilimi Radarı
    final estGross =
        PayrollEngine2027.estimateGrossFromNetJanuary(settings.baseNetSalary);
    final radar = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: estGross,
    );

    final first20 = radar.where((m) => m.bracketPercent >= 20).firstOrNull;
    final first27 = radar.where((m) => m.bracketPercent >= 27).firstOrNull;
    if (first27 != null &&
        settings.baseNetSalary > PayrollEngine2027.minWageNet2027 + 1500) {
      insights.add(
        SmartInsightItem(
          category: trEn('2027 VERGİ PROJEKSİYONU', '2027 TAX PROJECTION'),
          title: trEn(
            '${first27.monthName} ayında %27 vergi dilimine geçiş öngörülüyor',
            '27% income tax bracket projected starting ${first27.monthName}',
          ),
          body: trEn(
            'Yılın ikinci yarısında nakit mesai yerine 4857 m.41 kapsamında 1,5 kat serbest zaman (ücretli izin) talep etmek vergi kaybına karşı daha avantajlıdır.',
            'Requesting 1.5x compensatory paid leave instead of taxed overtime cash in H2 preserves more net value.',
          ),
          actionLabel: trEn('Vergi Tablosunu İncele', 'Inspect Tax Radar'),
          targetTabIndex: 2,
        ),
      );
    } else if (first20 != null &&
        settings.baseNetSalary > PayrollEngine2027.minWageNet2027 + 500) {
      insights.add(
        SmartInsightItem(
          category: trEn('2027 VERGİ ÖNGÖRÜSÜ', '2027 TAX FORECAST'),
          title: trEn(
            '${first20.monthName} itibarıyla %20 gelir vergisi dilimi başlıyor',
            '20% progressive tax bracket starts in ${first20.monthName}',
          ),
          body: trEn(
            'Asgari ücret vergi istisnası ana maaşınızı korusa da yoğun mesai aylarında kesinti artar. Bordro denetçisiyle farkı kontrol edin.',
            'Minimum wage tax exemption shields base pay, but heavy overtime months incur higher withholding.',
          ),
          actionLabel: trEn('Bordro Denetçisi', 'Open Payslip Auditor'),
          targetTabIndex: 2,
        ),
      );
    }

    // 4) 2027 Günlük Yemek Bedeli Vergi İstisnası (382 TL + KDV)
    if (settings.customItems.isEmpty && settings.monthlyAllowances < 3000) {
      insights.add(
        SmartInsightItem(
          category: trEn('2027 YEMEK VERGİ İSTİSNASI', '2027 MEAL EXEMPTION'),
          title: trEn(
            '2027 günlük vergiden muaf yemek istisnası 382 ₺ + KDV (≈9.932 ₺/ay)',
            '2027 daily tax-exempt meal allowance is 382 ₺ + VAT (~9,932 ₺/mo)',
          ),
          body: trEn(
            'Yemek kartı veya nakit yemek desteğinizi özel kalem olarak ekleyerek aylık toplam gerçek paketinizi takip edebilirsiniz.',
            'Add your monthly tax-exempt meal card allowance as a custom item to track total compensation.',
          ),
          actionLabel: trEn('Kalemleri Düzenle', 'Edit Items'),
          targetTabIndex: 0,
          quickActionId: 'add_meal_exemption',
          quickActionLabel:
              trEn('+ Yemek Kartı Kalemi Ekle', '+ Add Meal Allowance'),
        ),
      );
    }

    // 5) Ara Zam / Geçmiş Maaş Koruma Kilidi (Yevmiye 365 Koruması)
    final monthKey = '$year-${month.toString().padLeft(2, '0')}';
    if (!settings.monthlySalaryHistory.containsKey(monthKey)) {
      insights.add(
        SmartInsightItem(
          category: trEn('ZAM GEÇMİŞİ KORUMASI', 'RAISE HISTORY SHIELD'),
          title: trEn(
            'Temmuz veya yıl içi zamda geçmiş ayların hesabı bozulmasın',
            'Lock this month\'s base salary against future mid-year raises',
          ),
          body: trEn(
            'Bu dönemin ana maaşını arşivlerseniz ileride maaşınıza zam geldiğinde önceki ayların puantaj ve saatlik mesai kayıtları sabit kalır.',
            'Locking this period preserves historical hourly rates when you update your salary after a raise.',
          ),
          actionLabel: trEn('Bordro Özeti', 'Payroll Summary'),
          targetTabIndex: 2,
          quickActionId: 'lock_month_salary',
          quickActionLabel:
              trEn('Bu Ayın Maaşını Sabitle', 'Lock Month Salary'),
        ),
      );
    }

    // 6) Altın & Döviz Alım Gücü
    if (summary.totalExtraEarnings >= 1500 && market.gramGoldTry > 0) {
      final goldGrams = summary.totalExtraEarnings / market.gramGoldTry;
      final usdVal = summary.totalExtraEarnings / market.usdTry;
      insights.add(
        SmartInsightItem(
          category: trEn('ALIM GÜCÜ & BİRİKİM', 'PURCHASING POWER'),
          title: trEn(
            'Bu ayki ek mesai kazancınız ${goldGrams.toStringAsFixed(2)} gr altın (\$${usdVal.toStringAsFixed(0)}) değerinde',
            'Your extra overtime equals ${goldGrams.toStringAsFixed(2)}g Gold (\$${usdVal.toStringAsFixed(0)} USD)',
          ),
          body: trEn(
            'Ana maaşınıza dokunmadan yalnızca bu ayın fazla mesai farkını birikime yönlendirerek "${settings.goalTitle}" hedefinize daha erken ulaşabilirsiniz.',
            'Routing only your overtime surplus directly into savings accelerates your "${settings.goalTitle}" target.',
          ),
          actionLabel: trEn('Hesap Ekstresi Al', 'View Statement'),
          targetTabIndex: 3,
        ),
      );
    }

    // 7) 2027 Köprü İzin Fırsatı
    insights.add(
      SmartInsightItem(
        category: trEn('İZİN OPTİMİZASYONU', 'BRIDGE HOLIDAYS'),
        title: trEn(
          '2027 resmi tatil köprüleriyle 5 gün izin kullanarak 29 gün dinlenme fırsatı',
          'Turn 5 annual leave days into 29 total rest days in 2027',
        ),
        body: trEn(
          'Ramazan ve Kurban Bayramı arifelerini yıllık izin bakiyenizle birleştirerek en düşük izin harcamasıyla maksimum dinlenme planı oluşturun.',
          'Combine half-day eves and public holidays on your roster to maximize consecutive vacation blocks.',
        ),
        actionLabel: trEn('Köprü Takvimine Git', 'View Bridge Planner'),
        targetTabIndex: 1,
      ),
    );

    if (annualOvertime >= 180) {
      insights.add(
        SmartInsightItem(
          category: trEn('MEVZUAT UYARISI', 'LEGAL OVERTIME CAP'),
          title: trEn(
            'Yıllık 270 saat yasal fazla mesai sınırının %${((annualOvertime / 270) * 100).toStringAsFixed(0)}\'ine ulaştınız',
            'Reached ${((annualOvertime / 270) * 100).toStringAsFixed(0)}% of the 270h annual legal overtime cap',
          ),
          body: trEn(
            '4857 sayılı İş Kanunu gereği yıllık 270 saati aşan fazla çalışmaların imzalı puantaj ekstresiyle belgelenmesi haklarınız açısından kritiktir.',
            'Documenting hours above the 270h statutory threshold via signed PDF timesheets protects your payroll claims.',
          ),
          actionLabel: trEn('PDF Puantaj İndir', 'Export PDF Timesheet'),
          targetTabIndex: 3,
        ),
      );
    }

    return insights;
  }
}
