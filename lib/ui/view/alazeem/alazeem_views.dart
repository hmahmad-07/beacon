import 'package:flutter/cupertino.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/charts.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../notices/day_activity.dart';
import '../people/people_view.dart';
import '../people/person_widgets.dart';
import 'sheet_view.dart';
import '../../../core/network/api_paths.dart';

/// Al Azeem: how far today's checklists are, and every report.
class AlAzeemView extends StatelessWidget {
  const AlAzeemView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.alazeemDaily,
    params: const {'range': 'today', 'trend': '1'},
    fresh: true,
    title: 'Al Azeem',
    filters: (context, q) => [
      OptionChips(q, 'range', const [('today', 'Today', null), ('yesterday', 'Yesterday', null)]),
    ],
    blocks: (context, q, d) {
      final c = d.j('counts');
      final range = q.param('range');
      return [
        NightHero(
          colors: (Section.alazeem.light, AppColor.aaDark),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Average progress',
                          style: AppText.small.copyWith(color: AppColor.white.withValues(alpha: .7)),
                        ),
                        SizedBox(height: 0.3.h),
                        Text(
                          '${c.i('complete')} of ${d.i('total')} finished',
                          style: AppText.h1.copyWith(color: AppColor.white, fontSize: 7.05.sp),
                        ),
                        SizedBox(height: 0.59.h),
                        Text(
                          c.i('none') == 0
                              ? 'Everyone has started.'
                              : '${c.i('none')} ${c.i('none') == 1 ? 'person has' : 'people have'} not started yet.',
                          style: AppText.body.copyWith(color: AppColor.white.withValues(alpha: .85)),
                        ),
                      ],
                    ),
                  ),
                  PercentRing(d.i('average'), size: 25.r, dark: true),
                ],
              ),
              SizedBox(height: 2.37.h),
              MiniStats(dark: true, [
                ('${c.i('complete')}', 'Complete'),
                ('${c.i('partial')}', 'In progress'),
                ('${c.i('none')}', 'Not started'),
              ]),
            ],
          ),
        ),
        if (d.l('trend').any((x) => x.i('people') > 0)) ...[
          const Heading('Average progress', note: 'Last 7 days'),
          ParcCard(
            child: BarChart(
              color: Section.alazeem.dark,
              text: (n) => '${n.round()}%',
              bars: [
                for (final x in d.l('trend'))
                  ChartBar(
                    dayText(x.s('date'), 'EEE'),
                    x.i('average').toDouble(),
                    full: dayText(x.s('date'), 'EEEE, d MMMM'),
                    highlight: x == d.l('trend').last,
                  ),
              ],
            ),
          ),
        ],
        if (q.rows.isNotEmpty) ...[
          const Heading('Each person'),
          ParcCard(
            child: Bars(section: Section.alazeem, whole: 100, [
              for (final r in q.rows.take(8))
                (r.j('person').s('name') ?? '', r.i('percent'), '${r.i('done')} of ${r.i('total')}'),
            ]),
          ),
        ],
        DayActivity.of(
          _ticked(q.rows),
          day: q.rows.firstOrNull?.s('date'),
          onAll: () => AppRoutes.push(ProgressView(range: range)),
        ),
        const Heading('Menu'),
        MenuGrid(section: Section.alazeem, [
          MenuTile(
            CupertinoIcons.arrow_up_right,
            'Daily progress',
            'Every person, any dates',
            () => ProgressView(range: range),
          ),
          MenuTile(
            CupertinoIcons.photo_fill_on_rectangle_fill,
            'Task log',
            'Ticked tasks with photos',
            () => TasksView(range: range),
          ),
          MenuTile(
            CupertinoIcons.calendar,
            'People and months',
            'Each person, day by day, PDF',
            () => const PeopleView(app: 'alazeem'),
          ),
          MenuTile(
            CupertinoIcons.list_bullet,
            'Role checklists',
            'What each role has to do',
            () => const ChecklistsView(),
          ),
        ]),
      ];
    },
  );
}

/// Who worked on a checklist that day, the last tick first.
List<J> _ticked(List<J> rows) => [
  for (final r in rows)
    if (r.has('last_tick'))
      J({
        'kind': r.i('percent') >= 100 ? 'aa_complete' : 'aa_tick',
        'title': r.j('person').s('name'),
        'body': '${r.i('done')} of ${r.i('total')} tasks · ${r.i('percent')}%',
        'at': r.s('last_tick'),
        'link': r.has('sheet_id') ? 'sheet' : null,
        'link_id': r.i('sheet_id'),
      }),
]..sort((a, b) => b.s('at')!.compareTo(a.s('at')!));

class ProgressRow extends StatelessWidget {
  const ProgressRow(this.r, {super.key, this.showDate = false});

  final J r;
  final bool showDate;

  @override
  Widget build(BuildContext context) => ParcCard(
    onTap: r.has('sheet_id') ? () => AppRoutes.push(SheetView(id: r.i('sheet_id'))) : null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PersonHead(
          r.j('person'),
          line: [
            r.j('person').s('code'),
            r.s('role'),
            if (showDate) dayText(r.s('date'), 'd MMM'),
          ].whereType<String>().join(' · '),
          end: ToneTag.of(r.j('status')),
        ),
        SizedBox(height: 1.78.h),
        ProgressLine(r.i('percent') / 100),
        SizedBox(height: 1.04.h),
        Row(
          children: [
            Expanded(child: Text('${r.i('done')} of ${r.i('total')} tasks · ${r.i('percent')}%', style: AppText.small)),
            if (r.i('photos') > 0) ...[
              Icon(CupertinoIcons.camera_fill, size: 4.49.r, color: AppColor.muted),
              Text(' ${r.i('photos')}   ', style: AppText.small),
            ],
            if (r.has('last_tick')) Text('last ${when(r.s('last_tick'), 'hh:mm a')}', style: AppText.small),
          ],
        ),
      ],
    ),
  );
}

