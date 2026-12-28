import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';

enum _BrushKind {
  inspect,
  shift,
  overtime2h,
  overtime4h,
  clear,
}

class CalendarScreen extends StatefulWidget {
  final AppController controller;
  const CalendarScreen({super.key, required this.controller});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  _BrushKind _brushKind = _BrushKind.inspect;
  ShiftType _brushShift = ShiftType.morning;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final year = ctrl.selectedYear;
    final month = ctrl.selectedMonth;
    final firstDay = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1;

    final monthHolidays = <PublicHolidayInfo>[];
    for (int d = 1; d <= daysInMonth; d++) {
      final h = PayrollEngine2027.getHoliday(
          DateTime(year, month, d), ctrl.remoteHolidays);
      if (h != null) monthHolidays.add(h);
    }

    final prefix = '$year-${month.toString().padLeft(2, '0')}-';
    final activeMonthLogs = ctrl.entries.values
        .where((e) =>
            e.dateKey.startsWith(prefix) &&
            (e.overtimeHours > 0 || e.bonusAmount > 0 || e.note.isNotEmpty))
        .toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
      children: [
        _buildMonthHeaderAndWizardBtn(context, theme, year, month),
        const SizedBox(height: 12),
        _buildPaintBrushToolbar(theme),
        const SizedBox(height: 14),
        StyledCard(
          theme: theme,
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  for (final dayLabel in [
                    'Pzt',
                    'Sal',
                    'Çar',
                    'Per',
                    'Cum',
                    'Cmt',
                    'Paz'
                  ])
                    Expanded(
                      child: Center(
                        child: Text(
                          dayLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: (dayLabel == 'Cmt' || dayLabel == 'Paz')
                                ? theme.secondary
                                : theme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingEmpty + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, idx) {
                  if (idx < leadingEmpty) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = idx - leadingEmpty + 1;
                  final date = DateTime(year, month, dayNum);
                  return _buildDayCell(context, theme, date);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildMonthActivityTimelineCard(context, theme, activeMonthLogs),
        if (monthHolidays.isNotEmpty) ...[
          const SizedBox(height: 14),
          _buildMonthHolidaysCard(theme, monthHolidays),
        ],
        const SizedBox(height: 14),
        _buildBridgeHolidayPlannerCard(theme),
      ],
    );
  }

  Widget _buildMonthActivityTimelineCard(
    BuildContext context,
    AppThemePreset theme,
    List<DayWorkEntry> logs,
  ) {
    final hourly = widget.controller.settings.hourlyNetRate;
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule_rounded, color: theme.primary, size: 19),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Bu Ayın Mesai & Prim Hareketleri (${logs.length} Kayıt)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (logs.isEmpty)
            Text(
              'Bu ay henüz fazla mesai veya prim kaydı yok. Yukarıdan bir güne dokunarak ekleyebilirsin.',
              style: TextStyle(fontSize: 12, color: theme.textSecondary),
            )
          else
            for (final log in logs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    final parsed = DateTime.tryParse(log.dateKey);
                    if (parsed != null) _openDayEditSheet(context, parsed);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 11, vertical: 9),
                    decoration: BoxDecoration(
                      color: theme.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: log.shift.badgeColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            log.dateKey.substring(8),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: theme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${log.shift.label} ${log.overtimeHours > 0 ? "• +${log.overtimeHours.toStringAsFixed(1)}s (${log.multiplier}x)" : ""}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  color: theme.textPrimary,
                                ),
                              ),
                              if (log.note.isNotEmpty || log.bonusAmount > 0)
                                Text(
                                  '${log.note}${log.bonusAmount > 0 ? " (+${formatTL(log.bonusAmount, decimals: 0)} Prim)" : ""}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: theme.textSecondary),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          '+${formatTL(log.overtimeHours * hourly * log.multiplier + log.bonusAmount, decimals: 0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            color: theme.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Kaydı Sil',
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 17, color: theme.danger),
                          onPressed: () => widget.controller
                              .deleteEntryByDateKey(log.dateKey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildMonthHolidaysCard(
      AppThemePreset theme, List<PublicHolidayInfo> monthHolidays) {
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flag_rounded, color: theme.danger, size: 18),
              const SizedBox(width: 6),
              Text(
                'Bu Ayın Resmi Tatilleri (4857 UBGT Zamlı)',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: theme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final h in monthHolidays)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.danger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      h.dateKey.substring(8),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                        color: theme.danger,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      h.name,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    h.isHalfDay ? 'Yarım Gün Arife' : '+1 Gün Yevmiye',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: theme.secondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBridgeHolidayPlannerCard(AppThemePreset theme) {
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.beach_access_rounded,
                  color: theme.secondary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '2027 Resmi Tatil & Köprü İzin Planı (5 Gün İzin = 29 Gün Dinlenme)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: theme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final b in PayrollEngine2027.bridgeOpportunities2027)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: theme.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          b.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: theme.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${b.annualLeaveNeededDays} Gün İzin → ${b.totalVacationDays} Gün Tatil',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: theme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${b.dateRange} • ${b.tip}',
                    style:
                        TextStyle(fontSize: 11.5, color: theme.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMonthHeaderAndWizardBtn(
    BuildContext context,
    AppThemePreset theme,
    int year,
    int month,
  ) {
    final ctrl = widget.controller;
    return Row(
      children: [
        IconButton(
          onPressed: () => ctrl.setSelectedMonth(year, month - 1),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Text(
          '${PayrollEngine2027.turkishMonths[month - 1]} $year',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: theme.textPrimary,
          ),
        ),
        IconButton(
          onPressed: () => ctrl.setSelectedMonth(year, month + 1),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
        const Spacer(),
        IconButton(
          tooltip: ctrl.trEn(
              'Eş / Aile İçin Vardiya Çizelgesi Paylaş', 'Share Family Roster'),
          onPressed: () {
            final txt = ctrl.buildFamilyScheduleShareText();
            Clipboard.setData(ClipboardData(text: txt));
            SharePlus.instance.share(ShareParams(text: txt));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ctrl.trEn(
                  'Vardiya çizelgesi kopyalandı ve paylaşıma hazır.',
                  'Roster copied for family/team sharing.',
                )),
              ),
            );
          },
          icon: Icon(Icons.share_outlined, color: theme.primary, size: 20),
        ),
        FilledButton.icon(
          onPressed: () => _openRotationWizardSheet(context),
          icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
          label: Text(
            ctrl.trEn('Döngü Sihirbazı', 'Cycle Wizard'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildPaintBrushToolbar(AppThemePreset theme) {
    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.brush_rounded, size: 16, color: theme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _brushKind == _BrushKind.inspect
                      ? 'Mod: Detay Düzenle (Güne dokunarak saat/prim gir veya aşağıdan fırça seç)'
                      : 'Fırça Aktif! Takvimde günlere dokunarak seri şekilde boya:',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _brushKind == _BrushKind.inspect
                        ? theme.textSecondary
                        : theme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _brushChip(
                  label: 'Detay Aç',
                  icon: Icons.touch_app_rounded,
                  selected: _brushKind == _BrushKind.inspect,
                  color: theme.primary,
                  theme: theme,
                  onTap: () => setState(() => _brushKind = _BrushKind.inspect),
                ),
                for (final s in [
                  ShiftType.morning,
                  ShiftType.evening,
                  ShiftType.night,
                  ShiftType.watch24,
                  ShiftType.off,
                  ShiftType.annualLeave,
                  ShiftType.sickLeave,
                ])
                  _brushChip(
                    label: s.label,
                    icon: s.icon,
                    selected:
                        _brushKind == _BrushKind.shift && _brushShift == s,
                    color: s.badgeColor,
                    theme: theme,
                    onTap: () => setState(() {
                      _brushKind = _BrushKind.shift;
                      _brushShift = s;
                    }),
                  ),
                _brushChip(
                  label: '+2s Mesai',
                  icon: Icons.more_time_rounded,
                  selected: _brushKind == _BrushKind.overtime2h,
                  color: theme.secondary,
                  theme: theme,
                  onTap: () =>
                      setState(() => _brushKind = _BrushKind.overtime2h),
                ),
                _brushChip(
                  label: '+4s Mesai',
                  icon: Icons.bolt_rounded,
                  selected: _brushKind == _BrushKind.overtime4h,
                  color: theme.secondary,
                  theme: theme,
                  onTap: () =>
                      setState(() => _brushKind = _BrushKind.overtime4h),
                ),
                _brushChip(
                  label: 'Silgi',
                  icon: Icons.cleaning_services_rounded,
                  selected: _brushKind == _BrushKind.clear,
                  color: theme.danger,
                  theme: theme,
                  onTap: () => setState(() => _brushKind = _BrushKind.clear),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _brushChip({
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required AppThemePreset theme,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.22) : theme.surfaceAlt,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 14, color: selected ? color : theme.textSecondary),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: selected ? color : theme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDayCell(
      BuildContext context, AppThemePreset theme, DateTime date) {
    final ctrl = widget.controller;
    final key = PayrollEngine2027.formatDateKey(date);
    final entry = ctrl.entries[key];
    final holiday = PayrollEngine2027.getHoliday(date, ctrl.remoteHolidays);
    final isWeekend = date.weekday >= DateTime.saturday;
    final hasShift = entry != null && entry.shift != ShiftType.none;
    final hasOvertime = entry != null && entry.overtimeHours > 0;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        if (_brushKind == _BrushKind.inspect) {
          _openDayEditSheet(context, date);
        } else if (_brushKind == _BrushKind.shift) {
          ctrl.paintShiftOnDate(date, _brushShift);
        } else if (_brushKind == _BrushKind.overtime2h) {
          ctrl.quickPaintOvertimeOnDate(date, 2.0);
        } else if (_brushKind == _BrushKind.overtime4h) {
          ctrl.quickPaintOvertimeOnDate(date, 4.0);
        } else if (_brushKind == _BrushKind.clear) {
          ctrl.deleteEntryByDateKey(key);
        }
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _openDayEditSheet(context, date);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: hasShift
              ? entry.shift.badgeColor.withValues(alpha: 0.16)
              : (holiday != null
                  ? theme.danger.withValues(alpha: 0.10)
                  : theme.surfaceAlt.withValues(alpha: 0.65)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasOvertime
                ? theme.secondary
                : (holiday != null
                    ? theme.danger.withValues(alpha: 0.55)
                    : (hasShift
                        ? entry.shift.badgeColor.withValues(alpha: 0.55)
                        : Colors.transparent)),
            width: hasOvertime ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: holiday != null
                        ? theme.danger
                        : (isWeekend ? theme.secondary : theme.textPrimary),
                  ),
                ),
                if (holiday != null)
                  Icon(Icons.star_rounded, size: 11, color: theme.danger),
              ],
            ),
            if (hasShift)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: entry.shift.badgeColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  entry.shift.shortCode,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            if (hasOvertime)
              Text(
                '+${entry.overtimeHours.toStringAsFixed(entry.overtimeHours % 1 == 0 ? 0 : 1)}s',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: theme.secondary,
                ),
              )
            else
              const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _openDayEditSheet(BuildContext context, DateTime date) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final holiday = PayrollEngine2027.getHoliday(date, ctrl.remoteHolidays);
    DayWorkEntry draft = ctrl.entryForDate(date);
    final noteCtrl = TextEditingController(text: draft.note);
    final bonusCtrl = TextEditingController(
      text: draft.bonusAmount > 0 ? draft.bonusAmount.toStringAsFixed(0) : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final estPay = draft.overtimeHours *
                ctrl.settings.hourlyNetRate *
                draft.multiplier;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${date.day} ${PayrollEngine2027.turkishMonths[date.month - 1]} ${date.year}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: theme.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: theme.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '+${formatTL(estPay)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: theme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (holiday != null) ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Resmi Tatilde Çalıştım (${holiday.name})',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: theme.danger,
                          ),
                        ),
                        subtitle: const Text(
                          '4857 m.47 gereği ilave UBGT tatil yevmiyesi ekler',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: draft.holidayWorked,
                        onChanged: (v) => setSheetState(
                            () => draft = draft.copyWith(holidayWorked: v)),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      'Vardiya / Gün Durumu',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final s in ShiftType.values)
                          ChoiceChip(
                            label: Text(s.label),
                            selected: draft.shift == s,
                            onSelected: (_) => setSheetState(
                                () => draft = draft.copyWith(shift: s)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Fazla Mesai Süresi',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: theme.textSecondary,
                          ),
                        ),
                        Text(
                          '${draft.overtimeHours.toStringAsFixed(1)} Saat',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: theme.secondary,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: draft.overtimeHours.clamp(0.0, 12.0),
                      min: 0,
                      max: 12,
                      divisions: 24,
                      label: '${draft.overtimeHours.toStringAsFixed(1)}s',
                      onChanged: (v) => setSheetState(
                          () => draft = draft.copyWith(overtimeHours: v)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Mesai Zam Katsayısı',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final (m, txt) in [
                          (1.25, '1.25x (%25)'),
                          (1.50, '1.50x (%50)'),
                          (2.00, '2.00x (%100)'),
                          (2.50, '2.50x (%150)'),
                        ])
                          ChoiceChip(
                            label: Text(txt),
                            selected: draft.multiplier == m,
                            onSelected: (_) => setSheetState(
                                () => draft = draft.copyWith(multiplier: m)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: bonusCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Ek Prim / Bahşiş (₺)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: noteCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Not (Örn: Ek sevkiyat)',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          final bonus =
                              double.tryParse(bonusCtrl.text.trim()) ?? 0.0;
                          ctrl.upsertEntry(
                            draft.copyWith(
                              bonusAmount: bonus,
                              note: noteCtrl.text.trim(),
                            ),
                            celebrate: draft.overtimeHours >= 3.0,
                          );
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.save_rounded),
                        label: const Text(
                          'Kaydet ve Maaşa Yansıt',
                          style: TextStyle(fontWeight: FontWeight.w800),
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

  void _openRotationWizardSheet(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final quickImportCtrl = TextEditingController(text: 'G G A A N N İ İ');
    final templates = <(String, String, List<ShiftType>)>[
      (
        '2 Gündüz • 2 Gece • 2 İzin',
        'Fabrika & üretim en popüler 6 günlük döngü',
        [
          ShiftType.morning,
          ShiftType.morning,
          ShiftType.night,
          ShiftType.night,
          ShiftType.off,
          ShiftType.off,
        ],
      ),
      (
        '3\'lü Vardiya (Haftalık Dönüşümlü)',
        '1 hafta gündüz, 1 hafta akşam, 1 hafta gece',
        [
          ...List.filled(6, ShiftType.morning),
          ShiftType.off,
          ...List.filled(6, ShiftType.evening),
          ShiftType.off,
          ...List.filled(6, ShiftType.night),
          ShiftType.off,
        ],
      ),
      (
        '24 / 48 Nöbet Sistemi',
        'Sağlık personeli, hastane ve güvenlik nöbet döngüsü',
        [ShiftType.watch24, ShiftType.off, ShiftType.off],
      ),
      (
        '4 Çalışma • 2 İzin (4+2)',
        '2 gündüz + 2 akşam + 2 gün dinlenme',
        [
          ShiftType.morning,
          ShiftType.morning,
          ShiftType.evening,
          ShiftType.evening,
          ShiftType.off,
          ShiftType.off,
        ],
      ),
      (
        '4 Çalışma • 4 Dinlenme (Global 4-on-4-off)',
        '2 gündüz + 2 gece + 4 gün kesintisiz izin (SuperShift standardı)',
        [
          ShiftType.morning,
          ShiftType.morning,
          ShiftType.night,
          ShiftType.night,
          ShiftType.off,
          ShiftType.off,
          ShiftType.off,
          ShiftType.off,
        ],
      ),
      (
        'Continental 2-2-3 (Avrupa Vardiya Standardı)',
        'Kıta Avrupası hızlı dönüşümlü fabrika & sağlık döngüsü',
        [
          ShiftType.morning,
          ShiftType.morning,
          ShiftType.evening,
          ShiftType.evening,
          ShiftType.night,
          ShiftType.night,
          ShiftType.off,
          ShiftType.off,
        ],
      ),
      (
        'Klasik Hafta İçi (5 Çalışma • 2 Tatil)',
        'Pazartesi-Cuma gündüz, Cumartesi-Pazar hafta tatili',
        [
          ...List.filled(5, ShiftType.morning),
          ShiftType.off,
          ShiftType.off,
        ],
      ),
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_fix_high_rounded, color: theme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Akıllı Vardiya Döngü Sihirbazı',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: theme.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ctrl.clearMonthEntries(
                            ctrl.selectedYear, ctrl.selectedMonth);
                        Navigator.pop(ctx);
                      },
                      child: Text('Ayı Temizle',
                          style: TextStyle(color: theme.danger)),
                    ),
                  ],
                ),
                Text(
                  'Seçtiğin vardiya şablonunu ${PayrollEngine2027.turkishMonths[ctrl.selectedMonth - 1]} ${ctrl.selectedYear} ayından itibaren 90 güne otomatik döşer:',
                  style: TextStyle(fontSize: 12, color: theme.textSecondary),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: theme.surfaceAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'WhatsApp / Metinden Hızlı Döngü Aktar (WorkLog Tarzı)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: theme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'G=Gündüz, A=Akşam, N=Gece, 24=Nöbet, İ=İzin harflerini boşlukla yazın:',
                        style:
                            TextStyle(fontSize: 11, color: theme.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: quickImportCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Örn: G G A A N N İ İ',
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () {
                              final count = ctrl.importShiftsFromQuickText(
                                  quickImportCtrl.text);
                              if (count > 0) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        '$count günlük özel döngü 90 günlük takvime aktarıldı.'),
                                  ),
                                );
                              }
                            },
                            child: const Text('Aktar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final (title, sub, pattern) in templates)
                  Card(
                    color: theme.surfaceAlt,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: theme.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        sub,
                        style: TextStyle(
                            fontSize: 11.5, color: theme.textSecondary),
                      ),
                      trailing: Icon(Icons.bolt_rounded, color: theme.primary),
                      onTap: () {
                        HapticFeedback.heavyImpact();
                        ctrl.applyShiftRotationPattern(
                          startDate: DateTime(
                              ctrl.selectedYear, ctrl.selectedMonth, 1),
                          pattern: pattern,
                          daysToFill: 90,
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                '$title şablonu 90 günlük puantaj takvimine işlendi.'),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
