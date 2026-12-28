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
    final insights = <SmartInsightItem>[];

    final estGross =
        PayrollEngine2027.estimateGrossFromNetJanuary(settings.baseNetSalary);
    final radar = PayrollEngine2027.simulate12MonthTaxRadar(
      estimatedMonthlyGross: estGross,
    );

    // 1) Vergi dilimi geçiş öngörüsü
    final first20 = radar.where((m) => m.bracketPercent >= 20).firstOrNull;
    final first27 = radar.where((m) => m.bracketPercent >= 27).firstOrNull;
    if (first27 != null && settings.baseNetSalary > PayrollEngine2027.minWageNet2027 + 1500) {
      insights.add(
        SmartInsightItem(
          category: 'VERGİ PROJEKSİYONU',
          title: '${first27.monthName} ayında %27 vergi dilimine geçiş öngörülüyor',
          body:
              'Yılın ikinci yarısında nakit mesai yerine 4857 m.41 kapsamında 1,5 kat serbest zaman (ücretli izin) talep etmek vergi kaybına karşı daha avantajlı olabilir.',
          actionLabel: 'Vergi Tablosunu İncele',
          targetTabIndex: 2,
        ),
      );
    } else if (first20 != null &&
        settings.baseNetSalary > PayrollEngine2027.minWageNet2027 + 500) {
      insights.add(
        SmartInsightItem(
          category: 'VERGİ ÖNGÖRÜSÜ',
          title: '${first20.monthName} itibarıyla %20 gelir vergisi dilimi başlıyor',
          body:
              'Asgari ücret vergi istisnası ana maaşınızı korusa da yüksek fazla mesai yapılan aylarda net kesinti artacaktır. Bordro denetçisiyle farkı kontrol edin.',
          actionLabel: 'Bordro Denetçisi',
          targetTabIndex: 2,
        ),
      );
    }

    // 2) Ek mesai alım gücü & altın/döviz koruma önerisi
    if (summary.totalExtraEarnings >= 1500 && market.gramGoldTry > 0) {
      final goldGrams = summary.totalExtraEarnings / market.gramGoldTry;
      final usdVal = summary.totalExtraEarnings / market.usdTry;
      insights.add(
        SmartInsightItem(
          category: 'ALIM GÜCÜ & BİRİKİM',
          title:
              'Bu ayki ek mesai kazancınız ${goldGrams.toStringAsFixed(2)} gr altın (\$${usdVal.toStringAsFixed(0)}) değerinde',
          body:
              'Ana maaşınıza dokunmadan yalnızca bu ayın fazla mesai farkını birikime yönlendirerek "${settings.goalTitle}" hedefinize planlanandan daha erken ulaşabilirsiniz.',
          actionLabel: 'Hesap Ekstresi Al',
          targetTabIndex: 3,
        ),
      );
    }

    // 3) Serbest zaman veya resmi tatil hatırlatması
    if (summary.overtimeHours >= 12) {
      final freeDays = (summary.overtimeHours * 1.5) / 7.5;
      insights.add(
        SmartInsightItem(
          category: '4857 İŞ KANUNU HAKKI',
          title:
              '+${summary.overtimeHours.toStringAsFixed(1)} saat mesai = ${freeDays.toStringAsFixed(1)} iş günü serbest zaman hakkı',
          body:
              'İş Kanunu m.41 uyarınca fazla çalışma ücretini nakit almak yerine 6 ay içinde zamlı serbest zaman olarak kullanma hakkınız saklıdır.',
          actionLabel: 'Araçları Gör',
          targetTabIndex: 3,
        ),
      );
    }

    // 4) 2027 Köprü İzin Verimliliği
    insights.add(
      const SmartInsightItem(
        category: 'İZİN OPTİMİZASYONU',
        title: '2027 resmi tatil köprüleriyle 5 gün izin kullanarak 29 gün dinlenme fırsatı',
        body:
            'Ramazan ve Kurban Bayramı arifelerini yıllık izin bakiyenizle birleştirerek en düşük izin harcamasıyla maksimum dinlenme planı oluşturabilirsiniz.',
        actionLabel: 'Köprü Takvimine Git',
        targetTabIndex: 1,
      ),
    );

    // 5) Yıllık 270 saat yasal sınır uyarısı
    if (annualOvertime >= 180) {
      insights.add(
        SmartInsightItem(
          category: 'MEVZUAT UYARISI',
          title:
              'Yıllık 270 saat yasal fazla mesai sınırının %${((annualOvertime / 270) * 100).toStringAsFixed(0)}\'ine ulaştınız',
          body:
              '4857 sayılı İş Kanunu gereği yıllık 270 saati aşan fazla çalışmaların imzalı puantaj ekstresiyle belgelenmesi haklarınız açısından kritiktir.',
          actionLabel: 'PDF Puantaj İndir',
          targetTabIndex: 3,
        ),
      );
    }

    return insights;
  }
}
