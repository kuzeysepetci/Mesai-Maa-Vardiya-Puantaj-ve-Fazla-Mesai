import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../config/monetization_config.dart';
import '../models/work_models.dart';
import '../services/monetization_service.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 168),
          children: [
        StaggeredReveal(
          index: 0,
          child: _buildProBannerCard(context, theme, s),
        ),
        const SizedBox(height: 14),
        StaggeredReveal(
          index: 1,
          child: _buildOccupationAndAutomationCard(context, theme, ctrl, s),
        ),
        const SizedBox(height: 14),
        StaggeredReveal(
          index: 2,
          child: _buildRealNotificationCenterCard(context, theme, ctrl),
        ),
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
        _buildLegislation2027SummaryCard(theme),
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
    final s = ctrl.settings;
    final perm = PlatformBridge.notificationPermissionStatus;
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_none_rounded,
                  color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t('Vardiya Hatırlatma & Bildirimler',
                      'Shift Reminders & Notifications'),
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
                  color: (perm == 'granted' ? theme.accent : theme.primary)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  perm == 'granted'
                      ? t('AKTİF', 'ACTIVE')
                      : t('AÇILABİLİR', 'READY'),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: perm == 'granted' ? theme.accent : theme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              t('Vardiya Öncesi Otomatik Hatırlatma',
                  'Automatic Pre-Shift Reminder'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: theme.textPrimary,
              ),
            ),
            subtitle: Text(
              t(
                'Sıradaki vardiyandan önce seçtiğin sürede sessiz hatırlatma gönderir.',
                'Sends a gentle alert before your upcoming shift starts.',
              ),
              style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
            ),
            value: s.smartShiftAlarmEnabled,
            onChanged: (v) async {
              bool granted = true;
              if (v) {
                granted = await PlatformBridge.requestNotificationPermission();
              }
              ctrl.updateSettings(
                s.copyWith(smartShiftAlarmEnabled: v),
                protectHistoryOnRaise: false,
              );
              if (mounted) setState(() {});
              if (v && !granted && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Bildirim izni eksik; vardiya hatırlatmaları için telefon ayarlarından izin verin.',
                    ),
                  ),
                );
              }
            },
          ),
          if (s.smartShiftAlarmEnabled && perm == 'denied') ...[
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: theme.danger.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.danger.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 15, color: theme.danger),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      t(
                        'Bildirim izni kapalı; hatırlatmalar için telefon ayarlarından izin verin.',
                        'Notification permission is denied; enable it in device settings.',
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: theme.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (s.smartShiftAlarmEnabled) ...[
            const SizedBox(height: 6),
            Text(
              t('Hatırlatma Zamanı', 'Reminder Lead Time'),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final mins in [30, 60, 90])
                  ChoiceChip(
                    label: Text(
                      t('$mins dk önce', '${mins}m before'),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: s.alarmMinutesBeforeShift == mins,
                    onSelected: (_) => ctrl.updateSettings(
                      s.copyWith(alarmMinutesBeforeShift: mins),
                      protectHistoryOnRaise: false,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              onPressed: () async {
                final granted =
                    await PlatformBridge.requestNotificationPermission();
                if (mounted) setState(() {});
                if (!granted && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Bildirim izni eksik; telefon ayarlarından Mesai & Maaş bildirimlerine izin verin.',
                      ),
                    ),
                  );
                  return;
                }
                await ctrl.dispatchRealNotification(
                  title: t('Vardiya Hatırlatma Aktif',
                      'Shift Reminder Active'),
                  body: t(
                    'Vardiya ve maaş günü bildirimleriniz hazır.',
                    'Your shift and payday reminders are ready.',
                  ),
                );
              },
              icon: const Icon(Icons.notifications_active_outlined, size: 16),
              label: Text(
                t('Örnek Hatırlatma Gönder', 'Send Sample Reminder'),
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Ayarlar > Mevzuat: 2027 Temel Hesaplama Parametreleri (Salt Okunur Şeffaflık Özeti)
  Widget _buildLegislation2027SummaryCard(AppThemePreset theme) {
    Widget paramRow(String label, String value) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: theme.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 6,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.gavel_rounded, color: theme.primary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mevzuat • 2027 Temel Hesaplama Parametreleri',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: theme.surfaceAlt,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'SALT OKUNUR',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: theme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          paramRow(
            '2027 Asgari Ücret (Brüt / Net)',
            '${formatTL(PayrollEngine2027.minWageGross2027, decimals: 0)} / ${formatTL(PayrollEngine2027.minWageNet2027, decimals: 0)}',
          ),
          paramRow(
            'Gelir Vergisi Dilimleri',
            '%15 (240B) • %20 (500B) • %27 (1,9M) • %35 (6,7M)',
          ),
          paramRow(
            'Günlük Yemek İstisnası',
            '${PayrollEngine2027.dailyMealTaxExemption2027.toStringAsFixed(0)} ₺ / gün + KDV',
          ),
          paramRow(
            '2027 Kıdem Tazminatı Tavanı',
            formatTL(PayrollEngine2027.severanceCeiling2027, decimals: 0),
          ),
          paramRow(
            '4857 Yıllık Mesai Sınırı',
            '${PayrollEngine2027.legalAnnualOvertimeLimit.toStringAsFixed(0)} saat / yıl (225s baz)',
          ),
          const Divider(height: 16),
          Text(
            'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesi ve özel kesintilere göre farklılık gösterebilir.',
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: theme.textSecondary,
            ),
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
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () {
                        const feedback =
                            'Merhaba Kuzey Studio, Mesai & Maaş 2027 uygulaması hakkında önerim / geri bildirimim: ';
                        Clipboard.setData(
                            const ClipboardData(text: 'kuzeysepetci8@gmail.com'));
                        SharePlus.instance.share(
                          ShareParams(
                            text: feedback,
                            subject: 'Mesai & Maaş 2027 — Kullanıcı Önerisi',
                          ),
                        );
                        widget.controller.dispatchRealNotification(
                          title: 'Geri Bildiriminiz Bizim İçin Değerli',
                          body:
                              'Destek adresi (kuzeysepetci8@gmail.com) kopyalandı. Tüm isteklerinizi tek tek okuyup güncelliyoruz.',
                        );
                      },
                      icon: Icon(Icons.favorite_outline_rounded,
                          size: 14, color: theme.primary),
                      label: const Text(
                        'Bize Öneri / Eksik Yaz',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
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

  Widget _buildOccupationAndAutomationCard(
    BuildContext context,
    AppThemePreset theme,
    AppController ctrl,
    UserSettings s,
  ) {
    final t = ctrl.trEn;
    return StyledCard(
      theme: theme,
      borderColor: theme.primary.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(s.occupation.icon, color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t('Meslek Grubu & Otomatik Bordro Kuralları',
                      'Occupation Presets & Payroll Automations'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            s.occupation.shortRuleNote,
            style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final occ in OccupationType.values)
                ChoiceChip(
                  avatar: Icon(occ.icon, size: 15),
                  label: Text(occ.label, style: const TextStyle(fontSize: 11.5)),
                  selected: s.occupation == occ,
                  onSelected: (_) => ctrl.applyOccupationPreset(occ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.primary.withValues(alpha: 0.22)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded,
                    size: 16, color: theme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.occupation.helperTip,
                    style: TextStyle(
                      fontSize: 11.3,
                      height: 1.35,
                      color: theme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 22),
          Text(
            t('4857 m.68 Otomatik Mola Düşümü (3+ Saat Mesailerde)',
                'Auto Break Deduction on 3h+ Overtime Shifts'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: theme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              for (final (mins, lbl) in [
                (0, t('Kapalı (0 dk)', 'Off')),
                (30, '30 dk'),
                (45, '45 dk'),
                (60, '60 dk'),
              ])
                ChoiceChip(
                  label: Text(lbl, style: const TextStyle(fontSize: 11.5)),
                  selected: s.autoDeductBreakMinutes == mins,
                  onSelected: (_) => ctrl.updateSettings(
                    s.copyWith(autoDeductBreakMinutes: mins),
                    protectHistoryOnRaise: false,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(
              t('2027 Otomatik BES (%3 OKS) Kesintisi',
                  '2027 Auto Pension (3% BES) Deduction'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: theme.textPrimary,
              ),
            ),
            subtitle: Text(
              t('Brüt maaş üzerinden %3 zorunlu BES kesintisini otomatik düşer.',
                  'Automatically deducts 3% statutory pension contribution.'),
              style: TextStyle(fontSize: 11, color: theme.textSecondary),
            ),
            value: s.autoBesDeduction,
            onChanged: (v) => ctrl.updateSettings(
              s.copyWith(autoBesDeduction: v),
              protectHistoryOnRaise: false,
            ),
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
    return Metallic3DHeroCard(
      gradientColors: theme.heroGradient,
      borderColor: const Color(0xFF10E898).withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const MetallicBankChipIcon(),
              const SizedBox(width: 10),
              const BrandLogoMark(
                size: 32,
                primary: Color(0xFF10E898),
                secondary: Color(0xFF38BDF8),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.hasActivePro
                          ? 'KUZEY STUDIO  •  PRO METAL AKTİF'
                          : 'KUZEY STUDIO  •  2027 LANSMAN AVANTAJI',
                      style: const TextStyle(
                        color: Color(0xFF6EE7B7),
                        fontWeight: FontWeight.w900,
                        fontSize: 10.5,
                        letterSpacing: 0.9,
                      ),
                    ),
                    Text(
                      s.hasActivePro
                          ? 'Tüm Kurumsal Bordro ve Excel Modülleri Açık'
                          : 'Mesai & Maaş PRO Kurumsal Paket',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (!s.hasActivePro)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10E898).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: const Color(0xFF10E898).withValues(alpha: 0.55),
                    ),
                  ),
                  child: const Text(
                    '%60 İNDİRİM',
                    style: TextStyle(
                      color: Color(0xFF6EE7B7),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            s.hasActivePro
                ? 'Reklamsız kullanım, muhasebe Excel çıktısı, resmi İK inceleme dilekçesi ve çoklu iş yeri kasası aktif.'
                : 'Yıllık pakette 399,99 ₺ yerine 159,99 ₺/yıl (aylık 13,30 ₺) ile Excel muhasebe tablosu, tam vergi projeksiyonu ve İK itiraz dilekçesini açın.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: 12.5,
              height: 1.38,
            ),
          ),
          const SizedBox(height: 14),
          if (!s.hasActivePro)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF08203E),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () =>
                      showProPaywallModal(context, widget.controller),
                  icon: const Icon(Icons.workspace_premium_rounded,
                      size: 17, color: Color(0xFF0B4F9F)),
                  label: const Text(
                    'İndirimli Paketleri İncele',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.10),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  onPressed: () =>
                      showRewardedWatermarkFreeAd(context, widget.controller),
                  icon: const Icon(Icons.play_circle_outline_rounded,
                      size: 16, color: Color(0xFF6EE7B7)),
                  label: Text(
                    s.freeWatermarkFreeExports > 0
                        ? 'Filigransız Hak (${s.freeWatermarkFreeExports})'
                        : 'Filigransız Çıktı (+1)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ],
            )
          else if (!MonetizationConfig.isMobilePlatform)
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

/// Ödüllü video reklam izleyerek 1 adet filigransız PDF / Excel / PNG paylaşma & indirme hakkı verir.
Future<void> showRewardedWatermarkFreeAd(
    BuildContext context, AppController controller) async {
  // Android/iOS cihazda gerçek Google AdMob Ödüllü Video oynat
  final handledByRealAdMob =
      await MonetizationService.instance.showRewardedProAd(
    onRewardEarned: () {
      controller.grantOneWatermarkFreeExport();
      controller.dispatchRealNotification(
        title: '+1 Filigransız Paylaşma Hakkı',
        body:
            'Ödüllü video tamamlandı. Bir sonraki PDF, Excel veya PNG çıktınız tamamen filigransız alınacaktır.',
      );
    },
  );
  if (handledByRealAdMob) return;

  if (!context.mounted) return;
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
            title: const Text('Ödüllü Video (+1 Filigransız Çıktı)'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Kısa video tamamlandığında 1 adet tek seferlik filigransız PDF, Excel veya Resmi PNG paylaşım hakkı tanımlanacaktır.',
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
  controller.grantOneWatermarkFreeExport();
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          '+1 tek seferlik filigransız PDF / Excel / PNG paylaşma hakkı tanımlandı!',
        ),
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
          final mSvc = MonetizationService.instance;
          final plans = [
            (
              MonetizationConfig.productIdRemoveAds,
              'Sadece Reklamları Ömür Boyu Kapat',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdRemoveAds, '79,99 ₺'),
              '',
              'Tek seferlik ödeme • Tüm reklamlar süresiz kalkar',
              'REKLAMSIZ'
            ),
            (
              MonetizationConfig.productIdYearly,
              'Yıllık Reklamsız + PRO Paket',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdYearly, '159,99 ₺ / yıl'),
              '399,99 ₺',
              'Aylık 13,30 ₺ • Reklamsız + Excel + İK Dilekçesi (3g Ücretsiz)',
              'EN AVANTAJLI'
            ),
            (
              MonetizationConfig.productIdMonthly,
              'Aylık Reklamsız + PRO Plan',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdMonthly, '44,99 ₺ / ay'),
              '',
              'Reklamsız + tüm PRO modüller • İstediğin an iptal',
              ''
            ),
            (
              MonetizationConfig.productIdLifetime,
              'Ömür Boyu Reklamsız + PRO',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdLifetime, '449,99 ₺'),
              '899,99 ₺',
              'Tek seferlik ödeme • Sonsuza dek reklamsız tam lisans',
              'ÖMÜR BOYU'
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
                                          plans[i].$2,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: theme.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (plans[i].$6.isNotEmpty) ...[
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
                                            plans[i].$6,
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
                                    plans[i].$5,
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
                                if (plans[i].$4.isNotEmpty)
                                  Text(
                                    plans[i].$4,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      decoration: TextDecoration.lineThrough,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                Text(
                                  plans[i].$3,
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
                      onPressed: () async {
                        HapticFeedback.heavyImpact();
                        final productId = plans[selectedPlan].$1;
                        final handledByStore =
                            await MonetizationService.instance
                                .buyProduct(productId);
                        if (!handledByStore) {
                          // Web/Masaüstü test önizleme modunda anında önizle
                          if (productId == MonetizationConfig.productIdRemoveAds) {
                            controller.activateLifetimeAdFree(enabled: true);
                          } else {
                            controller.activatePro(lifetimeOrSub: true);
                          }
                        }
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (!handledByStore && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                productId ==
                                        MonetizationConfig.productIdRemoveAds
                                    ? 'Tüm reklamlar ömür boyu kaldırıldı (Web Test Modu).'
                                    : 'Kuzey Studio Reklamsız + PRO paketi etkinleştirildi (Web Test Modu).',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(
                        selectedPlan == 1
                            ? '3 Gün Ücretsiz Başlat (Sonra ${plans[1].$3})'
                            : (selectedPlan == 0
                                ? 'Reklamları Ömür Boyu Kapat (${plans[0].$3})'
                                : 'Seçili Paketi Satın Al (${plans[selectedPlan].$3})'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (!controller.settings.hasActivePro)
                        TextButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            showRewardedWatermarkFreeAd(context, controller);
                          },
                          child: Text(
                            'Reklam İzle: +1 Filigransız Çıktı',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: theme.primary,
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),
                      TextButton(
                        onPressed: () async {
                          await MonetizationService.instance.restorePurchases();
                        },
                        child: Text(
                          'Satın Alımları Geri Yükle',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                    ],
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
