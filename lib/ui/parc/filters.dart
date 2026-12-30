import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/sizer.dart';
import '../../core/controllers/api_query.dart';
import '../../core/controllers/parc_session.dart';
import '../../core/utils/json_x.dart';
import 'theme.dart';
import 'widgets.dart';
import '../../core/extensions/routes.dart';

/// Search box with the filter button at its right (site, role, person, dates).
class SearchFilterBar extends StatefulWidget {
  const SearchFilterBar({
    super.key,
    required this.query,
    this.hint,
    this.sites = false,
    this.app,
    this.roles = false,
    this.people = false,
    this.dates = false,
  });

  final ApiQuery query;

  final String? hint;
  final bool sites, roles, people, dates;

  /// Whose roles and people to offer: 'fieldflo' or 'alazeem'.
  final String? app;

  bool get hasFilters => sites || roles || people || dates;

  /// Only the round filter button, for pages without a search box.
  Widget get button {
    final count = query.changed(['site', 'role', 'user']);
    return Builder(
      builder: (context) => Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        backgroundColor: P.goldDeep,
        child: RoundIcon(
          Icons.tune_rounded,
          tooltip: 'Filters',
          onTap: () => showParcSheet(
            context,
            title: 'Filters',
            child: ListenableBuilder(listenable: query, builder: (context, _) => _FilterSheet(this)),
          ),
        ),
      ),
    );
  }

  @override
  State<SearchFilterBar> createState() => _SearchFilterBarState();
}

class _SearchFilterBarState extends State<SearchFilterBar> {
  late final TextEditingController _text = TextEditingController(text: widget.query.param('q'));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.query;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 5.77.w),
      child: Row(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), boxShadow: P.shadow),
              child: SizedBox(
                height: 14.74.r,
                child: TextField(
                  controller: _text,
                  onChanged: q.search,
                  onSubmitted: (v) => q.set({'q': v.trim()}),
                  textInputAction: TextInputAction.search,
                  style: P.body.copyWith(color: P.ink, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: P.small.copyWith(fontSize: 3.9.sp),
                    prefixIcon: Icon(Icons.search_rounded, color: P.muted, size: 6.73.r),
                    suffixIcon: q.param('q').isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: Icon(Icons.close_rounded, size: 5.77.r, color: P.muted),
                            onPressed: () {
                              _text.clear();
                              q.set({'q': ''});
                            },
                          ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 5.13.w),
                    border: _border(P.line),
                    enabledBorder: _border(P.line),
                    focusedBorder: _border(P.gold),
                  ),
                ),
              ),
            ),
          ),
          if (widget.hasFilters) ...[SizedBox(width: 3.21.w), widget.button],
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(99),
    borderSide: BorderSide(color: color),
  );
}

/// Rounded sheet from the bottom with a title.
Future<void> showParcSheet(BuildContext context, {required String title, required Widget child}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: P.cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(8.97.r))),
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .82),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 13.46.r,
                  height: 1.44.r,
                  margin: EdgeInsets.only(top: 1.48.h, bottom: 1.18.h),
                  decoration: BoxDecoration(color: P.line, borderRadius: BorderRadius.circular(2.88.r)),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(6.41.w, 0.89.h, 6.41.w, 1.48.h),
                child: Text(title, style: P.h2.copyWith(fontSize: 6.41.sp)),
              ),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );

class _FilterSheet extends StatelessWidget {
  const _FilterSheet(this.bar);

  final SearchFilterBar bar;

