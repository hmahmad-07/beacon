import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/charts.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_frame.dart';
import 'hr_attendance_view.dart';
import 'hr_lists.dart';
import 'hr_page.dart';
import 'hr_parts.dart';
import 'hr_salary_view.dart';
import '../../../../core/resources/resources.dart';
import '../../../../core/network/api_paths.dart';

/// First page of HR: how many work here, who is at work today and in the last
/// two weeks, where they work and what they are paid; below it, where to look
/// further.
class HrHubView extends StatefulWidget {
  const HrHubView({super.key, this.site});

  /// Starts with one site instead of all.
  final String? site;

  @override
  State<HrHubView> createState() => _HrHubViewState();
}

class _HrHubViewState extends State<HrHubView> {
  late final _scope = HrScope(site: widget.site);

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HrPage(
    scope: _scope,
    report: Report.overview,
    title: 'HR',
    onBody: (body) =>
        _scope.sites = [for (final s in body.j('data').l('sites')) (s.s('site') ?? '', s.s('name') ?? '')],
    children: _children,
  );

  List<Widget> _children(HrView v) {
    final d = v.body.j('data'), today = d.j('today'), salary = d.j('salary'), types = d.l('job_types');
    final days = d.l('days'), sites = d.l('sites'), salaries = d.l('salaries');
    final month = dayText('${_scope.monthKey}-01', 'MMM');
    final salaryMonth = DateTime.tryParse('${salary.s('month')}-01') ?? _scope.month;
    void openSalary() => pushHr(hrSalaryPage(_scope.at(salaryMonth)));
    Widget row(IconData icon, String title, String note, Widget Function() page) => AppTile(
      leading: TileIcon(icon, color: v.accent),
      title: title,
      note: note,
      onTap: () => pushHr(page()),
    );
    return [
      SalesFigure.of(
        v.accent,
        label: 'People working here',
        value: '${d.i('people')}',
        note: [
          for (final t in types.take(3)) '${t.i('count')} ${t.s('name')?.toLowerCase()}',
          if (types.length > 3) '${types.skip(3).fold(0, (n, t) => n + t.i('count'))} other',
        ].join(' · '),
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.checkmark_circle_fill, 'At work today', '${today.i('came')}'),
        (CupertinoIcons.moon_fill, 'Not at work today', '${today.i('people') - today.i('came')}'),
        (CupertinoIcons.person_badge_plus_fill, 'Joined in $month', '${d.i('joined')}'),
        (CupertinoIcons.person_badge_minus_fill, 'Left in $month', '${d.i('left')}'),
      ]),
      Heading('Today', onMore: () => pushHr(hrDayPage(_scope, pkToday()))),
      ParcCard(
        onTap: () => pushHr(hrDayPage(_scope, pkToday())),
        child: RingChart(
          center: '${today.i('came')}',
          note: 'at work',
          shares: false,
          parts: [
            for (final (name, n, color) in [
              ('On time', today.i('came') - today.i('late'), AppColor.teal),
              ('Late', today.i('late'), AppColor.gold),
              ('On leave or rest', today.i('leave') + today.i('rest') + today.i('holiday'), AppColor.paani),
              ('Absent', today.i('absent'), AppColor.bad),
              ('Not in yet', today.i('unmarked'), AppColor.rest),
            ])
              if (n > 0) (name: name, value: n.toDouble(), text: '$n', color: color),
          ],
        ),
      ),
      if (days.length > 1) ...[
        Heading('People at work', note: 'Last 14 days', onMore: () => pushHr(hrAttendancePage(_scope))),
        ParcCard(
          child: BarChart(
            color: v.accent,
            text: (n) => hrPeople(n.round()),
            bars: [
              for (final x in days)
                ChartBar(
                  dayText(x.s('date'), 'd'),
                  x.i('came').toDouble(),
                  full: dayText(x.s('date'), 'EEEE, d MMMM'),
                  highlight: x.s('date') == isoDay(pkToday()),
                ),
            ],
          ),
        ),
      ],
      if (_scope.site == null && sites.length > 1) ...[
        const Heading('Where people work'),
        ParcCard(
          child: RingChart(
            center: '${d.i('people')}',
            note: 'people',
            shares: false,
            parts: ringParts([
              for (final x in sites) (_scope.nameOf(x.s('site') ?? '', x.s('name')), x.i('people').toDouble()),
            ], (n) => '${n.round()}'),
          ),
        ),
      ],
      if (salaries.where((x) => x.i('payable') > 0).length > 1) ...[
        Heading('Salaries', note: 'Last 6 months', onMore: openSalary),
        ParcCard(
          child: BarChart(
            color: v.accent,
            text: hrPkr,
            bars: [
              for (final x in salaries)
                ChartBar(
                  dayText('${x.s('month')}-01', 'MMM'),
                  (x.n('payable') ?? 0).toDouble(),
                  full: dayText('${x.s('month')}-01', 'MMMM yyyy'),
                  highlight: x.s('month') == salary.s('month'),
                ),
            ],
          ),
        ),
      ],
      if (!salary.isEmpty) ...[
        Heading('Salary of ${dayText(isoDay(salaryMonth), 'MMMM yyyy')}', onMore: openSalary),
        SalesList([
          for (final (icon, label, key) in const [
            (CupertinoIcons.money_dollar_circle_fill, 'Basic salary', 'basic'),
            (CupertinoIcons.plus_circle_fill, 'Allowances', 'allowances'),
            (CupertinoIcons.minus_circle_fill, 'Deductions', 'deductions'),
          ])
            AppTile(
              leading: TileIcon(icon, color: v.accent),
              title: label,
              value: '${key == 'deductions' ? '– ' : ''}${hrMoney(salary.n(key))}',
            ),
          AppTile(
            leading: TileIcon(CupertinoIcons.equal_circle_fill, color: v.accent),
            title: 'Total to pay',
            note: hrPeople(salary.i('people')),
            value: hrPkr(salary.n('payable')),
            onTap: openSalary,
          ),
        ], empty: ''),
      ],
      const Heading('HR'),
      SalesBlock(
        MenuGrid(accent: v.accent, [
          MenuTile(CupertinoIcons.calendar, 'Attendance', 'Every day and who came', () => hrAttendancePage(_scope)),
          MenuTile(
            CupertinoIcons.money_dollar_circle_fill,
            'Salary',
            'Basic, allowances, total',
            () => hrSalaryPage(_scope.at(salaryMonth)),
          ),
          MenuTile(CupertinoIcons.person_3_fill, 'People', 'Everybody who works here', () => hrPeoplePage(_scope)),
          MenuTile(
            CupertinoIcons.arrow_right_arrow_left,
            'Joined and left',
            'New people and leavers',
            () => hrMovesPage(_scope),
          ),
          MenuTile(CupertinoIcons.airplane, 'Leave', 'Taken and still left', () => hrLeavesPage(_scope)),
          MenuTile(
            CupertinoIcons.creditcard_fill,
            'Advances',
            'Advances and loans',
            () => hrRecordsPage(_scope, 'advances'),
          ),
        ]),
      ),
      const Heading('Records'),
      SalesList([
        row(
          CupertinoIcons.arrow_up_circle_fill,
          'Increments',
          'Salary raises and promotions',
          () => hrRecordsPage(_scope, 'increments'),
        ),
        row(
          CupertinoIcons.doc_checkmark_fill,
          'Final settlements',
          'Paid to people who left',
          () => hrRecordsPage(_scope, 'settlements'),
        ),
        row(
          CupertinoIcons.exclamationmark_triangle_fill,
          'Charge sheets',
          'Warnings given to people',
          () => hrRecordsPage(_scope, 'chargesheets'),
        ),
        row(
          CupertinoIcons.briefcase_fill,
          'Leave encashment',
          'Leave that was paid out',
          () => hrRecordsPage(_scope, 'encashments'),
        ),
      ], empty: ''),
    ];
  }
}
