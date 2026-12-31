import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/Sales/sales_models.dart';
import '../../../../core/resources/app_colors.dart';
import '../../../../core/utils/json_x.dart';
import '../../../components/site_design.dart';
import 'package:beacon/ui/parc/theme.dart';
import 'package:beacon/ui/parc/widgets.dart' show NightHero;
import '../../../components/custom_date_picker.dart';
import '../../../components/custom_date_range_picker.dart';
import '../../../components/custom_month_picker.dart';
import 'sales_widgets.dart';
import '../../../../core/extensions/routes.dart';
import '../../../parc/filters.dart';

// ============================================================ Formatting

final DateFormat salesMonthYearFormat = DateFormat('MMMM yyyy');
final DateFormat _monthShortFormat = DateFormat('MMM');
final DateFormat _dayLongFormat = DateFormat('dd MMM yyyy');
final DateFormat _dayShortFormat = DateFormat('dd MMM');
final DateFormat _monthKeyFormat = DateFormat('yyyy-MM');
final DateFormat _dayKeyFormat = DateFormat('yyyy-MM-dd');
final DateFormat _dayOfMonthFormat = DateFormat('dd');
final DateFormat _clockFormat = DateFormat('h:mm a');

/// "October 2026", "23 Oct 2026" or "01 Oct – 31 Oct 2026".
String salesPeriodLabel(SalesFilters filters) {
  if (filters.date != null) return _dayLongFormat.format(filters.date!);
  if (filters.dateFrom != null && filters.dateTo != null) {
    return '${_dayShortFormat.format(filters.dateFrom!)} – ${_dayLongFormat.format(filters.dateTo!)}';
  }
  final now = DateTime.now();
  return salesMonthYearFormat.format(
    DateTime(filters.year ?? now.year, filters.month ?? now.month),
  );
}

/// "Updated 11:52 AM", or empty before the first successful load.
String salesUpdatedLabel(DateTime? at) =>
    at == null ? "" : "Updated ${_clockFormat.format(at)}";

/// "2026-10" becomes "Oct". Falls back to the raw key if it cannot be parsed.
String salesMonthKeyLabel(String key) {
  try {
    return _monthShortFormat.format(_monthKeyFormat.parseStrict(key));
  } catch (_) {
    return key;
  }
}

/// "2026-10-05" becomes "05".
String salesDayKeyLabel(String key) {
  try {
    return _dayOfMonthFormat.format(_dayKeyFormat.parseStrict(key));
  } catch (_) {
    return key;
  }
}

/// "2026-10-05" becomes "05 Oct".
String salesDayKeyShort(String key) {
  try {
    return _dayShortFormat.format(_dayKeyFormat.parseStrict(key));
  } catch (_) {
    return key;
  }
}

/// "Today", "Yesterday" or "Monday, 05 Oct".
String salesDayTitle(DateTime day) {
  final ago = pkToday().difference(DateTime(day.year, day.month, day.day));
  return switch (ago.inHours) {
    >= 0 && < 24 => 'Today',
    >= 24 && < 48 => 'Yesterday',
    _ => DateFormat('EEEE, dd MMM').format(day),
  };
}

/// "2026-10-05" becomes "05 Oct 2026".
String salesDayKeyFull(String key) {
  try {
    return _dayLongFormat.format(_dayKeyFormat.parseStrict(key));
  } catch (_) {
    return key;
  }
}

/// "2026-10" becomes "October 2026".
String salesMonthKeyFull(String key) {
  try {
    return salesMonthYearFormat.format(_monthKeyFormat.parseStrict(key));
  } catch (_) {
    return key;
  }
}

/// "2026-10-05" becomes "Monday".
String salesWeekday(String key) {
  try {
    return DateFormat('EEEE').format(_dayKeyFormat.parseStrict(key));
  } catch (_) {
    return key;
  }
}

/// "14:05" becomes "2:05 PM".
String? salesClock(String? time) {
  if (time == null) return null;
  try {
    return _clockFormat.format(DateFormat('HH:mm').parseStrict(time));
  } catch (_) {
    return time;
  }
}

