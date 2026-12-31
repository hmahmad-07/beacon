import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import 'hr_page.dart';
import 'hr_parts.dart';
import 'hr_person_view.dart';

/// Everybody who works here now, or in one [department].
Widget hrPeoplePage(HrScope scope, {String? department}) => HrPage(
  scope: scope,
  report: 'people',
  title: department == null ? 'People' : hrName(department),
  byMonth: false,
  children: (v) {
    final all = [
      for (final p in v.body.l('data'))
        if (department == null || p.s('department') == department) p,
    ];
    final types = <String, int>{};
    for (final p in all) {
      types.update(p.s('job_type') ?? '', (n) => n + 1, ifAbsent: () => 1);
    }
    final s = v.summary;
    return [
      SalesFigure.of(
        v.accent,
        label: 'People working here',
        value: '${all.length}',
        note: [for (final t in types.entries) '${t.value} ${t.key.toLowerCase()}'].join(' · '),
      ),
      if (department == null) ...[
        const Heading('Departments'),
        SalesList(
          hrShares(v.accent, s.l('departments'), onTap: (name) => pushHr(hrPeoplePage(scope, department: name))),
          empty: 'Nobody works here.',
        ),
        if (scope.site == null) ...[const Heading('Sites'), SalesList(hrShares(v.accent, s.l('sites')), empty: '')],
      ],
      const HrSearchPlace(),
      if (all.any((p) => p.has('born')) && all.any((p) => !p.has('born')))
        SalesBlock(RemarkBox('No date of birth in the ERP: ${hrPeople(all.where((p) => !p.has('born')).length)}.')),
      const Heading('Everybody'),
      SalesList([
        for (final p in v.found(all))
          HrPersonTile(
            p,
            value: p.has('born') ? dayText(p.s('born'), 'd MMM yyyy') : null,
            valueNote: p.has('born') ? 'date of birth' : null,
            onTap: () => pushHr(hrPersonPage(scope, p.s('code') ?? '')),
          ),
      ], empty: 'Nobody found.'),
    ];
  },
  pdf: (v) => (
    facts: [
      ('People', '${v.summary.i('people')}'),
      for (final t in v.summary.l('job_types').take(3)) (t.s('name') ?? '', '${t.i('count')}'),
    ],
    tables: [
      SalesTable(
        'Everybody',
        const [
          SalesColumn('Code', flex: 1.4),
          SalesColumn('Name', flex: 4),
          SalesColumn('Designation', flex: 3),
          SalesColumn('Department', flex: 3),
          SalesColumn('Job type', flex: 2.2),
          SalesColumn('Date of birth', flex: 2.4),
          SalesColumn('Joined', flex: 2.2),
        ],
        [
          for (final p in v.body.l('data'))
            if (department == null || p.s('department') == department)
              [
                p.s('code') ?? '',
                hrName(p.s('name')),
                hrName(p.s('designation')),
                hrName(p.s('department')),
                p.s('job_type') ?? '',
                p.has('born') ? dayText(p.s('born'), 'd MMM yyyy') : '',
                p.has('joined') ? dayText(p.s('joined'), 'd MMM yyyy') : '',
              ],
        ],
      ),
    ],
    note: null,
  ),
);

