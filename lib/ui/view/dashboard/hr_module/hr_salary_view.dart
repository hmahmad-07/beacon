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

/// The salary of a month: basic + allowances – deductions = to pay.
Widget hrSalaryPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'salary',
  title: 'Salary',
  children: (v) {
    final s = v.summary, people = v.body.l('data');
    if (people.isEmpty) return _noSheet(v);
    return [
      SalesFigure.of(
        v.accent,
        label: 'Total to pay',
        value: hrPkr(s.n('payable')),
        note: '${hrPeople(s.i('people'))} · ${salesCount(v.body.l('sheets').length, 'salary sheet')}',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.money_dollar_circle_fill, 'Basic salary', hrMoney(s.n('basic'))),
        (CupertinoIcons.plus_circle_fill, 'Allowances', hrMoney(s.n('allowances'))),
        (CupertinoIcons.minus_circle_fill, 'Deductions', hrMoney(s.n('deductions'))),
        (
          CupertinoIcons.person_fill,
          'Average a person',
          hrMoney(s.i('people') == 0 ? 0 : (s.n('payable') ?? 0) / s.i('people')),
        ),
      ]),
      ...hrDoubleNotes(v.body.l('double_sheets')),
      const Heading('How it adds up'),
      HrSlip(s),
      ...hrOutsideNote(s),
      const Heading('Month by month'),
      SalesChartCard.of(v.accent, [
        for (final m in v.body.l('months'))
          SalesBar(
            label: salesMonthKeyLabel(m.s('month') ?? ''),
            value: (m.n('payable') ?? 0).toDouble(),
            highlight: m.s('month') == v.body.s('month'),
          ),
      ]),
      const Heading('Departments'),
      SalesList(hrShares(v.accent, s.l('departments'), money: true), empty: ''),
      if (scope.site == null) ...[
        const Heading('Sites'),
        SalesList(hrShares(v.accent, s.l('sites'), money: true), empty: ''),
      ],
      const Heading('Salary sheets'),
      SalesList([
        for (final x in v.body.l('sheets'))
          AppTile(
            leading: SalesDayBadge(x.s('date') ?? '', v.accent),
            title: x.s('type') ?? '',
            note: 'Sheet ${x.s('sheet')} · ${hrPeople(x.i('people'))}',
            value: hrMoney(x.n('payable')),
          ),
      ], empty: ''),
      const HrSearchPlace(),
      const Heading('Everybody'),
      SalesList([
        for (final p in v.found(people))
          HrPersonTile(
            p,
            note: '${hrDays(p.n('days'))} days · ${hrName(p.s('department'))}',
            value: hrMoney(p.n('payable')),
            onTap: () => pushHr(hrPersonPage(scope, p.s('code') ?? '')),
          ),
      ], empty: 'Nobody found.'),
    ];
  },
  pdf: (v) => (
    facts: [
      ('Basic salary', hrMoney(v.summary.n('basic'))),
      ('Allowances', hrMoney(v.summary.n('allowances'))),
      ('Deductions', hrMoney(v.summary.n('deductions'))),
      ('Total to pay', hrPkr(v.summary.n('payable'))),
    ],
    tables: [
      SalesTable(
        'How it adds up',
        const [SalesColumn('Part', flex: 6), SalesColumn('Amount', flex: 3, right: true)],
        [
          for (final p in v.summary.l('parts')) [p.s('name') ?? '', hrMoney(p.n('amount'))],
        ],
        total: ['To pay', hrMoney(v.summary.n('payable'))],
      ),
      SalesTable(
        'Departments',
        const [
          SalesColumn('Department', flex: 5),
          SalesColumn('People', right: true),
          SalesColumn('To pay', flex: 3, right: true),
        ],
        [
          for (final d in v.summary.l('departments')) [hrName(d.s('name')), '${d.i('count')}', hrMoney(d.n('amount'))],
        ],
      ),
      SalesTable(
        'Everybody',
        const [
          SalesColumn('Name', flex: 4),
          SalesColumn('Department', flex: 3),
          SalesColumn('Days', flex: 1.3, right: true),
          SalesColumn('Basic', right: true),
          SalesColumn('Allowances', right: true),
          SalesColumn('Deductions', right: true),
          SalesColumn('To pay', flex: 2.2, right: true),
        ],
        [
          for (final p in v.body.l('data'))
            [
              hrName(p.s('name')),
              hrName(p.s('department')),
              hrDays(p.n('days')),
              for (final k in ['basic', 'allowances', 'deductions', 'payable']) hrMoney(p.n(k)),
            ],
        ],
        total: [
          'Total',
          '',
          '',
          for (final k in ['basic', 'allowances', 'deductions', 'payable']) hrMoney(v.summary.n(k)),
        ],
      ),
    ],
    note: v.body.l('double_sheets').isEmpty
        ? null
        : 'Two salary sheets of the same date have the same people. Both are counted, as in the ERP.',
  ),
);

List<Widget> _noSheet(HrView v) {
  final last = DateTime.tryParse('${v.body.s('last_month')}-01');
  return [
    SalesList([
      AppTile(
        leading: TileIcon(CupertinoIcons.doc_text, color: v.accent),
        title: 'No salary sheet for ${dayText('${v.scope.monthKey}-01', 'MMMM yyyy')}',
        note: 'The ERP has not made it yet.',
      ),
      if (last != null && isoMonth(last) != v.scope.monthKey)
        AppTile(
          leading: TileIcon(CupertinoIcons.arrow_left, color: v.accent),
          title: 'Show ${dayText(isoDay(last), 'MMMM yyyy')}',
          onTap: () => v.scope.month = last,
        ),
    ], empty: ''),
  ];
}
