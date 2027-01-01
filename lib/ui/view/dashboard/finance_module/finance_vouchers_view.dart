import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../sales/sales_ui.dart';
import '../stock_module/stock_parts.dart' show StockRows;
import 'finance_parts.dart';
import '../../../../core/network/api_paths.dart';

/// Every day of a month with its vouchers.
Widget financeVouchersPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.vouchers,
  title: 'Vouchers',
  children: (v) {
    final days = v.body.l('data'), s = v.summary, today = isoDay(pkToday());
    return [
      SalesFigure.of(
        v.accent,
        label: 'Vouchers',
        value: hrMoney(s.i('vouchers')),
        note: '${hrPkr(s.n('in'))} came in · ${hrPkr(s.n('out'))} paid',
      ),
      const Heading('Every day'),
      SalesList([
        for (final d in days)
          AppTile(
            leading: SalesDayBadge(d.s('date') ?? '', v.accent),
            title: d.s('date') == today ? 'Today' : salesWeekday(d.s('date') ?? ''),
            titleLines: 1,
            note: salesCount(d.i('vouchers'), 'voucher'),
            value: '+ ${hrMoney(d.n('in'))}',
            valueNote: '– ${hrMoney(d.n('out'))}',
            onTap: () => pushHr(financeDayPage(scope, DateTime.parse(d.s('date')!))),
          ),
      ], empty: 'No vouchers in this month.'),
      const Heading('Kinds of voucher'),
      SalesList(
        [
          for (final k in v.body.l('kinds'))
            AppTile(
              title: k.s('name') ?? '',
              note: salesCount(k.i('vouchers'), 'voucher'),
              value: hrMoney(k.n('amount')),
            ),
        ],
        empty: 'No vouchers in this month.',
        inset: false,
      ),
    ];
  },
  pdf: (v) => (
    facts: [
      ('Vouchers', '${v.summary.i('vouchers')}'),
      ('Came in', hrPkr(v.summary.n('in'))),
      ('Paid', hrPkr(v.summary.n('out'))),
    ],
    tables: [
      SalesTable(
        'Every day',
        const [
          SalesColumn('Date', flex: 3),
          SalesColumn('Vouchers', right: true),
          SalesColumn('Came in', right: true),
          SalesColumn('Paid', right: true),
        ],
        [
          for (final d in v.body.l('data'))
            [dayText(d.s('date')), '${d.i('vouchers')}', hrMoney(d.n('in')), hrMoney(d.n('out'))],
        ],
      ),
      SalesTable(
        'Kinds of voucher',
        const [SalesColumn('Kind', flex: 3), SalesColumn('Vouchers', right: true), SalesColumn('Amount', right: true)],
        [
          for (final k in v.body.l('kinds')) [k.s('name') ?? '', '${k.i('vouchers')}', hrMoney(k.n('amount'))],
        ],
      ),
    ],
    note: null,
  ),
);

/// The vouchers of one day.
Widget financeDayPage(HrScope scope, DateTime day) {
  double money(HrView v, int sign) => v.body.l('data').fold(0, (s, d) {
    final m = (d.n('money') ?? 0) * sign;
    return m > 0 ? s + m : s;
  });
  return HrPage(
    scope: scope,
    report: Report.vouchers,
    title: 'Vouchers of a day',
    day: day,
    children: (v) {
      final rows = v.body.l('data');
      return [
        SalesFigure.of(
          v.accent,
          label: 'Came in',
          value: hrPkr(money(v, 1)),
          note: '${hrPkr(money(v, -1))} paid · ${salesCount(rows.length, 'voucher')}',
        ),
        for (final (title, sign) in [('Came in', 1), ('Paid', -1), ('Without cash or bank', 0)])
          if (rows.any((d) => (d.n('money') ?? 0).sign == sign)) ...[
            Heading(title),
            StockRows(
              [
                for (final d in rows)
                  if ((d.n('money') ?? 0).sign == sign) d,
              ],
              (d) => voucherTile(scope, v, d),
              empty: '',
              inset: true,
            ),
          ],
        if (rows.isEmpty) const SalesList([], empty: 'No vouchers on this day.'),
      ];
    },
    pdf: (v) => (
      facts: [('Came in', hrPkr(money(v, 1))), ('Paid', hrPkr(money(v, -1)))],
      tables: [
        SalesTable(
          'Vouchers',
          const [
            SalesColumn('No.', flex: 1.2),
            SalesColumn('Kind', flex: 2.4),
            SalesColumn('Business', flex: 3),
            SalesColumn('What for', flex: 5),
            SalesColumn('Amount', right: true),
          ],
          [
            for (final d in v.body.l('data'))
              [
                d.s('no') ?? '',
                d.s('kind') ?? '',
                d.s('business_name') ?? '',
                plainName(d.s('party') ?? d.s('text')),
                hrMoney(d.n('amount')),
              ],
          ],
        ),
      ],
      note: null,
    ),
  );
}

/// One voucher with its lines.
Widget financeVoucherPage(HrScope scope, String id) => HrPage(
  scope: scope,
  report: Report.vouchers,
  query: {'id': id},
  title: 'Voucher',
  byMonth: false,
  bySite: false,
  children: (v) {
    final d = v.body.j('voucher'), lines = v.body.l('data');
    Widget tile(J l) => AppTile(
      title: bookName(l.s('account')),
      note: [if (l.has('party')) plainName(l.s('party')), if (l.has('text')) l.s('text')!].join(' · '),
      noteLines: 4,
      value: hrMoney((l.n('debit') ?? 0) > 0 ? l.n('debit') : l.n('credit')),
    );
    return [
      SalesFigure.of(
        v.accent,
        label: d.s('kind') ?? 'Voucher',
        value: hrPkr(d.n('amount')),
        note: 'No. ${d.s('no')} · ${dayText(d.s('date'), 'd MMM yyyy')} · ${d.s('business_name')}',
      ),
      for (final (title, key) in const [('To (debit)', 'debit'), ('From (credit)', 'credit')]) ...[
        Heading(title),
        StockRows(
          [
            for (final l in lines)
              if ((l.n(key) ?? 0) > 0) l,
          ],
          tile,
          empty: 'Nothing.',
        ),
      ],
    ];
  },
);