/// Who joined and who left.
Widget hrMovesPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'moves',
  title: 'Joined and left',
  children: (v) {
    final joined = v.body.j('data').l('joined'), left = v.body.j('data').l('left');
    final change = joined.length - left.length;
    final undated = v.body.i('without_joining_date');
    return [
      SalesFigure.of(
        v.accent,
        label: 'Change in people',
        value: change > 0 ? '+$change' : (change < 0 ? '–${-change}' : '0'),
        note: '${joined.length} joined · ${left.length} left',
      ),
      if (undated > 0)
        SalesBlock(
          RemarkBox(
            '${hrPeople(undated)} who work here have no joining date in the ERP and cannot be counted as joined.',
          ),
        ),
      const Heading('Joined'),
      SalesList([
        for (final p in joined)
          HrPersonTile(
            p,
            value: dayText(p.s('date'), 'd MMM'),
            valueNote: p.b('still_here') ? null : 'left again',
            onTap: () => pushHr(hrPersonPage(scope, p.s('code') ?? '')),
          ),
      ], empty: 'Nobody joined in this month.'),
      const Heading('Left'),
      SalesList([
        for (final p in left)
          HrPersonTile(
            p,
            value: dayText(p.s('date'), 'd MMM'),
            valueNote: p.s('way')?.toLowerCase(),
            onTap: () => pushHr(hrPersonPage(scope, p.s('code') ?? '')),
          ),
      ], empty: 'Nobody left in this month.'),
      const Heading('Month by month'),
      SalesList(
        [
          for (final m in v.body.l('months').reversed)
            AppTile(
              title: dayText('${m.s('month')}-01', 'MMMM yyyy'),
              value: '${m.i('joined')} joined',
              valueNote: '${m.i('left')} left',
              onTap: () => scope.month = DateTime.parse('${m.s('month')}-01'),
            ),
        ],
        empty: '',
        inset: false,
      ),
    ];
  },
  pdf: (v) {
    SalesTable table(String title, List<J> rows) => SalesTable(
      title,
      const [
        SalesColumn('Date', flex: 2),
        SalesColumn('Name', flex: 4),
        SalesColumn('Designation', flex: 3),
        SalesColumn('Department', flex: 3),
        SalesColumn('Site', flex: 3),
      ],
      [
        for (final p in rows)
          [
            dayText(p.s('date'), 'd MMM yyyy'),
            hrName(p.s('name')),
            hrName(p.s('designation')),
            hrName(p.s('department')),
            hrName(p.s('site_name')),
          ],
      ],
    );
    final d = v.body.j('data');
    return (
      facts: [('Joined', '${d.l('joined').length}'), ('Left', '${d.l('left').length}')],
      tables: [table('Joined', d.l('joined')), table('Left', d.l('left'))],
      note: null,
    );
  },
);

/// Leave taken in the month and leave still left.
Widget hrLeavesPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'leaves',
  title: 'Leave',
  children: (v) {
    final s = v.summary, left = s.j('left');
    return [
      SalesFigure.of(
        v.accent,
        label: 'Leave taken',
        value: '${hrDays(s.n('days'))} days',
        note: s.l('kinds').isEmpty
            ? 'Nobody took leave'
            : [
                for (final k in s.l('kinds').take(3))
                  '${hrDays(k.n('days'))} ${k.s('name')?.toLowerCase().replaceAll(' leave', '')}',
              ].join(' · '),
      ),
      const Heading('Still left, all people together'),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.sun_max_fill, 'Casual days', hrDays(left.n('casual'))),
        (CupertinoIcons.bandage_fill, 'Sick days', hrDays(left.n('sick'))),
        (CupertinoIcons.airplane, 'Annual days', hrDays(left.n('annual'))),
        (CupertinoIcons.person_3_fill, 'People with leave', '${v.body.l('balances').length}'),
      ]),
      const Heading('Who was on leave'),
      SalesList([
        for (final r in v.body.l('data'))
          AppTile(
            leading: SalesDayBadge(r.s('date') ?? '', v.accent),
            title: hrName(r.s('name')),
            titleLines: 1,
            note: r.s('leave'),
            value: r.n('days') == .5 ? 'Half day' : '${hrDays(r.n('days'))} day',
            onTap: () => pushHr(hrPersonPage(scope, r.s('code') ?? '')),
          ),
      ], empty: 'Nobody took leave in this month.'),
      const HrSearchPlace(),
      const Heading('Leave left of each person'),
      SalesList([
        for (final p in v.found(v.body.l('balances')))
          HrPersonTile(
            p,
            note: 'Casual ${hrDays(p.n('casual'))} · sick ${hrDays(p.n('sick'))} · annual ${hrDays(p.n('annual'))}',
            value: hrDays(p.n('total')),
            valueNote: 'days',
            onTap: () => pushHr(hrPersonPage(scope, p.s('code') ?? '')),
          ),
      ], empty: 'Nobody found.'),
    ];
  },
  pdf: (v) => (
    facts: [
      ('Leave taken', '${hrDays(v.summary.n('days'))} days'),
      ('Casual left', hrDays(v.summary.j('left').n('casual'))),
      ('Sick left', hrDays(v.summary.j('left').n('sick'))),
      ('Annual left', hrDays(v.summary.j('left').n('annual'))),
    ],
    tables: [
      SalesTable(
        'Leave taken',
        const [
          SalesColumn('Date'),
          SalesColumn('Name', flex: 4),
          SalesColumn('Leave', flex: 3),
          SalesColumn('Days', right: true),
        ],
        [
          for (final r in v.body.l('data'))
            [dayText(r.s('date'), 'd MMM yyyy'), hrName(r.s('name')), r.s('leave') ?? '', hrDays(r.n('days'))],
        ],
      ),
      SalesTable(
        'Leave left',
        const [
          SalesColumn('Name', flex: 4),
          SalesColumn('Department', flex: 3),
          SalesColumn('Casual', right: true),
          SalesColumn('Sick', right: true),
          SalesColumn('Annual', right: true),
        ],
        [
          for (final p in v.body.l('balances'))
            [
              hrName(p.s('name')),
              hrName(p.s('department')),
              for (final k in ['casual', 'sick', 'annual']) hrDays(p.n(k)),
            ],
        ],
      ),
    ],
    note: null,
  ),
);

