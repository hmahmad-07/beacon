import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../sales/sales_frame.dart';
import '../sales/sales_ui.dart';
import 'finance_accounts_view.dart';
import 'finance_parts.dart';

/// The kinds of cost by the first two digits of their accounts, in the order
/// of the statement.
const _costs = [
  ('08', 'Administrative expenses'),
  ('10', 'Selling and distribution'),
  ('11', 'Operating expenses'),
  ('09', 'Finance cost and donations'),
];

/// The lines of the statement: name, amount, and whether it is a sum.
List<(String, double, bool)> _statement(HrView v) {
  final s = v.summary, heads = v.body.j('data').l('costs');
  double kind(bool Function(String group) test) =>
      heads.fold(0, (sum, h) => test(h.s('group') ?? '') ? sum + (h.n('amount') ?? 0) : sum);
  final sales = (s.n('sales') ?? 0).toDouble(), other = (s.n('income') ?? 0) - sales;
  final goods = (s.n('cost_of_sales') ?? 0).toDouble();
  final known = {'07', for (final (group, _) in _costs) group};
  final rest = kind((g) => !known.contains(g));
  return [
    ('Sales', sales, false),
    ('Cost of sales', -goods, false),
    ('Gross profit', sales - goods, true),
    for (final (group, name) in _costs)
      if (kind((g) => g == group) != 0) (name, -kind((g) => g == group), false),
    if (rest != 0) ('Other costs', -rest, false),
    if (other != 0) ('Other income and donations', other.toDouble(), false),
    ('Net profit', (s.n('profit') ?? 0).toDouble(), true),
  ];
}

/// "July to November 2026", or the month.
String _span(HrView v, bool year) {
  final month = bookMonth(v.scope.monthKey), from = v.body.s('from') ?? '';
  return !year || from.startsWith(v.scope.monthKey) ? month : '${dayText(from, 'MMMM yyyy')} to $month';
}

