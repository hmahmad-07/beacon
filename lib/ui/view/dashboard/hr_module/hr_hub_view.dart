import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_frame.dart';
import 'hr_attendance_view.dart';
import 'hr_lists.dart';
import 'hr_page.dart';
import 'hr_parts.dart';
import 'hr_salary_view.dart';

/// First page of HR: how many work here, who is at work, the last salary,
/// and where to look further.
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
    report: 'overview',
    title: 'HR',
    onBody: (body) =>
        _scope.sites = [for (final s in body.j('data').l('sites')) (s.s('site') ?? '', s.s('name') ?? '')],
    children: _children,
  );

  List<Widget> _children(HrView v) {
    final d = v.body.j('data'), today = d.j('today'), salary = d.j('salary'), types = d.l('job_types');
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
      SalesList([
        AppTile(
          leading: TileIcon(CupertinoIcons.person_crop_circle_badge_checkmark, color: v.accent),
          title: 'Who is at work today',
          note: [
            for (final (n, word) in [
              (today.i('late'), 'late'),
              (today.i('leave') + today.i('rest') + today.i('holiday'), 'on leave or rest'),
              (today.i('absent'), 'absent'),
              (today.i('unmarked'), 'not in yet'),
            ])
              if (n > 0) '$n $word',
          ].join(' · '),
          onTap: () => pushHr(hrDayPage(_scope, pkToday())),
        ),
      ], empty: ''),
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