  @override
  Widget build(BuildContext context) {
    final q = bar.query;
    final session = context.read<ParcSession>();
    final app = bar.app ?? '';
    Widget label(String text) => Padding(
      padding: EdgeInsets.only(top: 2.07.h, bottom: 1.18.h),
      child: Text(text, style: P.title),
    );
    Widget pick(String key, String value, String text, {String? logo}) => Padding(
      padding: EdgeInsets.only(bottom: 1.18.h),
      child: ParcChip(text, on: q.param(key) == value, logo: logo, onTap: () => q.set({key: value})),
    );
    final chosen = session.people(app).where((p) => '${p.i('id')}' == q.param('user')).firstOrNull;

    return ListView(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(6.41.w, 0, 6.41.w, 2.67.h),
      children: [
        if (bar.dates) ...[
          label('Dates'),
          ParcCard(
            margin: EdgeInsets.zero,
            onTap: () => pickRange(context, q),
            child: Row(
              children: [
                const Icon(Icons.date_range_rounded, color: P.goldDeep),
                SizedBox(width: 3.85.w),
                Expanded(child: Text(rangeText(q), style: P.title)),
                const Icon(Icons.chevron_right_rounded, color: P.muted),
              ],
            ),
          ),
        ],
        if (bar.sites) ...[
          label('Site'),
          Wrap(
            children: [
              pick('site', '', 'All sites'),
              for (final s in session.sites)
                pick('site', '${s.i('id')}', s.s('name') ?? '', logo: unitBrand(s.s('key')).logo),
            ],
          ),
        ],
        if (bar.roles) ...[
          label('Role'),
          Wrap(
            children: [
              pick('role', '', 'Everyone'),
              for (final r in session.roles(app)) pick('role', r.s('key') ?? '', r.s('label') ?? ''),
            ],
          ),
        ],
        if (bar.people) ...[
          label('Person'),
          ParcCard(
            margin: EdgeInsets.zero,
            onTap: () => _pickPerson(context, q, session.people(app)),
            child: Row(
              children: [
                const Icon(Icons.person_search_rounded, color: P.goldDeep),
                SizedBox(width: 3.85.w),
                Expanded(child: Text(titleCase(chosen?.s('name') ?? 'Everyone'), style: P.title)),
                const Icon(Icons.chevron_right_rounded, color: P.muted),
              ],
            ),
          ),
        ],
        SizedBox(height: 2.96.h),
        Row(
          children: [
            Expanded(
              child: PillButton(
                'Clear',
                look: ButtonLook.light,
                wide: true,
                onTap: () => q.set({'site': '', 'role': '', 'user': ''}),
              ),
            ),
            SizedBox(width: 3.85.w),
            Expanded(
              child: PillButton('Show results', look: ButtonLook.dark, wide: true, onTap: () => AppRoutes.pop()),
            ),
          ],
        ),
      ],
    );
  }

