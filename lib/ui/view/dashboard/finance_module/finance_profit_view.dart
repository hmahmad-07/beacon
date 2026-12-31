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

/// What a month brought in and what it cost.
Widget financeProfitPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'profit',
  title: 'Income and costs',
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
          'Income ${bookMoney(income)}',
          'costs ${bookMoney(s.n('costs'))}',
          if (done && income > 0) '${(100 * profit / income).toStringAsFixed(1)}% of income',
        ].join(' · '),
      ),
      if (!done)
        const SalesBlock(
          RemarkBox(
            'The books of this month are not complete: salaries, material used and part of the sales are entered '
            'at the end of a month. This is not the profit of the month.',
          ),
        ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.cube_box_fill, 'Goods and production', bookMoney(s.n('cost_of_sales'))),
        (CupertinoIcons.briefcase_fill, 'Salaries and all else', bookMoney(s.n('other_costs'))),
      ]),
      if (d.l('businesses').length > 1) ...[
        const Heading('Businesses'),
        SalesList(
          [
            for (final b in d.l('businesses'))
              AppTile(
                title: scope.nameOf(b.s('id') ?? ''),
                note: 'Income ${bookMoney(b.n('income'))} · costs ${bookMoney(b.n('costs'))}',
                value: bookMoney(b.n('profit')),
                valueNote: (b.n('profit') ?? 0) < 0 ? 'loss' : 'profit',
                onTap: () => scope.site = b.s('id'),
              ),
          ],
          empty: '',
          inset: false,
        ),
      ],
      const Heading('Income'),
      SalesList(
        bookShares(v.accent, d.l('income'), onTap: (a) => pushHr(financeAccountPage(scope, a))),
        empty: 'No income in this month.',
      ),
      const Heading('Costs'),
      SalesList(
        bookShares(v.accent, d.l('costs'), onTap: (h) => pushHr(financeHeadPage(scope, h))),
        empty: 'No costs in this month.',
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
      note: v.body.b('complete') ? null : 'The books of this month are not complete. This is not its profit.',
    );
  },
);

/// The accounts of one kind of cost, e.g. salaries.
Widget financeHeadPage(HrScope scope, J head) => HrPage(
  scope: scope,
  report: 'profit',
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
            ? 'Nothing in this month'
            : '${(100 * (now.n('amount') ?? 0) / costs).toStringAsFixed(1)}% of all costs of the month',
      ),
      const Heading('Accounts'),
      SalesList(
        bookShares(v.accent, now.l('accounts'), onTap: (a) => pushHr(financeAccountPage(scope, a))),
        empty: 'Nothing in this month.',
      ),
    ];
  },
);