const _records = {
  'advances': ('Advances', 'Still to take back', 'No advances in the ERP.'),
  'increments': ('Increments', 'Added to salaries', 'No increments in the ERP.'),
  'settlements': ('Final settlements', 'Paid to people who left', 'No settlements in the ERP.'),
  'chargesheets': ('Charge sheets', 'Charge sheets', 'No charge sheets in the ERP.'),
  'encashments': ('Leave encashment', 'Paid for leave', 'No leave encashment in the ERP.'),
};

/// One of the ERP's lists about people, all months, newest first.
Widget hrRecordsPage(HrScope scope, String kind) {
  final (title, label, empty) = _records[kind]!;
  final money = kind != 'chargesheets', advances = kind == 'advances';
  return HrPage(
    scope: scope,
    report: 'records',
    title: title,
    query: {'kind': kind},
    byMonth: false,
    children: (v) {
      final s = v.summary;
      final rows = [
        for (final r in v.body.l('data'))
          if (v.search.isEmpty || '${r.j('person').s('name')} ${r.s('title')}'.toLowerCase().contains(v.search)) r,
      ];
      return [
        SalesFigure.of(
          v.accent,
          label: label,
          value: money ? hrPkr(s.n(advances ? 'open' : 'amount')) : '${s.i('count')}',
          note: '${salesCount(s.i('count'), 'record')} · ${hrPeople(s.i('people'))}',
        ),
        if (advances)
          SalesBoxes.of(v.accent, [
            (CupertinoIcons.arrow_up_circle_fill, 'Given', hrMoney(s.n('amount'))),
            (CupertinoIcons.arrow_down_circle_fill, 'Taken back', hrMoney((s.n('amount') ?? 0) - (s.n('open') ?? 0))),
          ]),
        const HrSearchPlace(),
        const Heading('Newest first'),
        SalesList([
          for (final r in rows)
            AppTile(
              leading: r.has('date')
                  ? SalesDayBadge(r.s('date')!, v.accent)
                  : TileIcon(CupertinoIcons.doc, color: v.accent),
              title: hrName(r.j('person').s('name')),
              titleLines: 1,
              note: [r.s('title') ?? '', if (r.has('note')) r.s('note')!].join(' · '),
              value: r.has('amount') ? hrMoney(r.n('amount')) : null,
              valueNote: (r.n('open') ?? 0) > 0 ? '${hrMoney(r.n('open'))} open' : r.s('state')?.toLowerCase(),
              onTap: () => pushHr(hrPersonPage(scope, r.j('person').s('code') ?? '')),
            ),
        ], empty: v.search.isEmpty ? empty : 'Nothing found.'),
      ];
    },
    pdf: (v) => (
      facts: [
        ('Records', '${v.summary.i('count')}'),
        ('People', '${v.summary.i('people')}'),
        if (money) ('Amount', hrPkr(v.summary.n('amount'))),
        if (advances) ('Still to take back', hrPkr(v.summary.n('open'))),
      ],
      tables: [
        SalesTable(
          title,
          [
            const SalesColumn('Date'),
            const SalesColumn('Name', flex: 4),
            const SalesColumn('What', flex: 5),
            if (money) const SalesColumn('Amount', right: true),
            if (advances) const SalesColumn('Open', right: true),
          ],
          [
            for (final r in v.body.l('data'))
              [
                r.has('date') ? dayText(r.s('date'), 'd MMM yyyy') : '',
                hrName(r.j('person').s('name')),
                [r.s('title') ?? '', if (r.has('note')) r.s('note')!].join(' · '),
                if (money) hrMoney(r.n('amount')),
                if (advances) hrMoney(r.n('open')),
              ],
          ],
        ),
      ],
      note: null,
    ),
  );
}
