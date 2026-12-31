import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../config/monetization_config.dart';
import '../models/work_models.dart';
import '../services/monetization_service.dart';
import '../services/occupation_matcher.dart';
import '../services/payroll_engine_2027.dart';
import '../services/platform_bridge.dart';
import '../services/safe_share_helper.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/app_toast.dart';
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
  late TextEditingController _deptCtrl;
  late TextEditingController _empIdCtrl;
  late TextEditingController _salaryCtrl;
  late TextEditingController _dailyWageCtrl;
  late TextEditingController _allowanceCtrl;
  late TextEditingController _deductionCtrl;
  late TextEditingController _goalTitleCtrl;
  late TextEditingController _goalAmountCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _jobSearchCtrl;
  late TextEditingController _customJobCtrl;
  String? _autoRuleNotice;
  Timer? _liveSaveDebounce;
  bool _isSyncingFromModel = false;

  @override
  void initState() {
    super.initState();
    _syncControllersFromSettings();
    widget.controller.addListener(_onExternalControllerChanged);
    MonetizationService.instance.ensureRewardedAdPreloaded();
  }

  void _onExternalControllerChanged() {
    if (!mounted || _liveSaveDebounce?.isActive == true) return;
    final s = widget.controller.settings;
    _isSyncingFromModel = true;
    final nextSalary =
        s.baseNetSalary > 0 ? s.baseNetSalary.toStringAsFixed(0) : '';
    final nextDaily = s.dailyWage > 0 ? s.dailyWage.toStringAsFixed(0) : '';
    if (_salaryCtrl.text != nextSalary) _salaryCtrl.text = nextSalary;
    if (_dailyWageCtrl.text != nextDaily) _dailyWageCtrl.text = nextDaily;
    if (_nameCtrl.text != s.fullName) _nameCtrl.text = s.fullName;
    if (_deptCtrl.text != s.department) _deptCtrl.text = s.department;
    if (_empIdCtrl.text != s.employeeId) _empIdCtrl.text = s.employeeId;
    _isSyncingFromModel = false;
  }

  void _scheduleLiveAutoSave({bool immediate = false}) {
    if (_isSyncingFromModel) return;
    _liveSaveDebounce?.cancel();
    void commit() {
      if (!mounted) return;
      final ctrl = widget.controller;
      final s = ctrl.settings;
      double parseNum(String raw, double fallback) {
        final cleaned = raw.trim().replaceAll('.', '').replaceAll(',', '.');
        if (cleaned.isEmpty) return 0.0;
        return double.tryParse(cleaned) ?? fallback;
      }

      final nextSalary = parseNum(_salaryCtrl.text, s.baseNetSalary);
      final nextDaily = parseNum(_dailyWageCtrl.text, s.dailyWage);
      final nextAllow = parseNum(_allowanceCtrl.text, s.monthlyAllowances);
      final nextDed = parseNum(_deductionCtrl.text, s.monthlyDeductions);
      final nextGoalAmt = parseNum(_goalAmountCtrl.text, s.goalTargetAmount);

      ctrl.updateSettings(
        s.copyWith(
          fullName: _nameCtrl.text.trim().isEmpty
              ? s.fullName
              : _nameCtrl.text.trim(),
          department: _deptCtrl.text.trim(),
          employeeId: _empIdCtrl.text.trim(),
          baseNetSalary: nextSalary.clamp(0.0, 9999999.0),
          dailyWage: nextDaily.clamp(0.0, 999999.0),
          monthlyAllowances: nextAllow.clamp(0.0, 999999.0),
          monthlyDeductions: nextDed.clamp(0.0, 999999.0),
          goalTitle: _goalTitleCtrl.text.trim(),
          goalTargetAmount: nextGoalAmt.clamp(0.0, 9999999.0),
          workplaceLocationName: _locationCtrl.text.trim().isEmpty
              ? s.workplaceLocationName
              : _locationCtrl.text.trim(),
          hasCompletedOnboarding: true,
        ),
        protectHistoryOnRaise: false,
      );
      if (mounted) setState(() {});
    }

    if (immediate) {
      commit();
    } else {
      _liveSaveDebounce = Timer(const Duration(milliseconds: 220), commit);
    }
  }

  void _syncControllersFromSettings() {
    final s = widget.controller.settings;
    _nameCtrl = TextEditingController(text: s.fullName);
    _deptCtrl = TextEditingController(text: s.department);
    _empIdCtrl = TextEditingController(text: s.employeeId);
    _salaryCtrl = TextEditingController(
      text: s.baseNetSalary > 0 ? s.baseNetSalary.toStringAsFixed(0) : '',
    );
    _dailyWageCtrl = TextEditingController(
      text: s.dailyWage > 0 ? s.dailyWage.toStringAsFixed(0) : '',
    );
    _allowanceCtrl = TextEditingController(
      text: s.monthlyAllowances > 0
          ? s.monthlyAllowances.toStringAsFixed(0)
          : '',
    );
    _deductionCtrl = TextEditingController(
      text: s.monthlyDeductions > 0
          ? s.monthlyDeductions.toStringAsFixed(0)
          : '',
    );
    _goalTitleCtrl = TextEditingController(text: s.goalTitle);
    _goalAmountCtrl = TextEditingController(
      text: s.goalTargetAmount > 0
          ? s.goalTargetAmount.toStringAsFixed(0)
          : '',
    );
    _locationCtrl = TextEditingController(text: s.workplaceLocationName);
    _jobSearchCtrl = TextEditingController();
    _customJobCtrl = TextEditingController(text: s.customOccupationLabel);
  }

  @override
  void dispose() {
    _liveSaveDebounce?.cancel();
    widget.controller.removeListener(_onExternalControllerChanged);
    _nameCtrl.dispose();
    _deptCtrl.dispose();
    _empIdCtrl.dispose();
    _salaryCtrl.dispose();
    _dailyWageCtrl.dispose();
    _allowanceCtrl.dispose();
    _deductionCtrl.dispose();
    _goalTitleCtrl.dispose();
    _goalAmountCtrl.dispose();
    _locationCtrl.dispose();
    _jobSearchCtrl.dispose();
    _customJobCtrl.dispose();
    super.dispose();
  }

  Widget _buildAccordionSection({
    required AppThemePreset theme,
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
    bool initiallyExpanded = false,
  }) {
    return StyledCard(
      theme: theme,
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 16),
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: theme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: theme.primary, size: 19),
          ),
          title: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: theme.textPrimary,
            ),
          ),
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.2,
              color: theme.textSecondary,
            ),
          ),
          iconColor: theme.primary,
          collapsedIconColor: theme.textSecondary,
          children: children,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final s = ctrl.settings;
    final activeThemePreset = AppThemes.byId(s.themeId);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1060),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            StaggeredReveal(
              index: 0,
              child: _buildProBannerCard(context, theme, s),
            ),
            const SizedBox(height: 12),
            // 1. GRUP: PROFİL & MESLEK (20+ Sektör + Canlı Arama + Kendi Mesleğini Yaz)
            StaggeredReveal(
              index: 1,
              child: _buildAccordionSection(
                theme: theme,
                icon: s.occupation.icon,
                title: '1. Profil & Meslek',
                subtitle:
                    '${s.effectiveOccupationLabel} • ${s.fullName}',
                initiallyExpanded: true,
                children: [
                  const Divider(height: 14),
                  TextField(
                    controller: _nameCtrl,
                    onChanged: (_) => _scheduleLiveAutoSave(),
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
                          controller: _deptCtrl,
                          readOnly: !s.hasActivePro,
                          onChanged: (_) => _scheduleLiveAutoSave(),
                          onTap: !s.hasActivePro
                              ? () => showProPaywallModal(
                                    context,
                                    ctrl,
                                    contextTitle:
                                        'Kurumsal Antet Bilgileri (PRO)',
                                    contextBenefit:
                                        'Resmi PDF, Excel ve PNG puantaj belgelerine Departman ve Sicil No ekleyerek doğrudan İK\'ya sun.',
                                  )
                              : null,
                          decoration: InputDecoration(
                            labelText: s.hasActivePro
                                ? 'Departman (İsteğe Bağlı)'
                                : 'Departman (PRO)',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _empIdCtrl,
                          readOnly: !s.hasActivePro,
                          onChanged: (_) => _scheduleLiveAutoSave(),
                          onTap: !s.hasActivePro
                              ? () => showProPaywallModal(
                                    context,
                                    ctrl,
                                    contextTitle:
                                        'Kurumsal Antet Bilgileri (PRO)',
                                    contextBenefit:
                                        'Resmi PDF, Excel ve PNG puantaj belgelerine Departman ve Sicil No ekleyerek doğrudan İK\'ya sun.',
                                  )
                              : null,
                          decoration: InputDecoration(
                            labelText: s.hasActivePro
                                ? 'Sicil No (İsteğe Bağlı)'
                                : 'Sicil No (PRO)',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildOccupationLibraryInner(context, theme, ctrl, s),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // 2. GRUP: MAAŞ & KESİNTİLER (Çalışma Modeli + Mola + BES + İzin + Kesim Günü)
            StaggeredReveal(
              index: 2,
              child: _buildAccordionSection(
                theme: theme,
                icon: Icons.account_balance_wallet_outlined,
                title: '2. Maaş & Kesintiler',
                subtitle: s.baseNetSalary > 0
                    ? '${formatTL(s.baseNetSalary, decimals: 0)} • ${s.workMode.title} • Kesim: ${s.payCutoffDay}'
                    : 'Henüz maaş girilmedi • 15 sn\'de kur',
                children: [
                  const Divider(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => showQuickOnboardingSheet(context, ctrl),
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: theme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: theme.primary.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_fix_high_rounded,
                              color: theme.primary, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '3 Adımlı Hızlı Maaş & Meslek Sihirbazını Aç',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                color: theme.primary,
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: theme.primary, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Çalışma Modeli (${s.activeWorkplace.name})',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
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
                          fontSize: 13,
                          color: theme.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        mode.subtitle,
                        style: TextStyle(
                            fontSize: 11, color: theme.textSecondary),
                      ),
                      onTap: () {
                        double nextDaily = s.dailyWage;
                        double nextMonthly = s.baseNetSalary;
                        if (mode == WorkMode.dailyWage &&
                            s.workMode != WorkMode.dailyWage) {
                          if (nextDaily <= 0 && nextMonthly > 0) {
                            nextDaily = (nextMonthly / 26.0).roundToDouble();
                          } else if (nextDaily > 15000) {
                            nextDaily = (nextDaily / 26.0).roundToDouble();
                          }
                        } else if (mode != WorkMode.dailyWage &&
                            s.workMode == WorkMode.dailyWage &&
                            nextMonthly <= 0 &&
                            nextDaily > 0) {
                          nextMonthly = (nextDaily * 26.0).roundToDouble();
                        }
                        ctrl.updateSettings(
                          s.copyWith(
                            workMode: mode,
                            dailyWage: nextDaily,
                            baseNetSalary: nextMonthly,
                          ),
                          protectHistoryOnRaise: false,
                        );
                        _isSyncingFromModel = true;
                        _dailyWageCtrl.text = nextDaily > 0
                            ? nextDaily.toStringAsFixed(0)
                            : '';
                        _salaryCtrl.text = nextMonthly > 0
                            ? nextMonthly.toStringAsFixed(0)
                            : '';
                        _isSyncingFromModel = false;
                        setState(() {});
                      },
                    ),
                  const Divider(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _salaryCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _scheduleLiveAutoSave(),
                          decoration: const InputDecoration(
                            labelText: 'Aylık Net Maaş (₺)',
                            hintText: 'Örn. 42000',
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
                          onChanged: (_) => _scheduleLiveAutoSave(),
                          decoration: const InputDecoration(
                            labelText: 'Günlük Yevmiye (₺)',
                            hintText: 'Örn. 1800',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (s.workMode == WorkMode.dailyWage &&
                      s.dailyWage > 15000) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD97706).withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: const Color(0xFFD97706)
                                .withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              size: 16, color: Color(0xFFB45309)),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'Bu tutar günlük yevmiye olarak girildi (Aylık ≈ ${formatTL(ctrl.currentSummary.baseEarnings, decimals: 0)}). Aylık maaş için \'Maaşlı / Vardiyalı\' seçin.',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _allowanceCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => _scheduleLiveAutoSave(),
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
                          onChanged: (_) => _scheduleLiveAutoSave(),
                          decoration: const InputDecoration(
                            labelText: 'Avans / Ek Kesinti (₺)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '4857 m.68 Otomatik Mola Düşümü (3+ Saat Mesailerde)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final (mins, lbl) in [
                        (0, 'Kapalı (0 dk)'),
                        (30, '30 dk'),
                        (45, '45 dk'),
                        (60, '60 dk'),
                      ])
                        ChoiceChip(
                          label:
                              Text(lbl, style: const TextStyle(fontSize: 11.5)),
                          selected: s.autoDeductBreakMinutes == mins,
                          onSelected: (_) => ctrl.updateSettings(
                            s.copyWith(autoDeductBreakMinutes: mins),
                            protectHistoryOnRaise: false,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      '2027 Otomatik BES (%3 OKS) Kesintisi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: theme.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      'Brüt maaş üzerinden %3 zorunlu BES kesintisini otomatik düşer.',
                      style:
                          TextStyle(fontSize: 11, color: theme.textSecondary),
                    ),
                    value: s.autoBesDeduction,
                    onChanged: (v) => ctrl.updateSettings(
                      s.copyWith(autoBesDeduction: v),
                      protectHistoryOnRaise: false,
                    ),
                  ),
                  const SizedBox(height: 8),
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
                    runSpacing: 6,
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
                  const SizedBox(height: 10),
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
                    runSpacing: 6,
                    children: [
                      for (final day in [1, 5, 10, 15, 20])
                        ChoiceChip(
                          label: Text(day == 1
                              ? 'Ayın 1\'i (Standart)'
                              : 'Ayın $day\'i'),
                          selected: s.payCutoffDay == day,
                          onSelected: (_) => ctrl.updateSettings(
                              s.copyWith(payCutoffDay: day)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _goalTitleCtrl,
                          onChanged: (_) => _scheduleLiveAutoSave(),
                          decoration: const InputDecoration(
                            labelText: 'Birikim Hedefi (İsteğe Bağlı)',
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
                          onChanged: (_) => _scheduleLiveAutoSave(),
                          decoration: const InputDecoration(
                            labelText: 'Hedef Tutar (₺)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: theme.accent.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: theme.accent.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.sync_rounded, size: 15, color: theme.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tüm değişiklikler anlık kaydedilir ve 3B Maaş Kartına otomatik yansır.',
                            style: TextStyle(
                              fontSize: 11.2,
                              fontWeight: FontWeight.w700,
                              color: theme.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // 3. GRUP: VARDİYA & HATIRLATMALAR
            StaggeredReveal(
              index: 3,
              child: _buildAccordionSection(
                theme: theme,
                icon: Icons.notifications_none_rounded,
                title: '3. Vardiya & Hatırlatmalar',
                subtitle: s.smartShiftAlarmEnabled
                    ? 'Aktif • Vardiyadan ${s.alarmMinutesBeforeShift} dk önce'
                    : 'Sessiz mod • İstersen hatırlatma aç',
                children: [
                  const Divider(height: 14),
                  _buildRealNotificationCenterInner(context, theme, ctrl),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // 4. GRUP: GÖRÜNÜM & TEMA (2 Premium Tema: Klasik Beyaz + Gece Siyahı OLED)
            StaggeredReveal(
              index: 4,
              child: _buildAccordionSection(
                theme: theme,
                icon: Icons.palette_outlined,
                title: '4. Görünüm & Tema',
                subtitle: '${activeThemePreset.name} aktif',
                children: [
                  const Divider(height: 14),
                  for (final preset in AppThemes.presets)
                    Card(
                      color: theme.surfaceAlt,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: preset.background,
                          child: Icon(Icons.circle,
                              color: preset.primary, size: 16),
                        ),
                        title: Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              preset.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: theme.textPrimary,
                              ),
                            ),
                            if (preset.isProTheme && !s.hasActivePro)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color:
                                      theme.secondary.withValues(alpha: 0.2),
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
                        ),
                        subtitle: Text(
                          preset.subtitle,
                          style: TextStyle(
                              fontSize: 11.5, color: theme.textSecondary),
                        ),
                        trailing: s.themeId == preset.id
                            ? Icon(Icons.check_circle_rounded,
                                color: theme.primary)
                            : (preset.isProTheme && !s.hasActivePro
                                ? OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                    ),
                                    onPressed: () =>
                                        ctrl.startProDarkThemePreview(),
                                    child: const Text(
                                      'Önizle',
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  )
                                : null),
                        onTap: () {
                          if (preset.isProTheme && !s.hasActivePro) {
                            showProPaywallModal(
                              context,
                              ctrl,
                              contextTitle: 'Gece Siyahı (OLED) Tema',
                              contextBenefit:
                                  'Gece vardiyalarında gözünü yormayan yüksek kontrastlı kurumsal OLED koyu temayı PRO ile kalıcı aç.',
                            );
                            return;
                          }
                          ctrl.endThemePreview();
                          ctrl.setTheme(preset.id);
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // 5. GRUP: YEDEKLEME & 2027 MEVZUAT
            StaggeredReveal(
              index: 5,
              child: _buildAccordionSection(
                theme: theme,
                icon: Icons.gavel_rounded,
                title: '5. Yedekleme & 2027 Mevzuat',
                subtitle: 'JSON yedek • 2027 Asgari Ücret, Vergi & Kıdem',
                children: [
                  const Divider(height: 14),
                  Text(
                    'Veri Güvenliği & Yerel Yedekleme',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: theme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tüm maaş ve puantaj verileriniz dış sunuculara gönderilmeden yerel cihaz hafızasında tutulur.',
                    style:
                        TextStyle(fontSize: 11.5, color: theme.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            final downloaded =
                                ctrl.downloadBackupFileDirectly();
                            String msg = 'Mesai_Ve_Maas_2027_Yedek.json';
                            if (!downloaded) {
                              final json = ctrl.exportBackupJson();
                              Clipboard.setData(ClipboardData(text: json));
                              final res = await SafeShareHelper.shareText(
                                text: json,
                                subject: 'Mesai & Maaş 2027 Yedek',
                              );
                              msg = res.message;
                            }
                            ctrl.dispatchRealNotification(
                              title: ctrl.trEn('Yedek Dosyası Hazır',
                                  'Backup File Ready'),
                              body: msg,
                            );
                          },
                          icon: const Icon(Icons.download_rounded, size: 16),
                          label: Text(
                            ctrl.trEn('Yedek Al (.json)', 'Backup (.json)'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final restored =
                                await ctrl.pickAndRestoreBackupFile();
                            if (!restored && context.mounted) {
                              _showRestoreBackupDialog(context);
                            }
                          },
                          icon:
                              const Icon(Icons.folder_open_rounded, size: 16),
                          label: Text(
                            ctrl.trEn('Yedek Yükle', 'Restore'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  _buildLegislation2027SummaryInner(theme),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _buildKuzeyStudioCorporateCard(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildRealNotificationCenterInner(
    BuildContext context,
    AppThemePreset theme,
    AppController ctrl,
  ) {
    final t = ctrl.trEn;
    final s = ctrl.settings;
    final perm = PlatformBridge.notificationPermissionStatus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t('Vardiya Hatırlatma Durumu', 'Shift Reminder Status'),
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: theme.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
              AppToast.show(
                context,
                title: 'Bildirim İzni Gerekli',
                message:
                    'Vardiya hatırlatmaları için telefon ayarlarından bildirim izni verin.',
                type: AppToastType.warning,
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: () async {
              final granted =
                  await PlatformBridge.requestNotificationPermission();
              if (mounted) setState(() {});
              if (!granted && context.mounted) {
                AppToast.show(
                  context,
                  title: 'Bildirim İzni Eksik',
                  message:
                      'Telefon ayarlarından Mesai & Maaş bildirimlerine izin verin.',
                  type: AppToastType.warning,
                );
                return;
              }
              await ctrl.dispatchRealNotification(
                title: t('Vardiya Hatırlatma Aktif', 'Shift Reminder Active'),
                body: t(
                  'Vardiya ve maaş günü bildirimleriniz hazır.',
                  'Your shift and payday reminders are ready.',
                ),
              );
            },
            icon: const Icon(Icons.notifications_active_outlined, size: 16),
            label: Text(
              t('Örnek Hatırlatma Gönder', 'Send Sample Reminder'),
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  /// Ayarlar > Mevzuat: 2027 Temel Hesaplama Parametreleri (360px Dar Ekranda Kesilmesiz Responsive)
  Widget _buildLegislation2027SummaryInner(AppThemePreset theme) {
    Widget paramTile(String label, String value) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: theme.surfaceAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.cardBorder.withValues(alpha: 0.7)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.8,
                fontWeight: FontWeight.w700,
                color: theme.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 12.2,
                fontWeight: FontWeight.w800,
                color: theme.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '2027 Temel Mevzuat Parametreleri',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: theme.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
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
        paramTile(
          '2027 Asgari Ücret (Resmi Gazete)',
          '${formatTL(PayrollEngine2027.minWageGross2027, decimals: 2)} Brüt • ${formatTL(PayrollEngine2027.minWageNet2027, decimals: 2)} Net',
        ),
        paramTile(
          '2027 SGK Prime Esas Kazanç Tavanı (9 Kat)',
          '${formatTL(PayrollEngine2027.sgkCeilingMonthly2027, decimals: 0)} • Maks. %15 İşçi Primi: ${formatTL(PayrollEngine2027.maxWorkerPremiumMonthly2027, decimals: 2)}',
        ),
        paramTile(
          '2027 Gelir Vergisi Dilimleri',
          '%15 (240B) • %20 (500B) • %27 (1,9M) • %35 (6,7M) • %40',
        ),
        paramTile(
          'Günlük Yemek & Yol Vergi İstisnası',
          'Yemek: ${PayrollEngine2027.dailyMealTaxExemption2027.toStringAsFixed(0)} ₺ + KDV (${PayrollEngine2027.dailyMealTaxExemptionInclKdv2027.toStringAsFixed(0)} ₺) • Yol: ${PayrollEngine2027.dailyCommuteTaxExemption2027.toStringAsFixed(0)} ₺',
        ),
        paramTile(
          '2027 Kıdem Tazminatı Tavanı',
          formatTL(PayrollEngine2027.severanceCeiling2027, decimals: 0),
        ),
        paramTile(
          '4857 Yıllık Mesai Sınırı',
          '${PayrollEngine2027.legalAnnualOvertimeLimit.toStringAsFixed(0)} saat / yıl (225s baz • 1,5x / 2,0x)',
        ),
        const SizedBox(height: 4),
        Text(
          'Bilgilendirme amaçlı tahmini hesaptır; işyeri sözleşmesi ve özel kesintilere göre farklılık gösterebilir.',
          style: TextStyle(
            fontSize: 10.5,
            height: 1.35,
            color: theme.textSecondary,
          ),
        ),
      ],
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
                  'Sürüm 1.0.0 • 4857 İş Kanunu & 2027 Vergi Mevzuatı Uyumlu',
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
                      onPressed: () async {
                        const feedback =
                            'Merhaba Kuzey Studio, Mesai & Maaş 2027 uygulaması hakkında önerim / geri bildirimim: ';
                        Clipboard.setData(const ClipboardData(
                            text: 'kuzeysepetci8@gmail.com'));
                        await SafeShareHelper.shareText(
                          text: feedback,
                          subject: 'Mesai & Maaş 2027 — Kullanıcı Önerisi',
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
              AppToast.show(
                context,
                title: ok ? 'Yedek Geri Yüklendi' : 'Hatalı Yedek Dosyası',
                message: ok
                    ? 'Tüm bordro ve vardiya verileriniz başarıyla geri yüklendi.'
                    : 'Geçersiz JSON yedek formatı.',
                type: ok ? AppToastType.success : AppToastType.error,
              );
            },
            child: const Text('Geri Yükle'),
          ),
        ],
      ),
    );
  }

  Widget _buildOccupationLibraryInner(
    BuildContext context,
    AppThemePreset theme,
    AppController ctrl,
    UserSettings s,
  ) {
    final query = _jobSearchCtrl.text.trim();
    final filteredOccupations = OccupationMatcher.filterLibrary(query);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Meslek Kütüphanesi (20+ Sektör) & Akıllı Otomatik Kurallar',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: theme.textPrimary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          s.occupation.shortRuleNote,
          style: TextStyle(fontSize: 11.2, color: theme.textSecondary),
        ),
        const SizedBox(height: 10),
        // Kendi Mesleğini Yaz + Akıllı Eşleştirme
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _customJobCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kendi Mesleğini Yaz',
                  hintText: 'Örn. CNC operatörü, barista, aşçı, bekçi...',
                  prefixIcon: Icon(Icons.edit_note_rounded, size: 19),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (val) {
                  if (val.trim().isEmpty) return;
                  final m = ctrl.applyCustomProfessionText(val);
                  setState(() {
                    _autoRuleNotice =
                        'Mesleğine göre kurallar otomatik ayarlandı (${m.occupation.label} • ${m.occupation.shortRuleNote})';
                  });
                },
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              ),
              onPressed: () {
                final text = _customJobCtrl.text.trim();
                if (text.isEmpty) return;
                HapticFeedback.selectionClick();
                final m = ctrl.applyCustomProfessionText(text);
                setState(() {
                  _autoRuleNotice =
                      'Mesleğine göre kurallar otomatik ayarlandı (${m.occupation.label} • ${m.occupation.shortRuleNote})';
                });
              },
              child: const Text(
                'Uygula',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              ),
            ),
          ],
        ),
        if (_autoRuleNotice != null) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: theme.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.accent.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 15, color: theme.accent),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _autoRuleNotice!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: theme.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        // Canlı Sektör Arama Kutusu
        TextField(
          controller: _jobSearchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: '20 sektör içinde ara (ör. güvenlik, sağlık, lojistik...)',
            prefixIcon: const Icon(Icons.search_rounded, size: 18),
            suffixIcon: query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 16),
                    onPressed: () {
                      _jobSearchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final occ in filteredOccupations)
              ChoiceChip(
                avatar: Icon(occ.icon, size: 15),
                label: Text(occ.label, style: const TextStyle(fontSize: 11.3)),
                selected: s.occupation == occ &&
                    s.customOccupationLabel.trim().isEmpty,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  _customJobCtrl.clear();
                  ctrl.applyOccupationPreset(occ, applySuggestedBreak: true);
                  setState(() {
                    _autoRuleNotice =
                        'Mesleğine göre kurallar otomatik ayarlandı (${occ.label})';
                  });
                },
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
              Icon(Icons.info_outline_rounded, size: 16, color: theme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.occupation.helperTip,
                  style: TextStyle(
                    fontSize: 11.2,
                    height: 1.35,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
                    '%70 AVANTAJ',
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
                ? 'Reklamsız kullanım, 2 sekmeli Excel (.xlsx), 12 aylık toplu rapor, İK dilekçesi ve çoklu iş yeri kasası aktif.'
                : 'Yıllık PRO • 159,99 ₺/yıl (Aylık sadece 13,30 ₺ • Aylık pakete göre %70 avantaj). Sınırsız filigransız PDF/Excel/PNG ve 12 aylık vergi radarını açın.',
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
                    'PRO Paketleri İncele',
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
                        ? 'Temiz Çıktı Hakkı (${s.freeWatermarkFreeExports})'
                        : 'Ödüllü Video (+1 Temiz Çıktı)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 6),
                  ),
                  onPressed: () async {
                    await MonetizationService.instance.restorePurchases();
                  },
                  icon: const Icon(Icons.restore_rounded, size: 15),
                  label: const Text(
                    'Satın Alımları Geri Yükle',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 11.2),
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
    AppToast.show(
      context,
      title: '+1 Temiz Çıktı Hakkı',
      message:
          'Tek seferlik filigransız PDF / Excel / PNG paylaşım hakkı tanımlandı.',
      type: AppToastType.success,
    );
  }
}

void showProPaywallModal(
  BuildContext context,
  AppController controller, {
  String? contextTitle,
  String? contextBenefit,
}) {
  final theme = controller.currentTheme;
  // Varsayılan seçili plan: 0 = Yıllık PRO (159,99 TL/yıl • En Avantajlı)
  int selectedPlan = 0;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final mSvc = MonetizationService.instance;
          final plans = [
            (
              MonetizationConfig.productIdYearly,
              'Yıllık PRO Paket',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdYearly, '159,99 ₺ / yıl'),
              '',
              'Aylık sadece 13,30 ₺ • Aylık pakete göre %70 avantaj • 3 Gün Ücretsiz Dene',
              'EN AVANTAJLI'
            ),
            (
              MonetizationConfig.productIdRemoveAds,
              'Sadece Reklamları Kapat',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdRemoveAds, '79,99 ₺'),
              '',
              'Tek seferlik ödeme • Tüm banner reklamlar ömür boyu kalkar',
              'TEK SEFERLİK'
            ),
            (
              MonetizationConfig.productIdMonthly,
              'Aylık PRO Plan',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdMonthly, '44,99 ₺ / ay'),
              '',
              'Tüm PRO ayrıcalıkları • İstediğin an tek tıkla iptal',
              ''
            ),
            (
              MonetizationConfig.productIdLifetime,
              'Ömür Boyu PRO Lisans',
              mSvc.localizedPriceFor(
                  MonetizationConfig.productIdLifetime, '449,99 ₺'),
              '',
              'Tek seferlik ödeme • Yenileme yok, sonsuza dek reklamsız tam erişim',
              'ÖMÜR BOYU'
            ),
          ];

          Widget compareRow(String feature, String freeVal, String proVal) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      feature,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      freeVal,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      proVal,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w900,
                        color: theme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.92,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  MediaQuery.of(ctx).viewPadding.bottom + 18,
                ),
                child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: theme.cardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  if (contextTitle != null && contextBenefit != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: theme.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                            color: theme.primary.withValues(alpha: 0.32)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome_rounded,
                              size: 18, color: theme.primary),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  contextTitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: theme.primary,
                                  ),
                                ),
                                Text(
                                  contextBenefit,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.3,
                                    color: theme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                              'MESAİ & MAAŞ 2027 PRO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                                color: theme.secondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Maaşındaki 1 Saatlik Eksik Mesai, Yıllık PRO\'yu Fazlasıyla Karşılar.',
                              style: TextStyle(
                                fontSize: 16.5,
                                height: 1.22,
                                fontWeight: FontWeight.w900,
                                color: theme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Sade ve Net "Ücretsiz vs PRO" Kıyas Kartı
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.cardBorder),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                'ÖZELLİK',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'ÜCRETSİZ',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: theme.textSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'PRO',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: theme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 12),
                        compareRow('PDF + 2 Sekmeli Excel + PNG', 'Önizleme',
                            'Filigransız + Sicil'),
                        compareRow('12 Aylık Yıllık Toplu Rapor', 'Kilitli',
                            'Tek Tık PDF & XLSX'),
                        compareRow('2027 Vergi Dilimi Radarı', 'Ocak–Nisan',
                            '12 Ay Tam Radar'),
                        compareRow('Bordro Denetçi & İK', 'Fark Tespiti',
                            'Sınırsız İK Dilekçesi'),
                        compareRow('Reklam & Gece Siyahı', 'Banner + Önizle',
                            '0 Reklam + OLED'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (int i = 0; i < plans.length; i++)
                    GestureDetector(
                      onTap: () => setModalState(() => selectedPlan = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: selectedPlan == i
                              ? theme.primary.withValues(alpha: 0.12)
                              : theme.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selectedPlan == i
                                ? theme.primary
                                : theme.cardBorder,
                            width: selectedPlan == i ? 1.8 : 1,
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
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        plans[i].$2,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: theme.textPrimary,
                                        ),
                                      ),
                                      if (plans[i].$6.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: i == 0
                                                ? theme.accent
                                                : theme.secondary,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            plans[i].$6,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 8.8,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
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
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (plans[i].$4.isNotEmpty)
                                  Text(
                                    plans[i].$4,
                                    style: TextStyle(
                                      fontSize: 10,
                                      decoration: TextDecoration.lineThrough,
                                      color: theme.textSecondary,
                                    ),
                                  ),
                                Text(
                                  plans[i].$3,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13.5,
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
                          if (productId ==
                              MonetizationConfig.productIdRemoveAds) {
                            controller.activateLifetimeAdFree(enabled: true);
                          } else {
                            controller.activatePro(lifetimeOrSub: true);
                          }
                        }
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        if (!handledByStore && context.mounted) {
                          AppToast.show(
                            context,
                            title: 'Paket Aktifleştirildi',
                            message: productId ==
                                    MonetizationConfig.productIdRemoveAds
                                ? 'Tüm reklamlar ömür boyu kaldırıldı (Web Test Modu).'
                                : 'Mesai & Maaş 2027 PRO etkinleştirildi (Web Test Modu).',
                            type: AppToastType.success,
                          );
                        }
                      },
                      child: Text(
                        selectedPlan == 0
                            ? '3 Gün Ücretsiz Dene (Sonra ${plans[0].$3})'
                            : (selectedPlan == 1
                                ? 'Reklamları Kapat (${plans[1].$3})'
                                : 'Seçili Paketi Aç (${plans[selectedPlan].$3})'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Google Play güvencesiyle • İstediğin an tek tıkla iptal',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (!controller.settings.hasActivePro)
                        TextButton(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            showRewardedWatermarkFreeAd(context, controller);
                          },
                          child: Text(
                            'Reklam İzle: +1 Filigransız',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: theme.primary,
                            ),
                          ),
                        ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () async {
                          await MonetizationService.instance.restorePurchases();
                        },
                        child: Text(
                          'Satın Alımları Geri Yükle',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          showDialog(
                            context: ctx,
                            builder: (dCtx) => AlertDialog(
                              backgroundColor: theme.surface,
                              title: Text(
                                'Gizlilik Politikası & Kullanım Koşulları',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: theme.textPrimary,
                                ),
                              ),
                              content: Text(
                                'Tüm maaş, vardiya ve puantaj verileriniz yalnızca kendi cihazınızda yerel olarak saklanır; üçüncü taraflarla paylaşılmaz.\n\n'
                                'Abonelik ödemeleri Google Play hesabınız üzerinden tahsil edilir ve Google Play -> Ödemeler ve Abonelikler menüsünden dilediğiniz an tek tıkla iptal edilebilir.\n\n'
                                'Destek & Gizlilik: kuzeysepetci8@gmail.com',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: theme.textSecondary,
                                ),
                              ),
                              actions: [
                                FilledButton(
                                  onPressed: () => Navigator.pop(dCtx),
                                  child: const Text('Tamam'),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Text(
                          'Gizlilik & Koşullar',
                          style: TextStyle(
                            fontSize: 11,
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
            ),
            ),
          );
        },
      );
    },
  );
}
