import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/work_models.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/brand_logo.dart';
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

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1060),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
        _buildProBannerCard(context, theme, s),
        const SizedBox(height: 14),
        _buildRealNotificationCenterCard(context, theme, ctrl),
        const SizedBox(height: 14),
        StyledCard(
          theme: theme,
          onTap: () => showQuickOnboardingSheet(context, ctrl),
          child: Row(
            children: [
              Icon(Icons.account_balance_wallet_outlined, color: theme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Maaş & Vardiya Kurulum Sihirbazı',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    Text(
                      '2027 asgari ücret veya sözleşme parametrelerinizi hızlıca güncelleyin.',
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
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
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
        const SizedBox(height: 14),
        StyledCard(
          theme: theme,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Maaş, Yan Hak, İzin & Hesap Kesim Parametreleri',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad (Resmi Puantaj & Dilekçede Yer Alır)',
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
                'Yıllık Ücretli İzin Hakkı (4857 Kıdeme Göre)',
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
                'Maaş Hesap Kesim Günü',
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
                      label: Text(
                          day == 1 ? 'Ayın 1\'i (Standart)' : 'Ayın $day\'i'),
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
                        labelText: 'Birikim Hedefi Tanımı',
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
                        content: Text('Hesap parametreleri kaydedildi.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text(
                    'Parametreleri Kaydet',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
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
                'Kurumsal Görünüm Temaları',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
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
                      child: Icon(Icons.circle, color: preset.primary, size: 16),
                    ),
                    title: Row(
                      children: [
                        Text(
                          preset.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: theme.textPrimary,
                          ),
                        ),
                        if (preset.isProTheme && !s.hasActivePro) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: theme.secondary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              'PRO',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: theme.secondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      '${preset.inspiredBy} • ${preset.subtitle}',
                      style: TextStyle(
                          fontSize: 11.5, color: theme.textSecondary),
                    ),
                    trailing: s.themeId == preset.id
                        ? Icon(Icons.check_circle_rounded, color: theme.primary)
                        : null,
                    onTap: () {
                      if (preset.isProTheme && !s.hasActivePro) {
                        showProPaywallModal(context, ctrl);
                        return;
                      }
                      ctrl.setTheme(preset.id);
                    },
                  ),
                ),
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
                'Veri Güvenliği & Yedekleme',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                  color: theme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tüm maaş ve puantaj verileriniz dış sunuculara gönderilmeden yerel cihaz hafızasında tutulur.',
                style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        final downloaded = ctrl.downloadBackupFileDirectly();
                        if (!downloaded) {
                          final json = ctrl.exportBackupJson();
                          Clipboard.setData(ClipboardData(text: json));
                          SharePlus.instance.share(ShareParams(text: json));
                        }
                        ctrl.dispatchRealNotification(
                          title: ctrl.trEn('Yedek Dosyası İndirildi',
                              'Backup File Downloaded'),
                          body: 'Mesai_Ve_Maas_2027_Yedek.json',
                        );
                      },
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: Text(ctrl.trEn(
                          'Dosya İndir (.json)', 'Download Backup (.json)')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final restored = await ctrl.pickAndRestoreBackupFile();
                        if (!restored && context.mounted) {
                          _showRestoreBackupDialog(context);
                        }
                      },
                      icon: const Icon(Icons.folder_open_rounded, size: 17),
                      label: Text(ctrl.trEn(
                          'Dosyadan Yükle', 'Restore from File')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildKuzeyStudioCorporateCard(theme),
      ],
    ),
      ),
    );
  }

  Widget _buildRealNotificationCenterCard(
    BuildContext context,
    AppThemePreset theme,
    AppController ctrl,
  ) {
    final t = ctrl.trEn;
    final perm = PlatformBridge.notificationPermissionStatus;
    return StyledCard(
      theme: theme,
      borderColor: theme.secondary.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_active_rounded,
                  color: theme.secondary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t('Canlı Sistem Bildirimi & Vardiya Alarm Merkezi',
                      'Live System Push & Shift Alarm Center'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (perm == 'granted' ? theme.primary : theme.secondary)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  perm == 'granted'
                      ? t('İZİN AKTİF', 'ENABLED')
                      : t('İZİN BEKLİYOR', 'READY'),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: perm == 'granted' ? theme.primary : theme.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            t(
              'Windows / Chrome masaüstü ve mobil bildirimleri sesli uyarı + Dynamic Island kapsülü ile gerçek zamanlı iletilir.',
              'Sends real OS/Browser push notifications with two-tone fintech chime and Dynamic Island banner.',
            ),
            style: TextStyle(fontSize: 12, color: theme.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await PlatformBridge.requestNotificationPermission();
                    if (mounted) setState(() {});
                    await ctrl.dispatchRealNotification(
                      title: t('🔔 Kuzey Studio • Bildirim Aktif',
                          '🔔 Kuzey Studio • Push Active'),
                      body: t(
                        'Vardiya ve fazla mesai uyarılarınız artık doğrudan cihazınıza iletilecek.',
                        'Your shift and overtime alerts will now be delivered natively.',
                      ),
                    );
                  },
                  icon: const Icon(Icons.notifications_rounded, size: 17),
                  label: Text(
                    t('Şimdi Bildirim Gönder', 'Send Push Now'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      ctrl.scheduleRealShiftReminderCountdown(seconds: 5),
                  icon: const Icon(Icons.alarm_rounded, size: 17),
                  label: Text(
                    t('5sn Sonra Alarm Çaldır', '5s Delayed Alarm'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKuzeyStudioCorporateCard(AppThemePreset theme) {
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          BrandLogoMark(
            size: 42,
            primary: theme.primary,
            secondary: theme.secondary,
            darkSurface: theme.isDark,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'KUZEY STUDIO',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.9,
                        color: theme.secondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.verified_rounded,
                        size: 14, color: theme.primary),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Mesai & Maaş 2027 • Kurumsal Puantaj ve Bordro Sistemi',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: theme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Sürüm 3.0 • 4857 İş Kanunu & 2027 Vergi Mevzuatı Uyumlu',
                  style: TextStyle(fontSize: 11, color: theme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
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
              TextStyle(fontWeight: FontWeight.w800, color: theme.textPrimary),
        ),
        content: TextField(
          controller: pasteCtrl,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Daha önce aldığınız JSON yedek metnini yapıştırın...',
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
                        ? 'Yedek verileri başarıyla geri yüklendi.'
                        : 'Geçersiz yedek formatı.',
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
        Color(0xFF0C1524),
        Color(0xFF142236),
        Color(0xFF0E2321)
      ],
      borderColor: const Color(0xFFD4AF37).withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const BrandLogoMark(
                size: 34,
                primary: Color(0xFF10B981),
                secondary: Color(0xFFD4AF37),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.hasActivePro
                          ? 'KUZEY STUDIO • PRO HESAP AKTİF'
                          : 'KUZEY STUDIO • 2027 LANSMAN İNDİRİMİ (%60)',
                      style: const TextStyle(
                        color: Color(0xFFD4AF37),
                        fontWeight: FontWeight.w900,
                        fontSize: 10.5,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      s.hasActivePro
                          ? 'Tüm Kurumsal Bordro ve Excel Modülleri Açık'
                          : 'Mesai & Maaş PRO Kurumsal Paket',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.hasActivePro
                ? 'Reklamsız kullanım, Excel muhasebe çıktısı, İK inceleme dilekçesi ve çoklu iş yeri hesapları aktif.'
                : 'Yıllık PRO pakette kısa süreli 399,99 ₺ yerine 159,99 ₺/yıl (aylık 13,30 ₺) avantajıyla Excel çıktısı, tam vergi projeksiyonu ve resmi İK dilekçesini açın.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.82),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          if (!s.hasActivePro)
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD4AF37),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () =>
                        showProPaywallModal(context, widget.controller),
                    child: const Text(
                      'İndirimli Paketleri İncele',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                  ),
                  onPressed: () =>
                      _simulateRewardedAdUnlock(context, widget.controller),
                  child: const Text(
                    '24s Ücretsiz Dene',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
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
                  'Standart Görünümü Test Et',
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
            title: const Text('Sponsorlu Tanıtım (24 Saat PRO)'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Kısa tanıtım tamamlandığında tüm PRO özellikler 24 saat boyunca ücretsiz tanımlanacaktır.',
                ),
                const SizedBox(height: 16),
                CircularProgressIndicator(value: (4 - secondsLeft) / 3.0),
                const SizedBox(height: 10),
                Text(
                  '$secondsLeft saniye...',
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
        content: Text('24 saatlik PRO erişimi hesabınıza tanımlandı.'),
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
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final plans = [
            (
              'Aylık Esnek Plan',
              '44,99 ₺ / ay',
              '',
              'İstediğiniz an iptal edilebilir',
              ''
            ),
            (
              'Yıllık Lansman Paketi',
              '159,99 ₺ / yıl',
              '399,99 ₺',
              'Aylık 13,30 ₺ • 3 gün ücretsiz deneme dahil',
              '%60 İNDİRİM'
            ),
            (
              'Ömür Boyu Tek Lisans',
              '449,99 ₺',
              '899,99 ₺',
              'Tek seferlik ödeme, süresiz tam erişim',
              'KURUMSAL'
            ),
          ];

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BrandLogoMark(
                        size: 38,
                        primary: theme.primary,
                        secondary: theme.secondary,
                        darkSurface: theme.isDark,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KUZEY STUDIO • ÖZEL TEKLİF',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                                color: theme.secondary,
                              ),
                            ),
                            Text(
                              'Mesai & Maaş 2027 PRO',
                              style: TextStyle(
                                fontSize: 18.5,
                                fontWeight: FontWeight.w800,
                                color: theme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final feat in [
                    'Muhasebe uyumlu Excel (.CSV) ve imzasız resmi A4 PDF puantaj',
                    'Bordro fark denetiminde resmi İK inceleme dilekçesi oluşturma',
                    'Mayıs–Aralık yıl sonu kümülatif vergi dilimi tam kırılımı',
                    'Çoklu iş yeri / ek gelir hesabı ve sıfır reklam deneyimi',
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3.5),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              size: 16, color: theme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              feat,
                              style: TextStyle(
                                fontSize: 12,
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
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: selectedPlan == i
                              ? theme.primary.withValues(alpha: 0.12)
                              : theme.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selectedPlan == i
                                ? theme.primary
                                : theme.cardBorder,
                            width: selectedPlan == i ? 1.7 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selectedPlan == i
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              size: 20,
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
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: theme.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (plans[i].$5.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: theme.secondary,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            plans[i].$5,
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    plans[i].$4,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (plans[i].$3.isNotEmpty)
                                  Text(
                                    plans[i].$3,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      decoration: TextDecoration.lineThrough,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                Text(
                                  plans[i].$2,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                    color: theme.primary,
                                  ),
                                ),
                              ],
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
                            content:
                                Text('Kuzey Studio PRO paketi etkinleştirildi.'),
                          ),
                        );
                      },
                      child: Text(
                        selectedPlan == 1
                            ? '3 Gün Ücretsiz Başlat (Sonra 159,99 ₺/yıl)'
                            : 'Seçili Paketi Etkinleştir',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _simulateRewardedAdUnlock(context, controller);
                      },
                      child: Text(
                        'Kısa tanıtım izleyerek 24 saat ücretsiz PRO dene',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: theme.textSecondary,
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
