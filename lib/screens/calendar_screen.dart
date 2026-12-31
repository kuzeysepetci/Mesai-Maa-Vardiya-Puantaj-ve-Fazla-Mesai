import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/work_models.dart';
import '../services/payroll_engine_2027.dart';
import '../services/safe_share_helper.dart';
import '../state/app_controller.dart';
import '../theme/app_themes.dart';
import '../widgets/animated_effects.dart';
import '../widgets/photo_roster_ocr_sheet.dart';
import '../widgets/shift_swap_sheet.dart';
import 'settings_and_pro_screen.dart';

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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 820;

        final calendarCard = StyledCard(
          theme: theme,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  for (final dayLabel in ctrl.isEnglish
                      ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                      : ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'])
                    Expanded(
                      child: Center(
                        child: Text(
                          dayLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: (dayLabel == 'Cmt' ||
                                    dayLabel == 'Paz' ||
                                    dayLabel == 'Sat' ||
                                    dayLabel == 'Sun')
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
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 7,
                  crossAxisSpacing: 7,
                  childAspectRatio: isWide ? 0.92 : 0.76,
                ),
                itemBuilder: (context, idx) {
                  if (idx < leadingEmpty) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = idx - leadingEmpty + 1;
                  final date = DateTime(year, month, dayNum);
                  return _buildColorBarDayCell(context, theme, date);
                },
              ),
            ],
          ),
        );

        final sideColumn = Column(
          children: [
            _buildMonthActivityTimelineCard(context, theme, activeMonthLogs),
            if (monthHolidays.isNotEmpty) ...[
              const SizedBox(height: 14),
              _buildMonthHolidaysCard(theme, monthHolidays),
            ],
            const SizedBox(height: 14),
            _buildBridgeHolidayPlannerCard(theme),
          ],
        );

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1060),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                StaggeredReveal(
                  index: 0,
                  child:
                      _buildMonthHeaderAndWizardBtn(context, theme, year, month),
                ),
                const SizedBox(height: 10),
                StaggeredReveal(
                  index: 1,
                  child: _buildShiftCalendarGlanceHeader(theme),
                ),
                const SizedBox(height: 10),
                StaggeredReveal(
                  index: 2,
                  child: _buildPaintBrushToolbar(theme),
                ),
                const SizedBox(height: 14),
                if (isWide)
                  StaggeredReveal(
                    index: 2,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: calendarCard),
                        const SizedBox(width: 14),
                        Expanded(flex: 5, child: sideColumn),
                      ],
                    ),
                  )
                else ...[
                  StaggeredReveal(index: 2, child: calendarCard),
                  const SizedBox(height: 14),
                  StaggeredReveal(index: 3, child: sideColumn),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// Bugün / Sonraki Vardiya / Sonraki İzin Özeti Kartı
  Widget _buildShiftCalendarGlanceHeader(AppThemePreset theme) {
    final ctrl = widget.controller;
    final t = ctrl.trEn;
    final glance = ctrl.shiftGlanceSummary;

    Widget rowItem(String label, String val, Color dotCol) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3.5),
        child: Row(
          children: [
            SizedBox(
              width: 118,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: theme.textSecondary,
                ),
              ),
            ),
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(color: dotCol, shape: BoxShape.circle),
            ),
            Expanded(
              child: Text(
                val,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: theme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return StyledCard(
      theme: theme,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      child: Column(
        children: [
          rowItem(
            t('BUGÜN', 'TODAY'),
            glance.todayText,
            glance.todayShift.badgeColor,
          ),
          rowItem(
            t('SONRAKİ VARDİYA', 'NEXT SHIFT'),
            glance.nextShiftText,
            theme.primary,
          ),
          rowItem(
            t('SONRAKİ İZİN', 'NEXT DAYS OFF'),
            glance.nextOffText,
            const Color(0xFF10B981),
          ),
        ],
      ),
    );
  }

  /// Tam genişlik renkli etiket çubuklu gün hücresi
  Widget _buildColorBarDayCell(
      BuildContext context, AppThemePreset theme, DateTime date) {
    final ctrl = widget.controller;
    final key = PayrollEngine2027.formatDateKey(date);
    final entry = ctrl.entries[key];
    final holiday = PayrollEngine2027.getHoliday(date, ctrl.remoteHolidays);
    final isWeekend = date.weekday >= DateTime.saturday;
    final hasExplicitShift = entry != null && entry.shift != ShiftType.none;
    final effectiveShift = PayrollEngine2027.resolveEffectiveShift(
      date,
      entry,
      ctrl.settings.workMode,
      remoteHolidays: ctrl.remoteHolidays,
    );
    final isPublicHolidayOff = !hasExplicitShift &&
        effectiveShift == ShiftType.off &&
        holiday != null &&
        !holiday.isHalfDay;
    final hasOvertime = entry != null && entry.overtimeHours > 0;
    final pillColor =
        isPublicHolidayOff ? theme.danger : effectiveShift.badgeColor;
    final isToday = date.year == DateTime.now().year &&
        date.month == DateTime.now().month &&
        date.day == DateTime.now().day;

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
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 4),
        decoration: BoxDecoration(
          color: hasExplicitShift
              ? pillColor.withValues(alpha: theme.isDark ? 0.16 : 0.10)
              : (holiday != null
                  ? theme.danger.withValues(alpha: 0.08)
                  : (theme.isDark
                      ? theme.surfaceAlt.withValues(alpha: 0.55)
                      : Colors.white)),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isToday
                ? theme.primary
                : (hasOvertime
                    ? theme.secondary
                    : (hasExplicitShift
                        ? pillColor.withValues(alpha: 0.45)
                        : theme.cardBorder.withValues(alpha: 0.70))),
            width: (isToday || hasOvertime) ? 1.6 : 0.9,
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
                    fontSize: 12.2,
                    fontWeight: FontWeight.w700,
                    color: holiday != null
                        ? theme.danger
                        : (isWeekend
                            ? (theme.isDark
                                ? const Color(0xFFFBBF24)
                                : const Color(0xFFB45309))
                            : theme.textPrimary),
                  ),
                ),
                if (holiday != null)
                  Icon(Icons.star_rounded, size: 10, color: theme.danger),
              ],
            ),
            // Tam genişlik yüksek kontrastlı vardiya etiket çubuğu
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2.5),
              decoration: BoxDecoration(
                color: hasExplicitShift
                    ? pillColor
                    : pillColor.withValues(alpha: theme.isDark ? 0.36 : 0.22),
                borderRadius: BorderRadius.circular(5),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  isPublicHolidayOff
                      ? ctrl.trEn('Tatil', 'Holiday')
                      : (effectiveShift == ShiftType.off
                          ? ctrl.trEn('İzin', 'Off')
                          : (effectiveShift == ShiftType.watch24
                              ? ctrl.trEn('Nöbet', '24h')
                              : effectiveShift.label)),
                  maxLines: 1,
                  style: TextStyle(
                    color: hasExplicitShift
                        ? Colors.white
                        : (theme.isDark
                            ? Colors.white
                            : (isPublicHolidayOff
                                ? theme.danger
                                : (effectiveShift == ShiftType.off
                                    ? const Color(0xFF065F46)
                                    : const Color(0xFF0C4A6E)))),
                    fontSize: 9.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (hasOvertime)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '+${entry.overtimeHours.toStringAsFixed(entry.overtimeHours % 1 == 0 ? 0 : 1)}s',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: theme.secondary,
                  ),
                ),
              )
            else
              const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthActivityTimelineCard(
    BuildContext context,
    AppThemePreset theme,
    List<DayWorkEntry> logs,
  ) {
    final ctrl = widget.controller;
    final t = ctrl.trEn;
    final hourly = ctrl.settings.hourlyNetRate;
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
                  t('Mesai & Prim Hareketleri (${logs.length})',
                      'Overtime & Bonus Feed (${logs.length})'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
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
              t('Bu ay henüz fazla mesai veya prim kaydı bulunmuyor.',
                  'No overtime or bonus entries logged for this month yet.'),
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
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
                            color: log.shift.badgeColor.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            log.dateKey.substring(8),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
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
                                  '${log.note}${log.bonusAmount > 0 ? " (+${formatTL(log.bonusAmount, decimals: 0)})" : ""}',
                                  style: TextStyle(
                                      fontSize: 11, color: theme.textSecondary),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          '+${formatTL(log.overtimeHours * hourly * log.multiplier + log.bonusAmount, decimals: 0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: theme.primary,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 17, color: theme.danger),
                          onPressed: () =>
                              ctrl.deleteEntryByDateKey(log.dateKey),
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
    final t = widget.controller.trEn;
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
                t('Resmi Tatiller (4857 UBGT Çift Yevmiye)',
                    'Public Holidays (Double Holiday Rate)'),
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
                    h.isHalfDay
                        ? t('Yarım Gün', 'Half Day')
                        : t('+1 Yevmiye', '+100% Pay'),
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
    final t = widget.controller.trEn;
    return StyledCard(
      theme: theme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.beach_access_rounded,
                  color: theme.secondary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t('2027 Köprü İzin Planı (5 Gün İzin = 32 Gün Tatil)',
                      '2027 Bridge Vacation Optimizer (5d Leave = 32d Off)'),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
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
                          '${b.annualLeaveNeededDays % 1 == 0 ? b.annualLeaveNeededDays.toInt().toString() : b.annualLeaveNeededDays.toString().replaceAll(".", ",")} Gün İzin → ${b.totalVacationDays} Gün',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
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
    return Wrap(
      spacing: 6,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => ctrl.setSelectedMonth(year, month - 1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Text(
              '${PayrollEngine2027.turkishMonths[month - 1]} $year',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: theme.textPrimary,
              ),
            ),
            IconButton(
              onPressed: () => ctrl.setSelectedMonth(year, month + 1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              onPressed: () => showPhotoRosterOcrSheet(context, ctrl),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.document_scanner_outlined,
                      size: 14, color: theme.primary),
                  const SizedBox(width: 5),
                  Text(
                    ctrl.trEn('Fotoğraftan Oku', 'Photo OCR'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: theme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      'BETA',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: theme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              ),
              onPressed: () => _openRotationWizardSheet(context),
              icon: const Icon(Icons.auto_fix_high_rounded, size: 15),
              label: Text(
                ctrl.trEn('Döngü', 'Cycle'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              ),
              onPressed: () => _openShiftCalendarActionMenu(context),
              icon: Icon(Icons.more_horiz_rounded,
                  size: 16, color: theme.primary),
              label: Text(
                ctrl.trEn('Diğer Araçlar', 'More Tools'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Pastel İkonlu Diğer Araçlar & Takvim Aktarım Çekmecesi
  void _openShiftCalendarActionMenu(BuildContext context) {
    final ctrl = widget.controller;
    final theme = ctrl.currentTheme;
    final t = ctrl.trEn;
    final monthName =
        PayrollEngine2027.turkishMonths[ctrl.selectedMonth - 1];

    Widget menuRow({
      required IconData icon,
      required Color iconColor,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: theme.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 11.5, color: theme.textSecondary),
        ),
        trailing:
            Icon(Icons.chevron_right_rounded, color: theme.textSecondary),
        onTap: onTap,
      );
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              12,
              18,
              MediaQuery.of(ctx).viewPadding.bottom + 20,
            ),
            child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: theme.cardBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                menuRow(
                  icon: Icons.brush_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  title: t('Vardiya Boyama Modu', 'Paint Shifts'),
                  subtitle: t(
                      'Takvimdeki günlere dokunarak hızlıca vardiya boyayın',
                      'Tap days directly to paint Morning/Evening/Night shifts'),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() => _brushKind = _BrushKind.shift);
                  },
                ),
                menuRow(
                  icon: Icons.document_scanner_outlined,
                  iconColor: const Color(0xFF6366F1),
                  title: t('Fotoğraftan Çizelge Oku (OCR)',
                      'Scan Roster Photo (OCR)'),
                  subtitle: t(
                      'Kamera veya galeriden aylık vardiya tablosunu tarayın',
                      'Import shifts automatically from a photo or screenshot'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showPhotoRosterOcrSheet(context, ctrl);
                  },
                ),
                menuRow(
                  icon: Icons.swap_horiz_rounded,
                  iconColor: const Color(0xFFD97706),
                  title: t('Vardiya Takası / Devir Kaydet', 'Log a Shift Swap'),
                  subtitle: t(
                      'İş arkadaşıyla değiştirdiğin vardiyayı takvime işle',
                      'Record a shift swap or cover with a colleague'),
                  onTap: () {
                    Navigator.pop(ctx);
                    showShiftSwapSheet(context, ctrl);
                  },
                ),
                menuRow(
                  icon: Icons.tune_rounded,
                  iconColor: const Color(0xFF2563EB),
                  title: t('Vardiya Döngü Sihirbazı', 'Edit Rotation Cycle'),
                  subtitle: t(
                      '2+2+2, 24/48 veya özel döngünüzü 90 güne yayın',
                      'Auto-fill 90 days with factory, hospital, or custom cycles'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openRotationWizardSheet(context);
                  },
                ),
                menuRow(
                  icon: Icons.event_available_rounded,
                  iconColor: const Color(0xFF059669),
                  title: t('Google / Apple Takvim\'e Aktar (.ICS)',
                      'Calendar Export (.ICS)'),
                  subtitle: t(
                      '$monthName ${ctrl.selectedYear} vardiyalarını telefon takvimine işle',
                      'Sync $monthName shifts into Google, Apple, or Outlook Calendar'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final downloaded = ctrl.downloadMonthIcsFile();
                    String msg = t(
                      'Dosyayı açarak tüm vardiyalarınızı Google veya Apple Takvim\'e tek tıkla ekleyebilirsiniz.',
                      'Open the .ics file to add shifts to Google or Apple Calendar.',
                    );
                    if (!downloaded) {
                      final ics = ctrl.exportMonthIcsForCalendar();
                      final bytes = Uint8List.fromList(utf8.encode(ics));
                      final fname =
                          'Vardiya_${monthName}_${ctrl.selectedYear}.ics';
                      final res = await SafeShareHelper.shareBytes(
                        bytes: bytes,
                        fileName: fname,
                        mimeType: 'text/calendar',
                        text:
                            '$monthName ${ctrl.selectedYear} Vardiya Takvimi (.ics)',
                      );
                      msg = res.message;
                    }
                    ctrl.dispatchRealNotification(
                      title: t('Takvim Dosyası (.ICS) Hazır',
                          'Calendar (.ICS) Exported'),
                      body: msg,
                    );
                  },
                ),
                menuRow(
                  icon: Icons.ios_share_rounded,
                  iconColor: const Color(0xFF10B981),
                  title: t('Vardiya Özeti Paylaş', 'Share Roster Summary'),
                  subtitle: t(
                      'Düzenli aylık özet metnini WhatsApp / Telegram\'a gönder',
                      'Send clean monthly roster summary via WhatsApp or chat'),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final isPro = ctrl.settings.hasActivePro;
                    final usedCredit = !isPro &&
                        ctrl.consumeWatermarkFreeExportIfAvailable();
                    final txt = ctrl.buildFamilyScheduleShareText(
                      forceWatermarkFree: isPro || usedCredit,
                    );
                    Clipboard.setData(ClipboardData(text: txt));
                    final res = await SafeShareHelper.shareText(
                      text: txt,
                      subject: '$monthName ${ctrl.selectedYear} Vardiya Planı',
                    );
                    ctrl.dispatchRealNotification(
                      title: usedCredit
                          ? t('Filigransız Çizelge Paylaşıldı',
                              'Clean Roster Shared')
                          : t('Vardiya Planı Hazır', 'Roster Ready'),
                      body: res.message,
                    );
                  },
                ),
                if (!ctrl.settings.hasActivePro)
                  menuRow(
                    icon: Icons.play_circle_outline_rounded,
                    iconColor: const Color(0xFF0B4F9F),
                    title: t('Reklam İzle: +1 Filigransız Paylaşım Hakkı',
                        'Watch Ad: +1 Watermark-Free Share'),
                    subtitle: t(
                        'Tek seferlik PDF, Excel, PNG veya çizelge filigranını kaldırır',
                        'Removes watermark on your next export or share'),
                    onTap: () {
                      Navigator.pop(ctx);
                      showRewardedWatermarkFreeAd(context, ctrl);
                    },
                  ),
                menuRow(
                  icon: Icons.notifications_active_outlined,
                  iconColor: const Color(0xFFEF4444),
                  title: t('Vardiya Hatırlatıcı Alarm Testi',
                      'Test Shift Reminder'),
                  subtitle: t(
                      'Vardiyadan ${ctrl.settings.alarmMinutesBeforeShift} dk önce sesli bildirim gönderir',
                      'Fires push notification before your shift begins'),
                  onTap: () {
                    Navigator.pop(ctx);
                    ctrl.scheduleRealShiftReminderCountdown(seconds: 4);
                  },
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _buildPaintBrushToolbar(AppThemePreset theme) {
    final t = widget.controller.trEn;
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
                      ? t('Mod: Detay Düzenle (Güne dokunarak saat/prim gir veya fırça seç)',
                          'Mode: Inspect Day (Tap any day to edit hours/bonus, or pick a paint brush)')
                      : t('Hızlı Boyama Fırçası Aktif — Günlere dokunarak seri boyayın:',
                          'Quick Paint Brush Active — Tap calendar cells to paint rapidly:'),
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
                  label: t('Detay Aç', 'Inspect'),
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
                  label: '+2s',
                  icon: Icons.more_time_rounded,
                  selected: _brushKind == _BrushKind.overtime2h,
                  color: theme.secondary,
                  theme: theme,
                  onTap: () =>
                      setState(() => _brushKind = _BrushKind.overtime2h),
                ),
                _brushChip(
                  label: '+4s',
                  icon: Icons.bolt_rounded,
                  selected: _brushKind == _BrushKind.overtime4h,
                  color: theme.secondary,
                  theme: theme,
                  onTap: () =>
                      setState(() => _brushKind = _BrushKind.overtime4h),
                ),
                _brushChip(
                  label: t('Silgi', 'Erase'),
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

  void _openDayEditSheet(BuildContext context, DateTime date) {
    final ctrl = widget.controller;
    final t = ctrl.trEn;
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
                            fontWeight: FontWeight.w700,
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
                              fontWeight: FontWeight.w700,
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
                          '${t("Resmi Tatil Çalışması", "Worked on Public Holiday")} (${holiday.name})',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: theme.danger,
                          ),
                        ),
                        value: draft.holidayWorked,
                        onChanged: (v) => setSheetState(
                            () => draft = draft.copyWith(holidayWorked: v)),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      t('Vardiya Durumu', 'Shift Type'),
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
                          t('Fazla Mesai Süresi', 'Overtime Duration'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: theme.textSecondary,
                          ),
                        ),
                        Text(
                          '${draft.overtimeHours.toStringAsFixed(1)} ${t("Saat", "h")}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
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
                      onChanged: (v) => setSheetState(
                          () => draft = draft.copyWith(overtimeHours: v)),
                    ),
                    const SizedBox(height: 6),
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
                    Text(
                      t('Hızlı Mesai / Nöbet Notu (Tek Dokunuş)',
                          'Quick Reason Tag'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: theme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final tag in [
                          t('Üretim Mesaisi', 'Production OT'),
                          t('Nöbet Devri', 'Shift Cover'),
                          t('Arıza / Bakım', 'Maintenance'),
                          t('Resmi Tatil', 'Holiday'),
                          t('Sefer / Ek Ders', 'Trip / Extra'),
                        ])
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(tag,
                                style: const TextStyle(fontSize: 11)),
                            onPressed: () {
                              setSheetState(() {
                                noteCtrl.text = tag;
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: bonusCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: t('Ek Prim (₺)', 'Bonus (₺)'),
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: noteCtrl,
                            decoration: InputDecoration(
                              labelText: t('Açıklama / Not', 'Note'),
                              isDense: true,
                              border: const OutlineInputBorder(),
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
                            celebrate: draft.overtimeHours >= 2.0,
                          );
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.save_rounded),
                        label: Text(
                          t('Kaydet ve Hesaba İşle', 'Save Entry'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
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
    final t = ctrl.trEn;
    final theme = ctrl.currentTheme;
    final quickImportCtrl = TextEditingController(text: 'G G A A N N İ İ');
    final templates = <(String, String, List<ShiftType>)>[
      (
        '2 Gündüz • 2 Gece • 2 İzin',
        t('Fabrika & üretim en popüler 6 günlük döngü',
            '2 Morning • 2 Night • 2 Off manufacturing cycle'),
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
        t('1 hafta gündüz, 1 hafta akşam, 1 hafta gece',
            'Weekly rotating Morning / Evening / Night shifts'),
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
        t('Sağlık personeli, hastane ve güvenlik nöbet döngüsü',
            '24h On-Duty / 48h Rest hospital & security cycle'),
        [ShiftType.watch24, ShiftType.off, ShiftType.off],
      ),
      (
        '4 Çalışma • 4 Dinlenme (Global 4-on-4-off)',
        t('2 gündüz + 2 gece + 4 gün izin (klasik vardiya döngüsü)',
            '2 Day + 2 Night + 4 Off classic shift cycle'),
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
        'Continental 2-2-3 (Avrupa Standardı)',
        t('Kıta Avrupası hızlı dönüşümlü vardiya sistemi',
            'European fast-rotating 2-2-3 shift pattern'),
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
                        t('Akıllı Vardiya Döngü Sihirbazı',
                            'Smart Shift Rotation Wizard'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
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
                      child: Text(t('Ayı Temizle', 'Clear Month'),
                          style: TextStyle(color: theme.danger)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                        t('WhatsApp / Metinden Hızlı Döngü Aktar',
                            'Quick Text Pattern Importer'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                          color: theme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t('G=Gündüz, A=Akşam, N=Gece, 24=Nöbet, İ=İzin harflerini boşlukla yazın:',
                            'Use M=Morning, E=Evening, N=Night, 24=Watch, O=Off separated by spaces:'),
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
                                ctrl.dispatchRealNotification(
                                  title: t('Vardiya Döngüsü Aktarıldı',
                                      'Shift Cycle Imported'),
                                  body: t(
                                      '$count günlük döngü 90 güne otomatik işlendi.',
                                      '$count-day cycle applied across 90 days.'),
                                );
                              }
                            },
                            child: Text(t('Aktar', 'Import')),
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
                        ctrl.dispatchRealNotification(
                          title: t('90 Günlük Vardiya Hazır',
                              '90-Day Roster Generated'),
                          body: title,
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