class ProgressView extends StatelessWidget {
  const ProgressView({super.key, this.range = 'today'});

  final String range;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.alazeemDaily,
    params: {'range': range},
    title: 'Daily progress',
    export: 'alazeem-daily',
    filters: (context, q) {
      final c = q.data?.j('counts') ?? const J({});
      int? n(String key) => q.param('result').isEmpty && !c.isEmpty ? c.i(key) : null;
      return [
        SearchFilterBar(
          query: q,
          hint: 'Name or employee code',
          sites: true,
          people: true,
          dates: true,
          app: 'alazeem',
        ),
        RangeChips(q),
        OptionChips(q, 'result', [
          ('', 'All', null),
          ('complete', 'Complete', n('complete')),
          ('partial', 'In progress', n('partial')),
          ('none', 'Not started', n('none')),
        ]),
      ];
    },
    blocks: (context, q, d) => [
      Padding(
        padding: EdgeInsets.only(bottom: 1.48.h),
        child: Text('Average daily progress ${d.i('average')}%', style: AppText.title),
      ),
    ],
    row: (context, r) => ProgressRow(r, showDate: true),
    empty: 'No checklists for these filters.',
  );
}

class TasksView extends StatelessWidget {
  const TasksView({super.key, this.range = 'today'});

  final String range;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.tasks,
    params: {'range': range},
    title: 'Task log',
    export: 'alazeem-tasks',
    filters: (context, q) => [
      SearchFilterBar(
        query: q,
        hint: 'Task, note, name or code',
        sites: true,
        people: true,
        dates: true,
        app: 'alazeem',
      ),
      RangeChips(q),
      OptionChips(q, 'result', const [
        ('', 'All', null),
        ('photos', 'With photos', null),
        ('nophotos', 'Without photos', null),
      ]),
    ],
    blocks: (context, q, d) => [
      Padding(
        padding: EdgeInsets.only(bottom: 1.78.h),
        child: ParcCard(
          margin: EdgeInsets.zero,
          child: MiniStats([
            (money(d.n('total')), 'Tasks ticked'),
            (money(d.n('with_photos')), 'With photos'),
            ('${d.i('people')}', 'People'),
          ]),
        ),
      ),
    ],
    empty: 'No ticked tasks for these filters.',
    row: (context, r) => ParcCard(
      onTap: () => AppRoutes.push(SheetView(id: r.i('sheet_id'))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonHead(
            r.j('person'),
            size: 11.54.r,
            line: '${r.s('role') ?? ''} · ${when(r.s('at'))}',
            end: Icon(CupertinoIcons.checkmark_circle_fill, color: AppColor.ok, size: 6.73.r),
          ),
          SizedBox(height: 1.48.h),
          Text(r.s('task') ?? '', style: AppText.body.copyWith(color: AppColor.ink)),
          Text([r.s('section'), r.s('time'), r.s('frequency')].whereType<String>().join(' · '), style: AppText.small),
          if (r.s('note') != null)
            Text('Note: ${r.s('note')}', style: AppText.small.copyWith(color: AppColor.goldText)),
          if (r.strings('photos').isNotEmpty) ...[
            SizedBox(height: 1.48.h),
            PhotoStrip(r.strings('photos'), size: 24.36.r),
          ],
        ],
      ),
    ),
  );
}

class ChecklistsView extends StatelessWidget {
  const ChecklistsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.checklists,
    title: 'Role checklists',
    filters: (context, q) => [
      if (q.data != null)
        ChipRow(
          children: [
            for (final r in q.data!.l('roles'))
              ParcChip(
                r.s('label') ?? '',
                on: r.s('key') == q.data!.s('role'),
                onTap: () => q.set({'role': r.s('key') ?? ''}),
              ),
          ],
        ),
    ],
    blocks: (context, q, d) => d.s('name') == null
        ? [const Message('No checklists yet.')]
        : [
            ParcCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.s('name')!, style: AppText.h2),
                  SizedBox(height: 0.59.h),
                  Facts([
                    ('Reports to', d.s('reports_to')),
                    ('Staff with this role', '${d.i('staff')}'),
                    ('Tasks', [for (final c in d.l('counts')) '${c.i('n')} ${c.s('label')!.toLowerCase()}'].join(', ')),
                  ]),
                ],
              ),
            ),
            for (final s in d.l('sections')) ...[
              Heading(s.s('title') ?? '', note: '${s.l('items').length} tasks'),
              ParcCard(
                padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.59.h),
                child: Column(
                  children: [
                    for (final (n, i) in s.l('items').indexed)
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 1.63.h),
                        decoration: BoxDecoration(
                          border: n == 0 ? null : const Border(top: BorderSide(color: AppColor.line)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              i.s('task') ?? '',
                              style: AppText.body.copyWith(color: AppColor.ink, fontSize: 3.9.sp),
                            ),
                            Text(
                              '${i.s('time') ?? ''} · ${i.s('frequency') ?? ''}',
                              style: AppText.small.copyWith(fontSize: 3.03.sp),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
  );
}