/// What a period is compared with: "November", "1–15 Nov", "30 Dec 2026".
String salesBeforeLabel(SalesComparison c) {
  final from = c.previousFrom, to = c.previousTo;
  if (from == null || to == null) return 'the period before';
  if (from == to) return _dayLongFormat.format(from);
  if (from.month == to.month && from.year == to.year && from.day == 1) {
    final whole = to.day == DateTime(to.year, to.month + 1, 0).day;
    return whole
        ? DateFormat('MMMM').format(from)
        : '1–${to.day} ${_monthShortFormat.format(from)}';
  }
  return '${_dayShortFormat.format(from)} – ${_dayShortFormat.format(to)}';
}

/// Whether "2026-12" is the month we are in.
bool salesIsRunningMonth(String key) {
  final now = pkToday();
  return key == '${now.year}-${'${now.month}'.padLeft(2, '0')}';
}

/// First and last day of the period.
(DateTime, DateTime) salesPeriodDays(SalesFilters f) {
  if (f.date != null) return (f.date!, f.date!);
  if (f.dateFrom != null && f.dateTo != null) return (f.dateFrom!, f.dateTo!);
  final now = pkToday();
  final year = f.year ?? now.year, month = f.month ?? now.month;
  return (DateTime(year, month), DateTime(year, month + 1, 0));
}

/// The period of the same length before (-1) or after (1) this one, or null
/// when it has not begun yet.
SalesFilters? salesPeriodStep(SalesFilters f, int by) {
  final (from, to) = salesPeriodDays(f);
  final SalesFilters next;
  if (f.date != null) {
    next = SalesFilters(date: DateTime(from.year, from.month, from.day + by));
  } else if (f.dateFrom != null && f.dateTo != null) {
    final days =
        (DateTime.utc(
              to.year,
              to.month,
              to.day,
            ).difference(DateTime.utc(from.year, from.month, from.day)).inDays +
            1) *
        by;
    next = SalesFilters(
      dateFrom: DateTime(from.year, from.month, from.day + days),
      dateTo: DateTime(to.year, to.month, to.day + days),
    );
  } else {
    final month = DateTime(from.year, from.month + by);
    next = SalesFilters(month: month.month, year: month.year);
  }
  return salesPeriodDays(next).$1.isAfter(pkToday()) ? null : next;
}

/// The period in the middle and an arrow on each side for the one before and
/// the one after. A tap on the period opens the choices.
class SalesPeriodBar extends StatelessWidget {
  const SalesPeriodBar({
    super.key,
    required this.filters,
    required this.onChanged,
    this.dayOnly = false,
    this.monthOnly = false,
  });

  final SalesFilters filters;
  final ValueChanged<SalesFilters> onChanged;

  /// Only single days, or only months, can be chosen.
  final bool dayOnly, monthOnly;

  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData icon, String label, SalesFilters? to) => Semantics(
      button: true,
      label: label,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size.square(44),
        onPressed: to == null ? null : () => onChanged(to),
        child: Icon(
          icon,
          size: 4.65.r,
          color: to == null ? P.muted.withValues(alpha: .4) : P.goldDeep,
        ),
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: AppColor.white,
        borderRadius: BorderRadius.circular(5.13.r),
        border: Border.all(color: P.line),
      ),
      child: Row(
        children: [
          arrow(
            CupertinoIcons.chevron_left,
            'Previous period',
            salesPeriodStep(filters, -1),
          ),
          Expanded(
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(44),
              onPressed: () => _choose(context),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    CupertinoIcons.calendar,
                    size: 4.65.r,
                    color: P.goldDeep,
                  ),
                  SizedBox(width: 1.92.w),
                  Flexible(
                    child: Text(
                      salesPeriodLabel(filters),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: P.title.copyWith(fontSize: 3.77.sp),
                    ),
                  ),
                ],
              ),
            ),
          ),
          arrow(
            CupertinoIcons.chevron_right,
            'Next period',
            salesPeriodStep(filters, 1),
          ),
        ],
      ),
    );
  }

  Future<void> _choose(BuildContext context) async {
    if (monthOnly) {
      await CustomMonthPicker.showMonthPickerDialog(
        context: context,
        selectedMonth: salesPeriodDays(filters).$1,
        onMonthSelected: (m) =>
            onChanged(SalesFilters(month: m.month, year: m.year)),
      );
      return;
    }
    if (dayOnly) {
      final today = pkToday();
      await CustomDatePicker(
        hint: 'Select date',
        selectedDate: filters.date ?? today,
        firstDate: DateTime(today.year - 3),
        lastDate: today,
        onDateSelected: (day) => onChanged(SalesFilters(date: day)),
      ).pickDate(context);
      return;
    }
    final next = await showSalesPeriodSheet(context, filters);
    if (next != null) onChanged(next);
  }
}