/// The profit and loss statement of a month, or of the financial year up to
/// it.
Widget financeProfitPage(HrScope scope, {bool year = false}) => HrPage(
  scope: scope,
  report: 'profit',
  query: {if (year) 'span': 'year'},
  title: year ? 'Profit and loss, year' : 'Profit and loss',
  children: (v) {
    final d = v.body.j('data'), s = v.summary, months = v.body.l('months');
    final first = v.body.s('first_month') ?? '';
    if (scope.monthKey.compareTo(first) < 0) {
      return [
        SalesBlock(
          RemarkBox(
            'The books of ${scope.site == null ? 'all businesses together' : scope.siteName} go month by month '
            'from ${bookMonth(first)}. Older months are in them only as one sum.',
          ),
        ),
      ];
    }
    final done = v.body.b('complete'), profit = s.n('profit') ?? 0, income = s.n('income') ?? 0;
    return [
      SalesFigure.of(
        v.accent,
        label: !done
            ? 'So far, not complete'
            : profit < 0
            ? 'Loss'
            : 'Profit',
        value: bookPkr(profit),
        note: [
          if (year) _span(v, year) else 'Income ${bookMoney(income)} · costs ${bookMoney(s.n('costs'))}',
          if (done && income > 0) '${(100 * profit / income).toStringAsFixed(1)}% of income',
        ].join(' · '),
      ),
      if (!done)
        SalesBlock(
          RemarkBox(
            'The books of ${bookMonth(scope.monthKey)} are not complete: salaries, material used and part of the '
            'sales are entered at the end of a month. This is not the final profit.',
          ),
        ),
      const Heading('Statement'),
      SalesList(
        [
          for (final (name, amount, sum) in _statement(v))
            AppTile(
              title: name == 'Net profit' && amount < 0 ? 'Net loss' : name,
              value: sum ? bookPkr(amount) : bookMoney(amount),
              quiet: !sum,
            ),
        ],
        empty: '',
        inset: false,
      ),
      if (!year)
        SalesList([
          AppTile(
            leading: TileIcon(CupertinoIcons.calendar, color: v.accent),
            title: 'The year so far',
            note: 'From July, all months added up',
            onTap: () => pushHr(financeProfitPage(scope, year: true)),
          ),
        ], empty: ''),
      if (d.l('businesses').length > 1) ...[
        const Heading('Businesses'),
        SalesList(
          [
            for (final b in d.l('businesses'))
              AppTile(
                title: b.s('id') != null ? scope.nameOf(b.s('id')!) : b.s('name') ?? '',
                note: 'Income ${bookMoney(b.n('income'))} · costs ${bookMoney(b.n('costs'))}',
                value: bookMoney(b.n('profit')),
                valueNote: (b.n('profit') ?? 0) < 0 ? 'loss' : 'profit',
                onTap: b.s('id') != null ? () => scope.site = b.s('id') : null,
              ),
          ],
          empty: '',
          inset: false,
        ),
      ],
      const Heading('Income'),
      SalesList(
        bookShares(v.accent, d.l('income'), onTap: (a) => pushHr(financeAccountPage(scope, a, year: year))),
        empty: 'No income.',
      ),
      const Heading('Costs'),
      SalesList(
        bookShares(v.accent, d.l('costs'), onTap: (h) => pushHr(financeHeadPage(scope, h, year: year))),
        empty: 'No costs.',
      ),
      if (months.length > 1) ...[
        const Heading('Income, month by month'),
        SalesChartCard.of(v.accent, [
          for (final m in months)
            SalesBar(
              label: bookMonth(m.s('month'), 'MMM'),
              value: (m.n('income') ?? 0).toDouble(),
              highlight: m.s('month') == scope.monthKey,
            ),
        ]),
        const Heading('Profit, month by month'),
        SalesList(
          [
            for (final m in months.reversed)
              AppTile(
                title: bookMonth(m.s('month')),
                note: 'Income ${bookMoney(m.n('income'))} · costs ${bookMoney(m.n('costs'))}',
                value: m.b('complete') ? bookMoney(m.n('profit')) : 'Not complete',
                valueNote: !m.b('complete')
                    ? null
                    : (m.n('profit') ?? 0) < 0
                    ? 'loss'
                    : 'profit',
                onTap: () => scope.month = DateTime.parse('${m.s('month')}-01'),
              ),
          ],
          empty: '',
          inset: false,
        ),
      ],
    ];
  },
  pdf: (v) {
    final d = v.body.j('data'), s = v.summary;
    const columns = [SalesColumn('Account', flex: 5), SalesColumn('Amount', right: true)];
    return (
      facts: [
        ('Income', bookPkr(s.n('income'))),
        ('Costs', bookPkr(s.n('costs'))),
        (v.body.b('complete') ? 'Profit' : 'So far', bookPkr(s.n('profit'))),
      ],
      tables: [
        SalesTable('Statement, ${_span(v, year)}', columns, [
          for (final (name, amount, _) in _statement(v)) [name, bookMoney(amount)],
        ]),
        SalesTable('Income', columns, [
          for (final a in d.l('income')) [bookName(a.s('name')), bookMoney(a.n('amount'))],
        ]),
        for (final h in d.l('costs'))
          SalesTable('${bookName(h.s('name'))}: ${bookMoney(h.n('amount'))}', columns, [
            for (final a in h.l('accounts')) [bookName(a.s('name')), bookMoney(a.n('amount'))],
          ]),
        SalesTable(
          'Month by month',
          const [
            SalesColumn('Month', flex: 3),
            SalesColumn('Income', right: true),
            SalesColumn('Costs', right: true),
            SalesColumn('Profit', right: true),
          ],
          [
            for (final m in v.body.l('months').reversed)
              [
                bookMonth(m.s('month')),
                bookMoney(m.n('income')),
                bookMoney(m.n('costs')),
                m.b('complete') ? bookMoney(m.n('profit')) : 'not complete',
              ],
          ],
        ),
      ],
      note: v.body.b('complete') ? null : 'The books are not complete yet. This is not the final profit.',
    );
  },
);

/// The accounts of one kind of cost, e.g. salaries.
Widget financeHeadPage(HrScope scope, J head, {bool year = false}) => HrPage(
  scope: scope,
  report: 'profit',
  query: {if (year) 'span': 'year'},
  title: bookName(head.s('name')),
  children: (v) {
    final now = v.body.j('data').l('costs').where((h) => h.s('code') == head.s('code')).firstOrNull ?? const J({});
    final costs = v.summary.n('costs') ?? 0;
    return [
      SalesFigure.of(
        v.accent,
        label: 'Cost',
        value: bookPkr(now.n('amount')),
        note: costs <= 0
            ? 'Nothing in this time'
            : '${(100 * (now.n('amount') ?? 0) / costs).toStringAsFixed(1)}% of all costs, ${_span(v, year)}',
      ),
      const Heading('Accounts'),
      SalesList(
        bookShares(v.accent, now.l('accounts'), onTap: (a) => pushHr(financeAccountPage(scope, a, year: year))),
        empty: 'Nothing.',
      ),
    ];
  },
);