  void _pickPerson(BuildContext context, ApiQuery q, List<J> people) {
    final search = ValueNotifier('');
    showParcSheet(
      context,
      title: 'Choose a person',
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.41.w),
              child: TextField(
                onChanged: (v) => search.value = v.trim().toLowerCase(),
                decoration: const InputDecoration(
                  hintText: 'Name or employee code',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            Flexible(
              child: ValueListenableBuilder<String>(
                valueListenable: search,
                builder: (context, text, _) {
                  final found = [
                    for (final p in people)
                      if ('${p.s('name')} ${p.s('code')}'.toLowerCase().contains(text)) p,
                  ];
                  void choose(String id) {
                    AppRoutes.pop();
                    q.set({'user': id});
                  }

                  return ListView(
                    shrinkWrap: true,
                    padding: EdgeInsets.all(3.85.r),
                    children: [
                      if (text.isEmpty)
                        ListTile(
                          title: Text('Everyone', style: P.title),
                          onTap: () => choose(''),
                        ),
                      for (final p in found)
                        ListTile(
                          title: Text(titleCase(p.s('name') ?? ''), style: P.title),
                          subtitle: Text(p.s('code') ?? '', style: P.small),
                          onTap: () => choose('${p.i('id')}'),
                        ),
                      if (found.isEmpty) const Message('No one matches.'),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(search.dispose);
  }
}

/// "Today", "This week" or the chosen dates.
String rangeText(ApiQuery q) {
  final from = q.param('from'), to = q.param('to');
  if (from.isEmpty) {
    return switch (q.param('range')) {
      'yesterday' => 'Yesterday',
      'week' => 'This week',
      'month' => 'This month',
      _ => 'Today',
    };
  }
  return from == to || to.isEmpty
      ? dayText(from, 'd MMM yyyy')
      : '${dayText(from, 'd MMM')} – ${dayText(to, 'd MMM yyyy')}';
}

Theme parcPicker(BuildContext context, Widget? child) => Theme(
  data: Theme.of(context).copyWith(
    colorScheme: Theme.of(
      context,
    ).colorScheme.copyWith(primary: P.night, onPrimary: Colors.white, secondaryContainer: P.goldSoft),
  ),
  child: child!,
);

Future<void> pickRange(BuildContext context, ApiQuery q) async {
  final today = pkToday();
  final from = DateTime.tryParse(q.param('from')), to = DateTime.tryParse(q.param('to'));
  final range = await showDateRangePicker(
    context: context,
    firstDate: DateTime(2024),
    lastDate: today,
    initialDateRange: from == null ? null : DateTimeRange(start: from, end: to ?? from),
    builder: parcPicker,
  );
  if (range == null) return;
  q.set({'range': '', 'from': isoDay(range.start), 'to': isoDay(range.end)});
}

/// Today, Yesterday, This week, This month, or own dates.
class RangeChips extends StatelessWidget {
  const RangeChips(this.query, {super.key});

  final ApiQuery query;

  @override
  Widget build(BuildContext context) {
    final own = query.param('from').isNotEmpty;
    final range = query.param('range').isEmpty ? 'today' : query.param('range');
    return ChipRow(
      children: [
        for (final (key, label) in [
          ('today', 'Today'),
          ('yesterday', 'Yesterday'),
          ('week', 'This week'),
          ('month', 'This month'),
        ])
          ParcChip(label, on: !own && range == key, onTap: () => query.set({'range': key, 'from': '', 'to': ''})),
        ParcChip(own ? rangeText(query) : 'Choose dates', on: own, onTap: () => pickRange(context, query)),
      ],
    );
  }
}

/// One choice out of a few, with how many there are of each.
class OptionChips extends StatelessWidget {
  const OptionChips(this.query, this.name, this.options, {super.key});

  final ApiQuery query;
  final String name;
  final List<(String key, String label, int? count)> options;

  @override
  Widget build(BuildContext context) => ChipRow(
    children: [
      for (final (key, label, count) in options)
        ParcChip(label, count: count, on: query.param(name) == key, onTap: () => query.set({name: key})),
    ],
  );
}

/// All sites as chips with their logos.
class SiteChips extends StatelessWidget {
  const SiteChips(this.query, {super.key});

  final ApiQuery query;

  @override
  Widget build(BuildContext context) => ChipRow(
    children: [
      ParcChip('All sites', on: query.param('site').isEmpty, onTap: () => query.set({'site': ''})),
      for (final s in context.read<ParcSession>().sites)
        ParcChip(
          s.s('label') ?? '',
          logo: unitBrand(s.s('key')).logo,
          on: query.param('site') == '${s.i('id')}',
          onTap: () => query.set({'site': '${s.i('id')}'}),
        ),
    ],
  );
}

/// ‹ day ›, tap the date for a calendar. Writes "date".
class DaySwitch extends StatelessWidget {
  const DaySwitch(this.query, {super.key, this.light = false});

  final ApiQuery query;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final today = pkToday();
    final day = DateTime.tryParse(query.param('date')) ?? today;
    void go(DateTime to) => query.set({'date': isoDay(to)});
    return _Switch(
      text: day == today ? 'Today, ${DateFormat('d MMM').format(day)}' : DateFormat('EEE, d MMM yyyy').format(day),
      light: light,
      back: () => go(DateTime(day.year, day.month, day.day - 1)),
      next: day.isBefore(today) ? () => go(DateTime(day.year, day.month, day.day + 1)) : null,
      tap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: day,
          firstDate: DateTime(2024),
          lastDate: today,
          builder: parcPicker,
        );
        if (picked != null) go(picked);
      },
    );
  }
}

/// ‹ month ›. Writes "month".
class MonthSwitch extends StatelessWidget {
  const MonthSwitch(this.query, {super.key, this.light = false});

  final ApiQuery query;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final now = pkToday();
    final month = DateTime.tryParse('${query.param('month')}-01') ?? DateTime(now.year, now.month);
    void go(int by) => query.set({'month': isoMonth(DateTime(month.year, month.month + by))});
    final isNow = month.year == now.year && month.month == now.month;
    return _Switch(
      text: DateFormat('MMMM yyyy').format(month),
      light: light,
      back: () => go(-1),
      next: isNow ? null : () => go(1),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.text, required this.light, required this.back, this.next, this.tap});

  final String text;
  final bool light;
  final VoidCallback back;
  final VoidCallback? next, tap;

  @override
  Widget build(BuildContext context) {
    final fg = light ? Colors.white : P.ink;
    Widget arrow(IconData icon, String tip, VoidCallback? go) => IconButton(
      tooltip: tip,
      onPressed: go,
      icon: Icon(icon, color: go == null ? fg.withValues(alpha: .25) : fg, size: 7.05.r),
    );
    return Container(
      height: 14.74.r,
      decoration: BoxDecoration(
        color: light ? Colors.white.withValues(alpha: .09) : Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: light ? Colors.white.withValues(alpha: .18) : P.line),
      ),
      child: Row(
        children: [
          arrow(Icons.chevron_left_rounded, 'Previous', back),
          Expanded(
            child: InkWell(
              onTap: tap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (tap != null) ...[
                    Icon(Icons.calendar_month_rounded, size: 5.13.r, color: light ? P.goldLight : P.goldDeep),
                    SizedBox(width: 2.24.w),
                  ],
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 4.2.sp, fontWeight: FontWeight.w700, color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
          arrow(Icons.chevron_right_rounded, 'Next', next),
        ],
      ),
    );
  }
}