// ============================================================ Surfaces

/// Headline figure with the growth pill, drawn on the business accent.
class SalesHero extends StatelessWidget {
  const SalesHero({
    super.key,
    required this.accent,
    required this.title,
    required this.value,
    this.subtitle,
    this.comparison,
  });

  final Color accent;
  final String title;
  final String value;
  final String? subtitle;
  final SalesComparison? comparison;

  @override
  Widget build(BuildContext context) {
    return NightHero(
      colors: (accent, siteNight(accent)),
      child: SizedBox(width: double.infinity, child: _heroContent()),
    );
  }

  Widget _heroContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 2.6.sp,
            letterSpacing: 1,
            fontWeight: FontWeight.w600,
            color: AppColor.white.withValues(alpha: 0.85),
          ),
        ),
        1.height,
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: TextStyle(
              fontSize: 28,
              letterSpacing: -.5,
              fontWeight: FontWeight.w800,
              color: P.goldLight,
            ),
          ),
        ),
        if (subtitle != null) ...[
          0.8.height,
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 3.1.sp,
              color: AppColor.white.withValues(alpha: 0.9),
            ),
          ),
        ],
        if (comparison != null) ...[
          1.6.height,
          _GrowthPill(comparison: comparison!),
        ],
      ],
    );
  }
}

class _GrowthPill extends StatelessWidget {
  const _GrowthPill({required this.comparison});

  final SalesComparison comparison;

  @override
  Widget build(BuildContext context) {
    final percent = comparison.growthPercent;
    final icon = comparison.isUp
        ? CupertinoIcons.arrow_up_right
        : comparison.isDown
        ? CupertinoIcons.arrow_down_right
        : CupertinoIcons.arrow_right;
    final before = salesBeforeLabel(comparison);
    final text = percent == null
        ? 'No sales in $before to compare with'
        : '${percent.abs().toStringAsFixed(1)}% ${percent < 0 ? 'less' : 'more'} than $before';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 0.7.h),
      decoration: BoxDecoration(
        color: AppColor.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 4.w, color: AppColor.white),
          1.width,
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 2.9.sp,
                fontWeight: FontWeight.w600,
                color: AppColor.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Label, big value and optional caption, with an optional icon.
class SalesKpi extends StatelessWidget {
  const SalesKpi({
    super.key,
    required this.label,
    required this.value,
    required this.accent,
    this.caption,
    this.icon,
  });

