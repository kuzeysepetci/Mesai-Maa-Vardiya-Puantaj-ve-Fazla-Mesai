import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/work_models.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/onboarding_sheet.dart';

class SettingsAndProScreen extends StatefulWidget {
  final AppController controller;
  const SettingsAndProScreen({super.key, required this.controller});

  @override
  State<SettingsAndProScreen> createState() => _SettingsAndProScreenState();
}

class _SettingsAndProScreenState extends State<SettingsAndProScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _salaryCtrl;
  late TextEditingController _dailyWageCtrl;
  late TextEditingController _allowanceCtrl;
  late TextEditingController _deductionCtrl;
  late TextEditingController _goalTitleCtrl;
  late TextEditingController _goalAmountCtrl;
  late TextEditingController _locationCtrl;

  @override
  void initState() {
    super.initState();
    _syncControllersFromSettings();
  }

  void _syncControllersFromSettings() {
    final s = widget.controller.settings;
    _nameCtrl = TextEditingController(text: s.fullName);
    _salaryCtrl =
        TextEditingController(text: s.baseNetSalary.toStringAsFixed(0));
    _dailyWageCtrl =
        TextEditingController(text: s.dailyWage.toStringAsFixed(0));
    _allowanceCtrl =
        TextEditingController(text: s.monthlyAllowances.toStringAsFixed(0));
    _deductionCtrl =
        TextEditingController(text: s.monthlyDeductions.toStringAsFixed(0));
    _goalTitleCtrl = TextEditingController(text: s.goalTitle);
    _goalAmountCtrl =
        TextEditingController(text: s.goalTargetAmount.toStringAsFixed(0));
    _locationCtrl = TextEditingController(text: s.workplaceLocationName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _salaryCtrl.dispose();
    _dailyWageCtrl.dispose();
    _allowanceCtrl.dispose();
    _deductionCtrl.dispose();
    _goalTitleCtrl.dispose();
    _goalAmountCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final s = ctrl.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      children: [
        _buildProBannerCard(context, theme, s),
        const SizedBox(height: 14),
        StyledCard(
          theme: theme,
          onTap: () => showQuickOnboardingSheet(context, ctrl),
          child: Row(
            children: [
              Icon(Icons.rocket_launch_rounded, color: theme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hızlı Kurulum Sihirbazını Tekrar Aç',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      '2027 asgari ücret veya yeni vardiya düzenini 20 saniyede baştan kur.',
                      style:
                          TextStyle(fontSize: 11.5, color: theme.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: theme.textSecondary),
            ],
          ),
        ),
        const SizedBox(height: 14),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Çalışma Modeli (${s.activeWorkplace.name})',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              for (final mode in WorkMode.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    s.workMode == mode
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: s.workMode == mode
                        ? theme.primary
                        : theme.textSecondary,
                  ),
                  title: Text(
                    mode.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    mode.subtitle,
                    style:
                        TextStyle(fontSize: 11.5, color: theme.textSecondary),
                  ),
                  onTap: () => ctrl.updateSettings(s.copyWith(workMode: mode)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Maaş, Katsayı, İzin & Hesap Kesim Günü',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad (PDF & İK Dilekçesinde Görünür)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _salaryCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Aylık Net Maaş (₺)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _dailyWageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Günlük Yevmiye (₺)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _allowanceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Yol + Yemek Yan Hak (₺)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _deductionCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Avans / BES Kesinti (₺)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Yıllık Ücretli İzin Hakkın (4857 Kıdeme Göre: 14 / 20 / 26 Gün)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final days in [14, 20, 26, 30])
                    ChoiceChip(
                      label: Text('$days Gün'),
                      selected: s.annualLeaveEntitlement == days,
                      onSelected: (_) => ctrl.updateSettings(
                          s.copyWith(annualLeaveEntitlement: days)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Maaş Hesap Kesim Günü (Ayın 15\'i - 15\'i çalışanlar için)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: theme.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final day in [1, 5, 10, 15, 20])
                    ChoiceChip(
                      label:
                          Text(day == 1 ? 'Ayın 1\'i (Standart)' : 'Ayın $day\'i'),
                      selected: s.payCutoffDay == day,
                      onSelected: (_) =>
                          ctrl.updateSettings(s.copyWith(payCutoffDay: day)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _goalTitleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Hedef Kumbarası Adı',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _goalAmountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Hedef Tutar (₺)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ctrl.updateSettings(
                      s.copyWith(
                        fullName: _nameCtrl.text.trim().isEmpty
                            ? s.fullName
                            : _nameCtrl.text.trim(),
                        baseNetSalary: double.tryParse(_salaryCtrl.text) ??
                            s.baseNetSalary,
                        dailyWage: double.tryParse(_dailyWageCtrl.text) ??
                            s.dailyWage,
                        monthlyAllowances:
                            double.tryParse(_allowanceCtrl.text) ??
                                s.monthlyAllowances,
                        monthlyDeductions:
                            double.tryParse(_deductionCtrl.text) ??
                                s.monthlyDeductions,
                        goalTitle: _goalTitleCtrl.text.trim().isEmpty
                            ? s.goalTitle
                            : _goalTitleCtrl.text.trim(),
                        goalTargetAmount:
                            double.tryParse(_goalAmountCtrl.text) ??
                                s.goalTargetAmount,
                        workplaceLocationName:
                            _locationCtrl.text.trim().isEmpty
                                ? s.workplaceLocationName
                                : _locationCtrl.text.trim(),
                        hasCompletedOnboarding: true,
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Maaş ve hesaplama ayarları güncellendi! ✅'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text(
                    'Ayarları Kaydet',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Akıllı Vardiya Alarmı & İş Yeri GPS Konum Radarı',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Vardiyaya Göre Otomatik Hatırlatıcı Alarm',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: theme.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Vardiya saatinden ${s.alarmMinutesBeforeShift} dk önce otomatik uyarı verir',
                  style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
                ),
                value: s.smartShiftAlarmEnabled,
                onChanged: (v) =>
                    ctrl.updateSettings(s.copyWith(smartShiftAlarmEnabled: v)),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final mins in [30, 45, 60, 90])
                    ChoiceChip(
                      label: Text('$mins dk önce'),
                      selected: s.alarmMinutesBeforeShift == mins,
                      onSelected: (_) => ctrl.updateSettings(
                          s.copyWith(alarmMinutesBeforeShift: mins)),
                    ),
                ],
              ),
              const Divider(height: 22),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'İş Yeri Konum Radarı (GPS Mesai Hatırlatıcı)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: theme.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'İş yeri bölgesine giriş/çıkışta canlı sayacı başlatmayı hatırlatır',
                  style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
                ),
                value: s.geofenceReminderEnabled,
                onChanged: (v) =>
                    ctrl.updateSettings(s.copyWith(geofenceReminderEnabled: v)),
              ),
              TextField(
                controller: _locationCtrl,
                decoration: const InputDecoration(
                  labelText: 'İş Yeri Bölge Etiketi',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tema Galerisi (Rakipler & Yeni Nesil Görünümler)',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final preset in AppThemes.presets)
                Card(
                  color: theme.surfaceAlt,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: preset.background,
                      child:
                          Icon(Icons.palette_rounded, color: preset.primary),
                    ),
                    title: Text(
                      '${preset.name} • ${preset.inspiredBy}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: theme.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      preset.subtitle,
                      style: TextStyle(
                          fontSize: 11.5, color: theme.textSecondary),
                    ),
                    trailing: s.themeId == preset.id
                        ? Icon(Icons.check_circle_rounded, color: theme.primary)
                        : null,
                    onTap: () => ctrl.setTheme(preset.id),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.security_rounded, color: theme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sıfır Veri Kaybı: Yedek Al & Geri Yükle',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: theme.textPrimary,
                          ),
                        ),
                        Text(
                          'Telefon değiştirirken tüm mesai geçmişini JSON yedeğiyle koru.',
                          style: TextStyle(
                              fontSize: 11.5, color: theme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        final json = ctrl.exportBackupJson();
                        Clipboard.setData(ClipboardData(text: json));
                        SharePlus.instance.share(ShareParams(text: json));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Yedek panoya kopyalandı ve paylaşıldı!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Yedek Dışa Aktar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showRestoreBackupDialog(context),
                      icon: const Icon(Icons.restore_rounded, size: 18),
                      label: const Text('Yedek Geri Yükle'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showRestoreBackupDialog(BuildContext context) {
    final theme = widget.controller.currentTheme;
    final pasteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surface,
        title: Text(
          'JSON Yedeğini Geri Yükle',
          style:
              TextStyle(fontWeight: FontWeight.w900, color: theme.textPrimary),
        ),
        content: TextField(
          controller: pasteCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Daha önce aldığın JSON yedek metnini buraya yapıştır...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final ok =
                  widget.controller.importBackupJson(pasteCtrl.text.trim());
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Tüm verilerin başarıyla geri yüklendi! 🎉'
                        : 'Geçersiz yedek formatı, lütfen JSON metnini kontrol et.',
                  ),
                ),
              );
            },
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
  }

  Widget _buildProBannerCard(
    BuildContext context,
    AppThemePreset theme,
    UserSettings s,
  ) {
    return StyledCard(
      theme: theme,
      gradient: const [
        Color(0xFF1E1B4B),
        Color(0xFF311042),
        Color(0xFF064E3B)
      ],
      borderColor: const Color(0xFFFFB300),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded,
                  color: Color(0xFFFFD54F), size: 26),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.hasActivePro
                      ? 'Mesai & Maaş PRO Aktif!'
                      : 'Mesai & Maaş PRO + Ödüllü Reklam Köprüsü',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.hasActivePro
                ? 'Tüm reklamlar kaldırıldı, filigransız İK PDF/Excel raporu ve tüm temalar açık.'
                : 'Reklamsız deneyim, filigransız resmi PDF puantaj, çoklu iş yeri, otomatik bulut yedek ve tüm özel temalar.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 12),
          if (!s.hasActivePro)
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB300),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () =>
                        showProPaywallModal(context, widget.controller),
                    child: const Text(
                      'PRO Paketleri Gör',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    onPressed: () =>
                        _simulateRewardedAdUnlock(context, widget.controller),
                    icon: const Icon(Icons.play_circle_fill_rounded, size: 17),
                    label: const Text(
                      'İzle 24s Aç',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            )
          else
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    widget.controller.activatePro(lifetimeOrSub: false),
                child: const Text(
                  'Ücretsiz Görünümü Test Et',
                  style: TextStyle(color: Colors.white70, fontSize: 11.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> _simulateRewardedAdUnlock(
    BuildContext context, AppController controller) async {
  int secondsLeft = 3;
  Timer? timer;
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          timer ??= Timer.periodic(const Duration(seconds: 1), (t) {
            if (secondsLeft <= 1) {
              t.cancel();
              if (Navigator.of(ctx).canPop()) {
                Navigator.of(ctx).pop();
              }
            } else {
              setDialogState(() => secondsLeft--);
            }
          });
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.ondemand_video_rounded, color: Color(0xFFFFB300)),
                SizedBox(width: 8),
                Expanded(child: Text('Ödüllü Video Reklam (AdMob)')),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Yüksek eCPM (\$2-\$6+) ödüllü video simülasyonu çalışıyor. Süre bitince 24 saat ücretsiz PRO açılacak!',
                ),
                const SizedBox(height: 16),
                CircularProgressIndicator(value: (4 - secondsLeft) / 3.0),
                const SizedBox(height: 10),
                Text(
                  '$secondsLeft saniye kaldı...',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  timer?.cancel();
  controller.unlockRewardedPro24h();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tebrikler! 24 Saatlik Mesai & Maaş PRO açıldı! 🎉'),
      ),
    );
  }
}

void showProPaywallModal(BuildContext context, AppController controller) {
  final theme = controller.currentTheme;
  int selectedPlan = 1;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final plans = [
            ('Aylık Esnek PRO', '49,99 ₺ / ay', 'İstediğin zaman iptal et', ''),
            (
              'Yıllık PRO • 3 Gün Ücretsiz Dene',
              '249,99 ₺ / yıl',
              'Aylık sadece 20,80 ₺\'ye gelir',
              '%58 İNDİRİM'
            ),
            (
              'Ömür Boyu (Lifetime) Tek Ödeme',
              '599,99 ₺',
              'Abonelik yok, sonsuza kadar senin',
              'EN SEVİLEN'
            ),
          ];

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.workspace_premium_rounded,
                          color: theme.secondary, size: 28),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Mesai & Maaş 2027 PRO',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final feat in [
                    'Filigransız İK\'ya hazır resmi Türkçe PDF & Excel puantaj',
                    'Akıllı Bordro Fark Dedektörü & hazır İK itiraz dilekçesi',
                    'Sınırsız Çoklu İş Yeri / Ek Gelir takibi & tüm Neon temalar',
                    'Sıfır reklam + tam veri yedekleme ve 2027 Vergi Radarı',
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              size: 17, color: theme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              feat,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: theme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  for (int i = 0; i < plans.length; i++)
                    GestureDetector(
                      onTap: () => setModalState(() => selectedPlan = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: selectedPlan == i
                              ? theme.primary.withValues(alpha: 0.14)
                              : theme.surfaceAlt,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selectedPlan == i
                                ? theme.primary
                                : theme.cardBorder,
                            width: selectedPlan == i ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selectedPlan == i
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: selectedPlan == i
                                  ? theme.primary
                                  : theme.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          plans[i].$1,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13.5,
                                            color: theme.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (plans[i].$4.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: theme.secondary,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            plans[i].$4,
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    plans[i].$3,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              plans[i].$2,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14.5,
                                color: theme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        HapticFeedback.heavyImpact();
                        controller.activatePro(lifetimeOrSub: true);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'PRO sürüm etkinleştirildi! Tüm kilitler açıldı 🚀',
                            ),
                          ),
                        );
                      },
                      child: Text(
                        selectedPlan == 1
                            ? '3 Gün Ücretsiz Başlat (Sonra 249,99 ₺/yıl)'
                            : 'Hemen PRO\'ya Geç',
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 14.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _simulateRewardedAdUnlock(context, controller);
                      },
                      icon: Icon(Icons.play_circle_outline_rounded,
                          size: 18, color: theme.secondary),
                      label: Text(
                        'Ödeme yapmak istemiyor musun? 1 Reklam İzle → 24 Saat PRO Aç',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: theme.secondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
