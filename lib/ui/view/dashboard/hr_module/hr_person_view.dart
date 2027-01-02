import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../components/site_design.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../sales/sales_ui.dart';
import 'hr_page.dart';
import 'hr_parts.dart';
import '../../../../core/network/api_paths.dart';

/// One person: salary, attendance of the month, leave and record.
Widget hrPersonPage(HrScope scope, String code) => HrPage(
  scope: scope,
  report: Report.person,
  title: 'Person',
  bySite: false,
  query: {'code': code},
  children: (v) {
    final d = v.body.j('data'), p = d.j('person');
    final att = d.j('attendance'), t = att.j('totals');
    final month = dayText('${scope.monthKey}-01', 'MMMM');
    final slips = d.l('salaries');
    final slip = _slipOf(d, scope);
    final leaves = d.j('leaves');
    final fixed = d.l('allowances');
    return [
      ParcCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTile(
              leading: SiteAvatar(name: p.s('name') ?? '?', imageUrl: p.s('photo'), size: 14.1.r),
              title: hrName(p.s('name')),
              note: hrJob(p),
            ),
            ChipWrap([
              p.b('active')
                  ? const InfoChip(CupertinoIcons.checkmark_circle_fill, 'Works here', tone: 'ok')
                  : InfoChip(
                      CupertinoIcons.person_badge_minus,
                      p.has('left_on') ? 'Left ${dayText(p.s('left_on'), 'd MMM yyyy')}' : 'Not active',
                      tone: 'bad',
                    ),
              InfoChip(CupertinoIcons.briefcase_fill, p.s('job_type') ?? ''),
              if (p.has('site')) InfoChip(CupertinoIcons.building_2_fill, scope.nameOf(p.s('site')!)),
            ]),
          ],
        ),
      ),
      if (slip != null) ...[
        SalesFigure.of(
          v.accent,
          label: 'Salary of ${dayText('${slip.s('month')}-01', 'MMMM yyyy')}',
          value: hrPkr(slip.n('payable')),
          note: 'For ${hrDays(slip.n('days'))} days',
        ),
        ...hrDoubleNotes(slip.l('double'), one: true),
        const Heading('How the salary adds up'),
        HrSlip(slip),
        ...hrOutsideNote(slip),
      ],
      Heading('Attendance in $month'),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.checkmark_circle_fill, 'Days at work', '${t.i('came')}'),
        (CupertinoIcons.clock_fill, 'Times late', '${t.i('late')}'),
        (CupertinoIcons.xmark_circle_fill, 'Days absent', '${t.i('absent')}'),
        (CupertinoIcons.airplane, 'Days on leave', '${t.i('leave')}'),
      ]),
      if (att.l('days').isNotEmpty) ...[
        Heading('Daily attendance', onMore: () => pushHr(hrPersonDaysPage(scope, code))),
        SalesList([for (final x in att.l('days').take(5)) _dayTile(v, x)], empty: ''),
      ],
      if (slips.length > 1) ...[
        const Heading('Salary month by month'),
        SalesList(
          [
            for (final x in slips)
              AppTile(
                title: dayText('${x.s('month')}-01', 'MMMM yyyy'),
                note:
                    'Basic ${hrMoney(x.n('basic'))} · allowances ${hrMoney(x.n('allowances'))} · deductions ${hrMoney(x.n('deductions'))}',
                value: hrMoney(x.n('payable')),
                onTap: () => scope.month = DateTime.parse('${x.s('month')}-01'),
              ),
          ],
          empty: '',
          inset: false,
        ),
      ],
      if (!leaves.isEmpty) ...[
        const Heading('Leave still left'),
        SalesList(
          [
            for (final (label, key) in const [
              ('Casual leave', 'casual'),
              ('Sick leave', 'sick'),
              ('Annual leave', 'annual'),
            ])
              AppTile(title: label, value: '${hrDays(leaves.n(key))} days', quiet: true),
          ],
          empty: '',
          inset: false,
        ),
      ],
      const Heading('Record'),
      SalesList(
        [
          for (final (label, value) in [
            ('Employee code', p.s('code')),
            ('Mobile', p.s('mobile')),
            ('Date of birth', p.has('born') ? dayText(p.s('born'), 'd MMM yyyy') : null),
            if (hrAge(p.s('born')) case final age?) ('Age', '$age years'),
            ('Joined', p.has('joined') ? dayText(p.s('joined'), 'd MMM yyyy') : null),
            ('Shift', _shift(p.s('shift'))),
            (
              p.s('job_type') == 'Daily wages' ? 'Rate a day' : 'Basic salary a month',
              (p.n('basic') ?? 0) == 0 ? null : hrMoney(p.n('basic')),
            ),
            for (final a in fixed) (a.s('name') ?? '', hrMoney(a.n('amount'))),
          ])
            if (value != null) AppTile(title: label, value: value, quiet: true),
        ],
        empty: '',
        inset: false,
      ),
      for (final (kind, heading) in const [
        ('advances', 'Advances and loans'),
        ('increments', 'Increments'),
        ('encashments', 'Leave encashment'),
        ('chargesheets', 'Charge sheets'),
        ('settlements', 'Final settlement'),
      ])
        if ([
              for (final r in d.l('records'))
                if (r.s('kind') == kind) r,
            ]
            case final rows when rows.isNotEmpty) ...[
          Heading(heading),
          SalesList([
            for (final r in rows)
              AppTile(
                leading: r.has('date') ? SalesDayBadge(r.s('date')!, v.accent) : null,
                title: hrRecordTitle(kind, r),
                note: [
                  if (r.has('date')) dayText(r.s('date'), 'd MMM yyyy'),
                  if (r.has('note')) r.s('note')!,
                ].join(' · '),
                value: r.has('amount') ? hrMoney(r.n('amount')) : null,
                valueNote: hrRecordState(kind, r),
              ),
          ], empty: ''),
        ],
    ];
  },
  pdf: (v) {
    final d = v.body.j('data'), t = d.j('attendance').j('totals'), slip = _slipOf(d, scope);
    return (
      facts: [
        ('Name', hrName(d.j('person').s('name'))),
        ('Days at work', '${t.i('came')}'),
        ('Days absent', '${t.i('absent')}'),
        if (slip != null) ('Salary ${salesMonthKeyLabel(slip.s('month') ?? '')}', hrPkr(slip.n('payable'))),
      ],
      tables: [
        if (slip != null)
          SalesTable(
            'Salary of ${dayText('${slip.s('month')}-01', 'MMMM yyyy')}',
            const [SalesColumn('Part', flex: 6), SalesColumn('Amount', flex: 3, right: true)],
            [
              for (final p in slip.l('parts')) [p.s('name') ?? '', hrMoney(p.n('amount'))],
            ],
            total: ['To pay', hrMoney(slip.n('payable'))],
          ),
        _daysTable(scope, d.j('attendance').l('days')),
      ],
      note: null,
    );
  },
);