  final String label;
  final String value;
  final Color accent;
  final String? caption;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => SiteStatTile(
    label: label,
    value: value,
    icon: icon ?? CupertinoIcons.chart_bar_fill,
    color: accent,
    caption: caption,
  );
}

/// Two or three segment switch (iOS style).
class SalesSegmentedControl<T extends Object> extends StatelessWidget {
  const SalesSegmentedControl({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SiteSegmented(
        labels: options.values.toList(),
        selected: options.keys.toList().indexOf(value),
        onChanged: (i) {
          final next = options.keys.elementAt(i);
          if (next != value) onChanged(next);
        },
      ),
    );
  }
}

/// Compact button that shows the current filter and opens a sheet.
class SalesPillButton extends StatelessWidget {
  const SalesPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColor.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10.r),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.1.h),
          decoration: BoxDecoration(
            color: AppColor.white,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: P.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 4.w, color: P.goldDeep),
              2.width,
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 3.2.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColor.appDarkColor,
                  ),
                ),
              ),
              1.width,
              Icon(
                CupertinoIcons.chevron_down,
                size: 5.w,
                color: AppColor.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================ Charts

class SalesBar {
  const SalesBar({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final double value;
  final bool highlight;
}

/// Builds chart bars from trend points. The last point is highlighted.
List<SalesBar> salesBarsFrom(
  List<SalesDayPoint> points,
  String Function(String key) labelOf,
) {
  return [
    for (var i = 0; i < points.length; i++)
      SalesBar(
        label: labelOf(points[i].label),
        value: points[i].salesAmount,
        highlight: i == points.length - 1,
      ),
  ];
}

/// Vertical bar chart. Heights are relative to the largest bar.
class SalesBarChart extends StatelessWidget {
  const SalesBarChart({super.key, required this.bars, required this.accent});

  final List<SalesBar> bars;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (bars.isEmpty) {
      return const SalesEmptyState(message: "No data for this period.");
    }
    final maxValue = bars.fold<double>(
      0,
      (m, bar) => bar.value > m ? bar.value : m,
    );

    return SizedBox(
      height: 24.h,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, bar) in bars.indexed)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 0.4.w),
                child: Column(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: _ratio(bar.value, maxValue),
                          child: Container(
                            decoration: BoxDecoration(
                              color: bar.highlight
                                  ? accent
                                  : accent.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(1.5.w),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    1.height,
                    // A month of days has room for every fifth label only;
                    // that one may be wider than its bar.
                    SizedBox(
                      height: 2.2.h,
                      child: bars.length > 14 && i % 5 != 0
                          ? null
                          : OverflowBox(
                              maxWidth: bars.length > 14 ? 12.w : null,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  bar.label,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 2.6.sp,
                                    color: AppColor.grey,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  double _ratio(double value, double max) {
    if (max <= 0 || value <= 0) return 0.02;
    return (value / max).clamp(0.02, 1.0).toDouble();
  }
}

// ============================================================ Sheets

/// The app's own bottom sheet, for the Sales screens.
Future<T?> showSalesSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext sheetContext) builder,
}) {
  return showParcSheet<T>(
    context,
    title: title,
    child: Padding(
      padding: EdgeInsets.fromLTRB(3.21.w, 0, 3.21.w, 2.h),
      child: Builder(builder: builder),
    ),
  );
}

/// One tappable choice inside a sheet.
class SalesOptionTile extends StatelessWidget {
  const SalesOptionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.2.h),
      leadingSize: 11.r,
      leading: Container(
        padding: EdgeInsets.all(2.2.w),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColor.appColor1.withValues(alpha: 0.1),
        ),
        child: Icon(icon, size: 5.w, color: AppColor.appColor1),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 3.6.sp,
          fontWeight: FontWeight.w600,
          color: AppColor.appDarkColor,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 2.9.sp, color: AppColor.grey),
      ),
      trailing: Icon(CupertinoIcons.chevron_right, color: AppColor.grey),
      onTap: onTap,
    );
  }
}

/// Period sheet. Each option opens the same picker the other modules use
/// (month, date range or single day). The chosen period is returned to the
/// caller, which applies it to every Sales screen.
Future<SalesFilters?> showSalesPeriodSheet(
  BuildContext context,
  SalesFilters current,
) {
  return showSalesSheet<SalesFilters>(
    context,
    title: "Select period",
    builder: (_) => _PeriodOptions(current: current),
  );
}

class _PeriodOptions extends StatelessWidget {
  const _PeriodOptions({required this.current});

