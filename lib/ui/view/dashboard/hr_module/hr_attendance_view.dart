import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../sales/sales_ui.dart';
import 'hr_page.dart';
import 'hr_parts.dart';
import 'hr_person_view.dart';
import '../../../../core/network/api_paths.dart';

/// Every site (or what HR wrote, "Market visit") with the people who had a time there. Who was at
/// three sites in a day is at all three.
List<Widget> _places(HrView v, {DateTime? day}) => [
  if (v.body.l('places').isNotEmpty) ...[
    const Heading('Where people were', note: 'One person can be at several sites in a day'),
    SalesList([
      for (final x in v.body.l('places'))
        AppTile(
          leading: TileIcon(CupertinoIcons.placemark_fill, color: v.accent),
          title: hrPlace(v.scope, x),
          titleLines: 1,
          note: [
            if (day == null)
              '${hrMoney(x.i('days'))} ${x.i('days') == 1 ? 'day' : 'days'} of work'
            else
              hrCheckIns(x.i('times')),
            if (x.i('visitors') > 0) '${x.i('visitors')} from other sites',
          ].join(' · '),
          value: '${x.i('people')}',
          valueNote: x.i('people') == 1 ? 'person' : 'people',
          onTap: () => pushHr(hrPlacePage(v.scope, x, day: day)),
        ),
    ], empty: ''),
  ],
];

SalesTable _placesTable(HrView v) => SalesTable(
  'Where people were',
  const [
    SalesColumn('Site', flex: 5),
    SalesColumn('People', flex: 2, right: true),
    SalesColumn('From other sites', flex: 3, right: true),
    SalesColumn('Days', flex: 2, right: true),
    SalesColumn('Check-ins', flex: 2, right: true),
  ],
  [
    for (final x in v.body.l('places'))
      [
        hrPlace(v.scope, x),
        for (final k in ['people', 'visitors', 'days', 'times']) '${x.i(k)}',
      ],
  ],
);

/// The people who were at one site, on one day or in a month, with their times there.
Widget hrPlacePage(HrScope scope, J place, {DateTime? day}) => HrPage(
  scope: scope,
  report: Report.attendance,
  title: hrPlace(scope, place),
  bySite: false,
  day: day,
  children: (v) {
    final now = v.body
        .l('places')
        .where((x) => x.s('site') == place.s('site') && (x.has('site') || x.s('name') == place.s('name')))
        .firstOrNull;
    if (now == null) return [SalesList(const [], empty: 'Nobody was here.')];
    String? home(J p) => now.has('site') && p.s('site') != now.s('site') && p.has('site')
        ? 'From ${scope.nameOf(p.s('site')!, p.s('site_name'))}'
        : null;
    return [
      SalesFigure.of(
        v.accent,
        label: 'People here',
        value: '${now.i('people')}',
        note: [
          hrCheckIns(now.i('times')),
          if (now.i('visitors') > 0) '${now.i('visitors')} from other sites',
        ].join(' · '),
      ),
      const HrSearchPlace(),
      Heading(day == null ? 'Most days first' : 'Who was here'),
      SalesList([
        for (final p in v.found(now.l('list')))
          HrPersonTile(
            p,
            note: [home(p) ?? hrJob(p), ?hrHours(p.n('hours'))].join(' · '),
            value: day == null ? '${p.i('days')}' : null,
            valueNote: day == null ? (p.i('days') == 1 ? 'day' : 'days') : null,
            below: day == null ? null : hrVisitLines(scope, p.l('visits'), date: isoDay(v.day!)),
            onTap: () => pushHr(hrPersonDaysPage(day == null ? scope : scope.at(v.day!), p.s('code') ?? '')),
          ),
      ], empty: 'Nobody found.'),
    ];
  },
);