Widget _dayTile(HrView v, J x) => AppTile(
  leading: SalesDayBadge(x.s('date') ?? '', v.accent),
  title: x.s('date') == isoDay(pkToday()) ? 'Today' : salesWeekday(x.s('date') ?? ''),
  titleLines: 1,
  note: hrDayTimes(x) ?? x.s('leave'),
  trailing: ToneTag(hrKind(x.s('kind'), today: x.s('date') == isoDay(pkToday())).$1, tone: hrKind(x.s('kind')).$2),
  below: hrVisits(v.scope, x, date: x.s('date')),
);

/// Every day of one person in a month: first time in, last time out, the
/// hours, and every time in and out in between.
Widget hrPersonDaysPage(HrScope scope, String code) => HrPage(
  scope: scope,
  report: Report.person,
  title: 'Daily attendance',
  bySite: false,
  query: {'code': code},
  children: (v) {
    final d = v.body.j('data'), p = d.j('person'), att = d.j('attendance');
    final t = att.j('totals'), days = att.l('days');
    return [
      SalesFigure.of(
        v.accent,
        label: hrName(p.s('name')),
        value: '${t.i('came')} ${t.i('came') == 1 ? 'day' : 'days'}',
        note: [
          'at work',
          ?hrHours(_hoursOf(days)),
          if (t.i('late') > 0) '${t.i('late')} late',
          if (t.i('absent') > 0) '${t.i('absent')} absent',
        ].join(' · '),
      ),
      if (hrPlacesOf(scope, days) case final places when places.length > 1) ...[
        const Heading('Where', note: 'Days at each site'),
        SalesList([
          for (final (name, n) in places)
            AppTile(
              leading: TileIcon(CupertinoIcons.placemark_fill, color: v.accent),
              title: name,
              titleLines: 1,
              value: '$n',
              valueNote: n == 1 ? 'day' : 'days',
            ),
        ], empty: ''),
      ],
      const Heading('Every day'),
      SalesList([for (final x in days) _dayTile(v, x)], empty: 'No attendance in this month.'),
    ];
  },
  pdf: (v) {
    final d = v.body.j('data'), t = d.j('attendance').j('totals'), days = d.j('attendance').l('days');
    return (
      facts: [
        ('Name', hrName(d.j('person').s('name'))),
        ('Days at work', '${t.i('came')}'),
        ('Hours', hrHours(_hoursOf(days)) ?? '–'),
        ('Days absent', '${t.i('absent')}'),
      ],
      tables: [_daysTable(scope, days)],
      note: null,
    );
  },
);

double _hoursOf(List<J> days) => days.fold(0, (s, x) => s + (x.s('in') == null ? 0 : x.n('hours') ?? 0));

/// Every day with every time in and out; a day has a line for each.
SalesTable _daysTable(HrScope scope, List<J> days) => SalesTable(
  'Attendance',
  const [
    SalesColumn('Day', flex: 4),
    SalesColumn('What', flex: 2.6),
    SalesColumn('Place', flex: 3.4),
    SalesColumn('In', flex: 1.8, right: true),
    SalesColumn('Out', flex: 1.8, right: true),
    SalesColumn('Hours', flex: 2.2, right: true),
  ],
  [
    for (final x in days.reversed)
      for (final (i, visit) in (x.l('visits').isEmpty ? [x] : x.l('visits')).indexed)
        [
          i > 0 ? '' : '${salesDayKeyFull(x.s('date') ?? '')}, ${salesWeekday(x.s('date') ?? '')}',
          i > 0
              ? ''
              : x.s('kind') == 'leave'
              ? x.s('leave') ?? 'On leave'
              : hrKind(x.s('kind')).$1,
          hrPlace(scope, visit),
          salesClock(visit.s('in')) ?? '',
          salesClock(visit.s('out')) ?? '',
          visit.s('in') == null ? '' : hrHours(visit.n('hours')) ?? '',
        ],
  ],
);

/// The month's salary, or the last one before it.
J? _slipOf(J data, HrScope scope) =>
    data.l('salaries').where((s) => (s.s('month') ?? '').compareTo(scope.monthKey) <= 0).firstOrNull;

/// "09:00 - 17:00" becomes "9:00 AM – 5:00 PM".
String? _shift(String? shift) {
  final times = shift?.split(' - ');
  return times == null || times.length != 2 ? shift : '${salesClock(times[0])} – ${salesClock(times[1])}';
}