  final SalesFilters current;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final month = DateTime(
      current.year ?? now.year,
      current.month ?? now.month,
    );
    final hasRange = current.dateFrom != null && current.dateTo != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SalesOptionTile(
          icon: CupertinoIcons.calendar_badge_plus,
          title: "Calendar month",
          subtitle: current.date == null && !hasRange
              ? salesMonthYearFormat.format(month)
              : "Switch to a whole month",
          onTap: () => _pickMonth(context, month),
        ),
        SalesOptionTile(
          icon: CupertinoIcons.calendar,
          title: "Date range",
          subtitle: hasRange
              ? salesPeriodLabel(current)
              : "Choose a start and an end date",
          onTap: () => _pickRange(context),
        ),
        SalesOptionTile(
          icon: CupertinoIcons.calendar_today,
          title: "Single day",
          subtitle: current.date != null
              ? salesPeriodLabel(current)
              : "Sales for one date",
          onTap: () => _pickDay(context, now),
        ),
      ],
    );
  }

  void _pickMonth(BuildContext context, DateTime month) {
    CustomMonthPicker.showMonthPickerDialog(
      context: context,
      selectedMonth: month,
      onMonthSelected: (picked) => AppRoutes.pop(
        current.copyWith(
          month: picked.month,
          year: picked.year,
          clearRange: true,
          clearDate: true,
        ),
      ),
    );
  }

  Future<void> _pickRange(BuildContext context) async {
    final start = current.dateFrom;
    final end = current.dateTo;
    final result = await CustomDateRangePicker.show(
      context,
      initialRange: start != null && end != null
          ? DateTimeRange(start: start, end: end)
          : null,
    );
    final range = result.range;
    if (range == null || !context.mounted) return;
    AppRoutes.pop(
      current.copyWith(
        dateFrom: range.start,
        dateTo: range.end,
        clearDate: true,
      ),
    );
  }

  Future<void> _pickDay(BuildContext context, DateTime now) async {
    final picker = CustomDatePicker(
      hint: "Select date",
      selectedDate: current.date ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      onDateSelected: (day) {
        AppRoutes.pop(current.copyWith(date: day, clearRange: true));
      },
    );
    await picker.pickDate(context);
  }
}

/// One entry in a picker sheet (a salesperson or an order booker).
class SalesPickerOption {
  const SalesPickerOption({
    required this.id,
    required this.name,
    required this.subtitle,
  });

  final String id;
  final String name;
  final String subtitle;
}

class SalesPickerChoice {
  const SalesPickerChoice(this.option);

  /// Null means "All".
  final SalesPickerOption? option;
}

/// Lets the user pick one salesperson, or "All". Returns null if dismissed.
Future<SalesPickerChoice?> showSalesPickerSheet(
  BuildContext context, {
  required String title,
  required String allLabel,
  required List<SalesPickerOption> options,
  String? selectedId,
}) {
  final selected = selectedId == null || selectedId.isEmpty ? null : selectedId;
  final accent = AppColor.appColor1;

  return showSalesSheet<SalesPickerChoice>(
    context,
    title: title,
    builder: (sheetContext) {
      return ListView(
        shrinkWrap: true,
        children: [
          CupertinoListTile(
            leading: Icon(CupertinoIcons.person_3_fill, color: accent),
            title: Text(
              allLabel,
              style: TextStyle(
                fontSize: 3.6.sp,
                fontWeight: FontWeight.w600,
                color: AppColor.appDarkColor,
              ),
            ),
            trailing: selected == null
                ? Icon(CupertinoIcons.checkmark_alt, color: accent)
                : null,
            onTap: () => AppRoutes.pop(const SalesPickerChoice(null)),
          ),
          for (final option in options)
            CupertinoListTile(
              leading: Icon(CupertinoIcons.person_fill, color: AppColor.grey),
              title: Text(
                option.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 3.6.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColor.appDarkColor,
                ),
              ),
              subtitle: Text(
                option.subtitle,
                style: TextStyle(fontSize: 2.9.sp, color: AppColor.grey),
              ),
              trailing: selected == option.id
                  ? Icon(CupertinoIcons.checkmark_alt, color: accent)
                  : null,
              onTap: () => AppRoutes.pop(SalesPickerChoice(option)),
            ),
        ],
      );
    },
  );
}