/// A month of attendance, day by day.
Widget hrAttendancePage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.attendance,
  title: 'Attendance',
  children: (v) {
    final s = v.summary, days = v.body.l('data');
    final absent = [
      for (final p in v.body.l('people'))
        if (p.i('absent') > 0) p,
    ]..sort((a, b) => b.i('absent').compareTo(a.i('absent')));
    final today = isoDay(pkToday());
    return [
      SalesFigure.of(
        v.accent,
        label: 'Came to work',
        value: s.has('rate') ? '${hrDays(s.n('rate'))}%' : '–',
        note: '${hrMoney(s.i('came'))} of ${hrMoney(s.i('due'))} working days, all people together',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.clock_fill, 'Times late', hrMoney(s.i('late'))),
        (CupertinoIcons.hourglass, 'Half days', hrMoney(s.i('half'))),
        (CupertinoIcons.xmark_circle_fill, 'Days absent', hrMoney(s.i('absent'))),
        (CupertinoIcons.airplane, 'Days on leave', hrMoney(s.i('leave'))),
      ]),
      if (days.length > 1) ...[
        const Heading('People at work, day by day'),
        SalesChartCard.of(v.accent, [
          for (final d in days.reversed)
            SalesBar(
              label: salesDayKeyLabel(d.s('date') ?? ''),
              value: d.i('came').toDouble(),
              highlight: d.s('date') == today,
            ),
        ]),
      ],
      ..._places(v),
      if (absent.isNotEmpty) ...[
        Heading('Most absent', onMore: () => pushHr(_eachPersonPage(scope))),
        SalesList([for (final p in absent.take(3)) _monthTile(scope, p)], empty: ''),
      ],
      const Heading('Every day'),
      SalesList([
        for (final d in days)
          AppTile(
            leading: SalesDayBadge(d.s('date') ?? '', v.accent),
            title: d.s('date') == today ? 'Today' : salesWeekday(d.s('date') ?? ''),
            titleLines: 1,
            note: _dayNote(d),
            value: '${d.i('came')}',
            valueNote: 'at work',
            onTap: () => pushHr(hrDayPage(scope, DateTime.parse(d.s('date')!))),
          ),
      ], empty: 'No attendance in this month.'),
    ];
  },
  pdf: (v) => (
    facts: [
      ('Came to work', v.summary.has('rate') ? '${hrDays(v.summary.n('rate'))}%' : '–'),
      ('Times late', '${v.summary.i('late')}'),
      ('Days absent', '${v.summary.i('absent')}'),
      ('Days on leave', '${v.summary.i('leave')}'),
    ],
    tables: [
      SalesTable(
        'Every person',
        const [
          SalesColumn('Name', flex: 4),
          SalesColumn('Department', flex: 3),
          SalesColumn('Came', flex: 1.4, right: true),
          SalesColumn('Late', flex: 1.4, right: true),
          SalesColumn('Half', flex: 1.4, right: true),
          SalesColumn('Leave', flex: 1.4, right: true),
          SalesColumn('Absent', flex: 1.6, right: true),
        ],
        [
          for (final p in v.body.l('people'))
            [
              hrName(p.s('name')),
              hrName(p.s('department')),
              for (final k in ['came', 'late', 'half', 'leave', 'absent']) '${p.i(k)}',
            ],
        ],
        total: [
          'Total',
          '',
          for (final k in ['came', 'late', 'half', 'leave', 'absent']) '${v.summary.i(k)}',
        ],
      ),
      if (v.body.l('places').isNotEmpty) _placesTable(v),
      SalesTable(
        'Day by day',
        const [
          SalesColumn('Day', flex: 4),
          SalesColumn('At work', right: true),
          SalesColumn('Late', right: true),
          SalesColumn('Leave', right: true),
          SalesColumn('Rest', right: true),
          SalesColumn('Absent', right: true),
        ],
        [
          for (final d in v.body.l('data').reversed)
            [
              '${salesDayKeyFull(d.s('date') ?? '')}, ${salesWeekday(d.s('date') ?? '')}',
              '${d.i('came')}',
              '${d.i('late')}',
              '${d.i('leave')}',
              '${d.i('rest') + d.i('holiday')}',
              '${d.i('absent')}',
            ],
        ],
      ),
    ],
    note: null,
  ),
);

/// "3 late · 2 absent · 5 on leave"
String _dayNote(J d) {
  final parts = [
    for (final (key, word) in const [
      ('late', 'late'),
      ('absent', 'absent'),
      ('leave', 'on leave'),
      ('holiday', 'on holiday'),
      ('rest', 'resting'),
      ('unmarked', 'no record'),
    ])
      if (d.i(key) > 0) '${d.i(key)} $word',
  ];
  return parts.isEmpty ? 'Everybody on time' : parts.join(' · ');
}

Widget _monthTile(HrScope scope, J p) => HrPersonTile(
  p,
  note: 'Came ${p.i('came')} · late ${p.i('late')} · leave ${p.i('leave')}',
  value: '${p.i('absent')}',
  valueNote: p.i('absent') == 1 ? 'day absent' : 'days absent',
  onTap: () => pushHr(hrPersonPage(scope, p.s('code') ?? '')),
);

