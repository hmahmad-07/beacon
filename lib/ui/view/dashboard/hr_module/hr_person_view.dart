import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/widgets.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../sales/sales_ui.dart';
import 'hr_page.dart';
import 'hr_parts.dart';

/// One person: salary, attendance of the month, leave and record.
Widget hrPersonPage(HrScope scope, String code) => HrPage(
  scope: scope,
  report: 'person',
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
        ...hrDoubleNotes(slip.l('double')),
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
      ParcCard(
        child: FoldTile(
          icon: CupertinoIcons.calendar,
          title: 'Every day of $month',
          child: TileGroup([
            for (final x in att.l('days'))
              AppTile(
                leading: SalesDayBadge(x.s('date') ?? '', v.accent),
                title: salesWeekday(x.s('date') ?? ''),
                note: hrTimes(x) ?? x.s('leave'),
                trailing: ToneTag(hrKind(x.s('kind')).$1, tone: hrKind(x.s('kind')).$2),
              ),
          ]),
        ),
      ),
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
            ('Date of birth', p.has('born') ? dayText(p.s('born'), 'd MMM yyyy') : 'Not in the ERP'),
            if (hrAge(p.s('born')) case final age?) ('Age', '$age years'),
            ('Joined', p.has('joined') ? dayText(p.s('joined'), 'd MMM yyyy') : 'Not in the ERP'),
            ('Shift', _shift(p.s('shift'))),
            (
              p.s('job_type') == 'Daily wages' ? 'Rate a day' : 'Basic salary a month',
              (p.n('basic') ?? 0) == 0 ? 'Not in the ERP' : hrMoney(p.n('basic')),
            ),
            for (final a in fixed) (a.s('name') ?? '', hrMoney(a.n('amount'))),
          ])
            if (value != null) AppTile(title: label, value: value, quiet: true),
        ],
        empty: '',
        inset: false,
      ),
      if (d.l('records').isNotEmpty) ...[
        const Heading('Also in the ERP'),
        SalesList([
          for (final r in d.l('records'))
            AppTile(
              leading: r.has('date') ? SalesDayBadge(r.s('date')!, v.accent) : null,
              title: _recordTitle(r),
              note: [
                if (r.has('date')) dayText(r.s('date'), 'd MMM yyyy'),
                if (r.has('note')) r.s('note')!,
              ].join(' · '),
              value: r.has('amount') ? hrMoney(r.n('amount')) : null,
              valueNote: r.s('state'),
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
        SalesTable(
          'Attendance',
          const [
            SalesColumn('Day', flex: 4),
            SalesColumn('What', flex: 3),
            SalesColumn('In', right: true),
            SalesColumn('Out', right: true),
          ],
          [
            for (final x in d.j('attendance').l('days').reversed)
              [
                '${salesDayKeyFull(x.s('date') ?? '')}, ${salesWeekday(x.s('date') ?? '')}',
                x.s('kind') == 'leave' ? x.s('leave') ?? 'On leave' : hrKind(x.s('kind')).$1,
                salesClock(x.s('in')) ?? '',
                salesClock(x.s('out')) ?? '',
              ],
          ],
        ),
      ],
      note: null,
    );
  },
);

/// The month's salary, or the last one before it.
J? _slipOf(J data, HrScope scope) =>
    data.l('salaries').where((s) => (s.s('month') ?? '').compareTo(scope.monthKey) <= 0).firstOrNull;

/// "09:00 - 17:00" becomes "9:00 AM – 5:00 PM".
String? _shift(String? shift) {
  final times = shift?.split(' - ');
  return times == null || times.length != 2 ? shift : '${salesClock(times[0])} – ${salesClock(times[1])}';
}

String _recordTitle(J r) => switch (r.s('kind')) {
  'advances' => 'Advance: ${r.s('title')?.toLowerCase()}',
  'increments' => 'Increment: ${r.s('title')?.toLowerCase()}',
  _ => r.s('title') ?? '',
};
