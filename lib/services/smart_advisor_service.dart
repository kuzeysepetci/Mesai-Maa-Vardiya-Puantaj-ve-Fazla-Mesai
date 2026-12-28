import '../models/work_models.dart';
import 'live_data_service.dart';
import 'payroll_engine_2027.dart';

class SmartInsightItem {
  final String category;
  final String title;
  final String body;
  final String actionLabel;
  final int targetTabIndex;

  const SmartInsightItem({
    required this.category,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.targetTabIndex,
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
          category: trEn('VERGİ PROJEKSİYONU', 'TAX PROJECTION'),
          title: trEn(
            '${first27.monthName} ayında %27 vergi dilimine geçiş öngörülüyor',
            '27% income tax bracket projected starting ${first27.monthName}',
          ),
          body: trEn(
            'Yılın ikinci yarısında nakit mesai yerine 4857 m.41 kapsamında 1,5 kat serbest zaman (ücretli izin) talep etmek vergi kaybına karşı daha avantajlı olabilir.',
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
          category: trEn('VERGİ ÖNGÖRÜSÜ', 'TAX FORECAST'),
          title: trEn(
            '${first20.monthName} itibarıyla %20 gelir vergisi dilimi başlıyor',
            '20% progressive tax bracket starts in ${first20.monthName}',
          ),
          body: trEn(
            'Asgari ücret vergi istisnası ana maaşınızı korusa da yüksek fazla mesai yapılan aylarda net kesinti artacaktır. Bordro denetçisiyle farkı kontrol edin.',
            'Minimum wage tax exemption shields base pay, but heavy overtime months incur higher withholding. Verify with the Payslip Auditor.',
          ),
          actionLabel: trEn('Bordro Denetçisi', 'Open Payslip Auditor'),
          targetTabIndex: 2,
        ),
      );
    }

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
            'Ana maaşınıza dokunmadan yalnızca bu ayın fazla mesai farkını birikime yönlendirerek "${settings.goalTitle}" hedefinize planlanandan daha erken ulaşabilirsiniz.',
            'Routing only your overtime surplus directly into savings accelerates your "${settings.goalTitle}" target without touching base pay.',
          ),
          actionLabel: trEn('Hesap Ekstresi Al', 'View Statement'),
          targetTabIndex: 3,
        ),
      );
    }

    if (summary.overtimeHours >= 12) {
      final freeDays = (summary.overtimeHours * 1.5) / 7.5;
      insights.add(
        SmartInsightItem(
          category: trEn('4857 İŞ KANUNU HAKKI', 'COMPENSATORY LEAVE'),
          title: trEn(
            '+${summary.overtimeHours.toStringAsFixed(1)} saat mesai = ${freeDays.toStringAsFixed(1)} iş günü serbest zaman hakkı',
            '+${summary.overtimeHours.toStringAsFixed(1)}h overtime = ${freeDays.toStringAsFixed(1)} paid leave days',
          ),
          body: trEn(
            'İş Kanunu m.41 uyarınca fazla çalışma ücretini nakit almak yerine 6 ay içinde zamlı serbest zaman olarak kullanma hakkınız saklıdır.',
            'Under Labor Law Art. 41, you may convert overtime hours into 1.5x paid time-off within 6 months.',
          ),
          actionLabel: trEn('Araçları Gör', 'Open Calculators'),
          targetTabIndex: 3,
        ),
      );
    }

    insights.add(
      SmartInsightItem(
        category: trEn('İZİN OPTİMİZASYONU', 'BRIDGE HOLIDAYS'),
        title: trEn(
          '2027 resmi tatil köprüleriyle 5 gün izin kullanarak 29 gün dinlenme fırsatı',
          'Turn 5 annual leave days into 29 total rest days in 2027',
        ),
        body: trEn(
          'Ramazan ve Kurban Bayramı arifelerini yıllık izin bakiyenizle birleştirerek en düşük izin harcamasıyla maksimum dinlenme planı oluşturabilirsiniz.',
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