/// Everybody's month, the most absent first.
Widget _eachPersonPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.attendance,
  title: 'Every person',
  children: (v) {
    final people = [...v.body.l('people')]..sort((a, b) => b.i('absent').compareTo(a.i('absent')));
    return [
      SalesFigure.of(
        v.accent,
        label: 'Days absent',
        value: hrMoney(v.summary.i('absent')),
        note: '${people.where((p) => p.i('absent') > 0).length} of ${hrPeople(people.length)} were absent',
      ),
      const HrSearchPlace(),
      const Heading('Most absent first'),
      SalesList([for (final p in v.found(people)) _monthTile(scope, p)], empty: 'Nobody found.'),
    ];
  },
);

/// One day with everybody: who came, who did not and why.
Widget hrDayPage(HrScope scope, DateTime day) => HrPage(
  scope: scope,
  report: Report.attendance,
  title: 'Attendance of a day',
  day: day,
  children: (v) {
    final s = v.summary, people = v.found(v.body.l('data'));
    final today = v.day == pkToday();
    List<J> of(Set<String> kinds) => [
      for (final p in people)
        if (kinds.contains(p.s('kind'))) p,
    ]..sort((a, b) => (b.s('in') ?? '').compareTo(a.s('in') ?? ''));
    final groups = [
      ('At work', of(hrCame)),
      ('Absent', of({'absent'})),
      (today ? 'Not in yet' : 'No record', of({'unmarked'})),
      ('On leave', of({'leave'})),
      ('Rest and holiday', of({'rest', 'holiday'})),
    ];
    return [
      SalesFigure.of(v.accent, label: 'At work', value: '${s.i('came')}', note: 'of ${hrPeople(s.i('people'))}'),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.clock_fill, 'Late', '${s.i('late')}'),
        (CupertinoIcons.xmark_circle_fill, 'Absent', '${s.i('absent')}'),
        (CupertinoIcons.airplane, 'On leave or rest', '${s.i('leave') + s.i('rest') + s.i('holiday')}'),
        (CupertinoIcons.question_circle_fill, today ? 'Not in yet' : 'No record', '${s.i('unmarked')}'),
      ]),
      const HrSearchPlace(),
      if (v.search.isEmpty) ..._places(v, day: v.day),
      for (final (name, rows) in groups)
        if (rows.isNotEmpty) ...[
          Heading('$name (${rows.length})'),
          SalesList([
            for (final p in rows)
              HrPersonTile(
                p,
                note: hrDayTimes(p) ?? p.s('leave') ?? hrJob(p),
                below: hrVisits(scope, p, date: isoDay(v.day!)),
                tone: hrKind(p.s('kind')).$2,
                valueNote: today && p.s('kind') == 'unmarked' ? 'Not in yet' : hrKind(p.s('kind'), today: today).$1,
                onTap: () => pushHr(hrPersonPage(scope.at(v.day!), p.s('code') ?? '')),
              ),
          ], empty: ''),
        ],
      if (people.isEmpty) SalesList(const [], empty: 'Nobody found.'),
    ];
  },
  pdf: (v) => (
    facts: [
      ('At work', '${v.summary.i('came')} of ${v.summary.i('people')}'),
      ('Late', '${v.summary.i('late')}'),
      ('Absent', '${v.summary.i('absent')}'),
      ('On leave or rest', '${v.summary.i('leave') + v.summary.i('rest') + v.summary.i('holiday')}'),
    ],
    tables: [
      if (v.body.l('places').isNotEmpty) _placesTable(v),
      SalesTable(
        'Everybody',
        const [
          SalesColumn('Name', flex: 4),
          SalesColumn('Department', flex: 3),
          SalesColumn('Day', flex: 2.4),
          SalesColumn('Place', flex: 3),
          SalesColumn('In', flex: 1.8, right: true),
          SalesColumn('Out', flex: 1.8, right: true),
          SalesColumn('Hours', flex: 2.2, right: true),
        ],
        [
          for (final p in v.body.l('data'))
            for (final (i, x) in (p.l('visits').isEmpty ? [p] : p.l('visits')).indexed)
              [
                i > 0 ? '' : hrName(p.s('name')),
                i > 0 ? '' : hrName(p.s('department')),
                i > 0
                    ? ''
                    : p.s('kind') == 'leave'
                    ? p.s('leave') ?? 'On leave'
                    : hrKind(p.s('kind')).$1,
                p.l('visits').isEmpty ? '' : hrPlace(scope, x),
                salesClock(x.s('in')) ?? '',
                salesClock(x.s('out')) ?? '',
                hrHours(x.n('hours')) ?? '',
              ],
        ],
      ),
    ],
    note: null,
  ),
);
