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
import '../stock_module/stock_parts.dart' show StockRows, stockWhen;
import 'finance_parts.dart';
import 'finance_vouchers_view.dart';

/// Cash and every bank, the days, and what the money was for.
Widget financeMoneyPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'money',
  title: 'Cash and banks',
  children: (v) {
    final s = v.summary, days = v.body.l('days'), use = v.body.j('use'), today = isoDay(pkToday());
    return [
      SalesFigure.of(
        v.accent,
        label: 'Cash and banks ${stockWhen(scope)}',
        value: bookPkr(s.n('closing')),
        note: '${bookPkr(s.n('opening'))} at the start of ${dayText('${scope.monthKey}-01', 'MMMM')}',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.arrow_down_left, 'Came in', hrMoney(s.n('in'))),
        (CupertinoIcons.arrow_up_right, 'Paid out', hrMoney(s.n('out'))),
      ]),
      const Heading('Accounts'),
      SalesList([
        for (final m in v.body.l('data'))
          AppTile(
            leading: TileIcon(
              m.b('cash') ? CupertinoIcons.money_dollar_circle_fill : CupertinoIcons.building_2_fill,
              color: v.accent,
            ),
            title: plainName(m.s('name')),
            note: '${scope.nameOf(m.s('business') ?? '')} · in ${hrMoney(m.n('in'))}, out ${hrMoney(m.n('out'))}',
            value: bookMoney(m.n('closing')),
            onTap: () => pushHr(_bankPage(scope, m)),
          ),
      ], empty: 'No cash and no bank account.'),
      if (v.body.l('data').any((m) => (m.n('closing') ?? 0) < 0))
        const SalesBlock(
          RemarkBox('An account below zero: more was paid from it in the books than came in, or a receipt is missing.'),
        ),
      if (days.length > 1) ...[
        const Heading('Paid out, day by day'),
        SalesChartCard.of(v.accent, [
          for (final d in days.reversed)
            SalesBar(
              label: salesDayKeyLabel(d.s('date') ?? ''),
              value: (d.n('out') ?? 0).toDouble(),
              highlight: d.s('date') == today,
            ),
        ]),
      ],
      const Heading('Paid for'),
      SalesList(
        bookShares(v.accent, use.l('out').take(10).toList(), onTap: (a) => pushHr(financeAccountPage(scope, a))),
        empty: 'Nothing was paid.',
      ),
      const Heading('Came from'),
      SalesList(
        bookShares(v.accent, use.l('in').take(10).toList(), onTap: (a) => pushHr(financeAccountPage(scope, a))),
        empty: 'Nothing came in.',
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
      ], empty: 'No money moved in this month.'),
    ];
  },
  pdf: (v) => (
    facts: [
      ('Cash and banks', bookPkr(v.summary.n('closing'))),
      ('Came in', hrPkr(v.summary.n('in'))),
      ('Paid out', hrPkr(v.summary.n('out'))),
    ],
    tables: [
      SalesTable(
        'Accounts',
        const [
          SalesColumn('Account', flex: 4),
          SalesColumn('Business', flex: 3),
          SalesColumn('Start', right: true),
          SalesColumn('In', right: true),
          SalesColumn('Out', right: true),
          SalesColumn('End', right: true),
        ],
        [
          for (final m in v.body.l('data'))
            [
              plainName(m.s('name')),
              m.s('business_name') ?? '',
              bookMoney(m.n('opening')),
              hrMoney(m.n('in')),
              hrMoney(m.n('out')),
              bookMoney(m.n('closing')),
            ],
        ],
      ),
      for (final (title, key) in const [('Paid for', 'out'), ('Came from', 'in')])
        SalesTable(
          title,
          const [SalesColumn('Account', flex: 5), SalesColumn('Amount', right: true)],
          [
            for (final a in v.body.j('use').l(key)) [bookName(a.s('name')), hrMoney(a.n('amount'))],
          ],
        ),
      SalesTable(
        'Every day',
        const [SalesColumn('Date', flex: 3), SalesColumn('In', right: true), SalesColumn('Out', right: true)],
        [
          for (final d in v.body.l('days')) [dayText(d.s('date')), hrMoney(d.n('in')), hrMoney(d.n('out'))],
        ],
      ),
    ],
    note: null,
  ),
);

/// One bank account or the cash of a business.
Widget _bankPage(HrScope scope, J money) => _linesPage(
  scope.at(scope.month)..site = money.s('business'),
  title: plainName(money.s('name')),
  query: {'bank': money.b('cash') ? 'cash' : money.s('bank') ?? ''},
  label: (scope) => 'There ${stockWhen(scope)}',
  more: 'Came in',
  less: 'Paid out',
);

/// One account of the books in a month.
Widget financeAccountPage(HrScope scope, J account, {bool year = false}) {
  final code = account.s('code') ?? '', first = int.tryParse(code.length < 2 ? '' : code.substring(0, 2)) ?? 0;
  return _linesPage(
    scope,
    title: bookName(account.s('name')),
    query: {'code': code, if (year) 'span': 'year'},
    label: (scope) => 'Balance ${stockWhen(scope)}',
    more: 'Added',
    less: 'Taken off',
    // Income and costs are counted by month and have no balance to speak of.
    ofMonth: first >= 6,
  );
}

const _kinds = {
  'clients': ('Clients', 'Clients owe us', 'Paid ahead to us', 'Billed', 'Received'),
  'suppliers': ('Suppliers', 'We owe suppliers', 'Paid ahead by us', 'Bought', 'Paid'),
  'advances': ('Advances', 'Advances and deposits given', 'More came back than given', 'Given', 'Came back'),
};

/// Everybody who owes us or whom we owe.
Widget financePartiesPage(HrScope scope, String kind) {
  final (title, label, ahead, more, less) = _kinds[kind]!;
  return HrPage(
    scope: scope,
    report: 'parties',
    query: {'kind': kind},
    title: title,
    search: 'Search a name',
    children: (v) {
      final s = v.summary, rows = v.found(v.body.l('data'));
      Widget tile(J p) => AppTile(
        title: plainName(p.s('name')),
        note: 'Last entry ${dayText(p.s('latest'), 'd MMM yyyy')}',
        noteLines: 1,
        value: hrMoney((p.n('closing') ?? 0).abs()),
        onTap: () => pushHr(_partyPage(scope, kind, p)),
      );
      List<J> only(bool Function(double) test) => [
        for (final p in rows)
          if (test(p.n('closing')?.toDouble() ?? 0)) p,
      ];
      final less0 = only((c) => c <= -.5)..sort((a, b) => a.n('closing')!.compareTo(b.n('closing')!));
      return [
        SalesFigure.of(
          v.accent,
          label: '$label ${stockWhen(scope)}',
          value: hrPkr(s.n('open')),
          note: [
            hrPeopleOf(s.i('people'), kind),
            if ((s.n('ahead') ?? 0) > 0) '${hrPkr(s.n('ahead'))} ${ahead.toLowerCase()}',
          ].join(' · '),
        ),
        SalesBoxes.of(v.accent, [
          (CupertinoIcons.plus_circle_fill, '$more in ${dayText('${scope.monthKey}-01', 'MMM')}', hrMoney(s.n('more'))),
          (
            CupertinoIcons.minus_circle_fill,
            '$less in ${dayText('${scope.monthKey}-01', 'MMM')}',
            hrMoney(s.n('less')),
          ),
        ]),
        const HrSearchPlace(),
        Heading(label),
        StockRows(only((c) => c >= .5), tile, empty: v.search.isEmpty ? 'Nobody.' : 'Nobody found.'),
        if (less0.isNotEmpty) ...[Heading(ahead), StockRows(less0, tile, empty: '')],
        if (only((c) => c.abs() < .5).isNotEmpty) ...[
          const Heading('Settled in this month'),
          StockRows(only((c) => c.abs() < .5), tile, empty: '', first: 5),
        ],
      ];
    },
    pdf: (v) => (
      facts: [
        (label, hrPkr(v.summary.n('open'))),
        (ahead, hrPkr(v.summary.n('ahead'))),
        ('Both together', bookPkr(v.summary.n('net'))),
      ],
      tables: [
        SalesTable(
          title,
          [
            const SalesColumn('Name', flex: 5),
            const SalesColumn('Start', right: true),
            SalesColumn(more, right: true),
            SalesColumn(less, right: true),
            const SalesColumn('End', right: true),
          ],
          [
            for (final p in v.body.l('data'))
              [
                plainName(p.s('name')),
                bookMoney(p.n('opening')),
                hrMoney(p.n('more')),
                hrMoney(p.n('less')),
                bookMoney(p.n('closing')),
              ],
          ],
        ),
      ],
      note: null,
    ),
  );
}

/// "12 clients", "1 supplier".
String hrPeopleOf(int n, String kind) => salesCount(n, switch (kind) {
  'clients' => 'client',
  'suppliers' => 'supplier',
  _ => 'name',
});

Widget _partyPage(HrScope scope, String kind, J party) {
  final (_, label, ahead, more, less) = _kinds[kind]!;
  final id = party.s('party') ?? '';
  return _linesPage(
    scope,
    title: plainName(party.s('name')),
    query: {'kind': kind, 'party': id.isEmpty ? '-' : id},
    label: (scope) => '$label ${stockWhen(scope)}',
    below: ahead,
    more: more,
    less: less,
    year: true,
  );
}

/// What is written on an account, newest first, with the balance after each
/// line.
Widget _linesPage(
  HrScope scope, {
  required String title,
  required Map<String, String> query,
  required String Function(HrScope scope) label,
  required String more,
  required String less,
  String? below,
  bool ofMonth = false,
  bool year = false,
}) => HrPage(
  scope: scope,
  report: 'lines',
  query: query,
  title: title,
  search: 'Search in the text',
  children: (v) {
    final s = v.summary, closing = s.n('closing') ?? 0;
    final rows = [
      for (final l in v.body.l('data'))
        if (v.search.isEmpty || '${l.s('text')} ${l.s('party')} ${l.s('kind')}'.toLowerCase().contains(v.search)) l,
    ];
    return [
      SalesFigure.of(
        v.accent,
        label: ofMonth
            ? (query.containsKey('span') ? 'In the year so far' : 'In this month')
            : below != null && closing < 0
            ? below
            : label(scope),
        value: ofMonth
            ? bookPkr((s.n('more') ?? 0) - (s.n('less') ?? 0))
            : below != null
            ? hrPkr(closing.abs())
            : bookPkr(closing),
        note: salesCount(s.i('lines'), 'line') + (year ? ' in 12 months' : ''),
      ),
      if (!ofMonth)
        SalesBoxes.of(v.accent, [
          (CupertinoIcons.plus_circle_fill, year ? '$more, 12 months' : more, hrMoney(s.n('more'))),
          (CupertinoIcons.minus_circle_fill, year ? '$less, 12 months' : less, hrMoney(s.n('less'))),
        ]),
      const HrSearchPlace(),
      const Heading('Newest first'),
      StockRows(
        rows,
        (l) => AppTile(
          leading: SalesDayBadge(l.s('date') ?? '', v.accent),
          title: plainName(l.s('party') == null || year ? l.s('text') ?? l.s('kind') : l.s('party')),
          note: [l.s('kind') ?? '', if (scope.site == null) l.s('business_name') ?? ''].join(' · '),
          noteLines: 1,
          value: '${(l.n('change') ?? 0) < 0 ? '–' : '+'} ${hrMoney((l.n('change') ?? 0).abs())}',
          valueNote: ofMonth ? null : bookMoney(l.n('balance')),
          onTap: () => pushHr(financeVoucherPage(scope, l.s('id') ?? '')),
        ),
        empty: v.search.isEmpty ? 'Nothing is written on it.' : 'Nothing found.',
        inset: true,
      ),
    ];
  },
  pdf: (v) => (
    facts: [
      ('Start', bookPkr(v.summary.n('opening'))),
      (more, hrPkr(v.summary.n('more'))),
      (less, hrPkr(v.summary.n('less'))),
      ('End', bookPkr(v.summary.n('closing'))),
    ],
    tables: [
      SalesTable(
        '${dayText(v.body.s('from'), 'd MMM yyyy')} to ${dayText(v.body.s('to'), 'd MMM yyyy')}',
        [
          const SalesColumn('Date'),
          const SalesColumn('Kind', flex: 2.4),
          const SalesColumn('Text', flex: 5),
          SalesColumn(more, right: true),
          SalesColumn(less, right: true),
          const SalesColumn('Balance', right: true),
        ],
        [
          for (final l in v.body.l('data').reversed)
            [
              dayText(l.s('date'), 'd MMM yyyy'),
              l.s('kind') ?? '',
              l.s('text') ?? plainName(l.s('party')),
              (l.n('change') ?? 0) > 0 ? hrMoney(l.n('change')) : '',
              (l.n('change') ?? 0) < 0 ? hrMoney(l.n('change')!.abs()) : '',
              bookMoney(l.n('balance')),
            ],
        ],
      ),
    ],
    note: null,
  ),
);

/// All that is there and all that is due: the ERP's balances put in order.
Widget financePositionPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'position',
  title: 'Balance sheet',
  children: (v) {
    final d = v.body.j('data'), s = v.summary;
    final own = (s.n('owned') ?? 0) - (s.n('owed') ?? 0);
    List<Widget> heads(String key, String empty) => [
      SalesList(bookShares(v.accent, d.l(key), onTap: (h) => pushHr(_headBalancePage(scope, key, h))), empty: empty),
    ];
    return [
      SalesFigure.of(
        v.accent,
        label: 'Own, after all that is owed',
        value: bookPkr(own),
        note: '${stockWhen(scope) == 'now' ? 'Now' : 'At the end of the month'}, as in the books',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.building_2_fill, 'We own', bookMoney(s.n('owned'))),
        (CupertinoIcons.arrow_up_right, 'We owe', bookMoney(s.n('owed'))),
      ]),
      const Heading('We own'),
      ...heads('owned', 'Nothing.'),
      const Heading('We owe'),
      ...heads('owed', 'Nothing.'),
      const Heading('Where it comes from'),
      SalesList(
        [
          AppTile(title: 'Capital put in and older profit', value: bookMoney(s.n('capital')), quiet: true),
          AppTile(title: 'Income less costs since the books began', value: bookMoney(s.n('result')), quiet: true),
          if ((s.n('difference') ?? 0).abs() >= 1)
            AppTile(title: 'Vouchers whose two sides are not equal', value: bookMoney(s.n('difference')), quiet: true),
          AppTile(title: 'Own, after all that is owed', value: bookPkr(own)),
        ],
        empty: '',
        inset: false,
      ),
    ];
  },
  pdf: (v) => (
    facts: [
      ('We own', bookPkr(v.summary.n('owned'))),
      ('We owe', bookPkr(v.summary.n('owed'))),
      ('Capital', bookPkr(v.summary.n('capital'))),
      ('Income less costs', bookPkr(v.summary.n('result'))),
    ],
    tables: [
      for (final (title, key) in const [('We own', 'owned'), ('We owe', 'owed'), ('Capital', 'capital')])
        SalesTable(
          title,
          const [SalesColumn('Account', flex: 5), SalesColumn('Amount', right: true)],
          [
            for (final h in v.body.j('data').l(key))
              for (final a in h.l('accounts')) [bookName(a.s('name')), bookMoney(a.n('amount'))],
          ],
        ),
    ],
    note: null,
  ),
);

/// The accounts of one head of [financePositionPage].
Widget _headBalancePage(HrScope scope, String key, J head) => HrPage(
  scope: scope,
  report: 'position',
  title: bookName(head.s('name')),
  children: (v) {
    final now = v.body.j('data').l(key).where((h) => h.s('code') == head.s('code')).firstOrNull ?? const J({});
    return [
      SalesFigure.of(
        v.accent,
        label: key == 'owed' ? 'We owe ${stockWhen(scope)}' : 'We own ${stockWhen(scope)}',
        value: bookPkr(now.n('amount')),
        note: salesCount(now.l('accounts').length, 'account'),
      ),
      const Heading('Accounts'),
      SalesList(
        bookShares(v.accent, now.l('accounts'), onTap: (a) => pushHr(financeAccountPage(scope, a))),
        empty: 'Nothing.',
      ),
    ];
  },
);

/// Whether the balance of an account stands on the debit side, in words.
String _side(num? balance) => (balance ?? 0) < 0 ? 'credit' : 'debit';

/// The accounts of a trial balance that match the search.
List<J> _accountsFound(HrView v) => [
  for (final a in v.body.l('trial'))
    if (v.search.isEmpty || '${a.s('code')} ${a.s('name')} ${bookName(a.s('name'))}'.toLowerCase().contains(v.search))
      a,
];

/// The ERP's trial balance: every account with what was added in the month
/// and its balance. A tap opens the account's ledger.
Widget financeTrialPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'position',
  title: 'Trial balance',
  search: 'Search an account or code',
  children: (v) {
    final all = v.body.l('trial');
    double side(int sign) => all.fold(0, (s, a) {
      final b = (a.n('balance') ?? 0) * sign;
      return b > 0 ? s + b : s;
    });
    final debit = side(1), credit = side(-1);
    return [
      SalesFigure.of(
        v.accent,
        label: 'Total debit ${stockWhen(scope)}',
        value: hrPkr(debit),
        note: 'Total credit ${hrPkr(credit)}',
      ),
      if ((debit - credit).abs() >= 1)
        SalesBlock(
          RemarkBox(
            'The two sides differ by ${hrPkr((debit - credit).abs())}: the ERP has vouchers whose debit is not their credit.',
          ),
        ),
      const HrSearchPlace(),
      const Heading('Accounts'),
      StockRows(
        [
          for (final a in _accountsFound(v))
            if ((a.n('balance') ?? 0).abs() >= .5 || (a.n('debit') ?? 0) != 0 || (a.n('credit') ?? 0) != 0) a,
        ],
        (a) => AppTile(
          title: bookName(a.s('name')),
          note: '${a.s('code')} · in the month debit ${hrMoney(a.n('debit'))}, credit ${hrMoney(a.n('credit'))}',
          value: hrMoney((a.n('balance') ?? 0).abs()),
          valueNote: _side(a.n('balance')),
          onTap: () => pushHr(financeAccountPage(scope, a)),
        ),
        empty: 'No account found.',
        first: 40,
      ),
    ];
  },
  pdf: (v) => (
    facts: [('Accounts', '${v.body.l('trial').length}')],
    tables: [
      SalesTable(
        'Trial balance',
        const [
          SalesColumn('Code', flex: 2.4),
          SalesColumn('Account', flex: 5),
          SalesColumn('Start', right: true),
          SalesColumn('Debit', right: true),
          SalesColumn('Credit', right: true),
          SalesColumn('Balance', right: true),
        ],
        [
          for (final a in v.body.l('trial'))
            [
              a.s('code') ?? '',
              bookName(a.s('name')),
              bookMoney(a.n('opening')),
              hrMoney(a.n('debit')),
              hrMoney(a.n('credit')),
              bookMoney(a.n('balance')),
            ],
        ],
      ),
    ],
    note: 'Balance: debit less credit, as in the ERP.',
  ),
);

/// Every ledger of the books: clients, suppliers, advances, cash and banks,
/// and each account.
Widget financeLedgersPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'position',
  title: 'Ledgers',
  search: 'Search an account or code',
  children: (v) {
    Widget row(IconData icon, String title, String note, Widget Function() page) => AppTile(
      leading: TileIcon(icon, color: v.accent),
      title: title,
      note: note,
      onTap: () => pushHr(page()),
    );
    return [
      const Heading('Of a name'),
      SalesList([
        row(CupertinoIcons.person_2_fill, 'Clients', 'Ledger of each', () => financePartiesPage(scope, 'clients')),
        row(CupertinoIcons.cart_fill, 'Suppliers', 'Ledger of each', () => financePartiesPage(scope, 'suppliers')),
        row(CupertinoIcons.creditcard_fill, 'Advances', 'Ledger of each', () => financePartiesPage(scope, 'advances')),
        row(CupertinoIcons.building_2_fill, 'Cash and banks', 'Cash book, bank books', () => financeMoneyPage(scope)),
      ], empty: ''),
      const HrSearchPlace(),
      const Heading('Of an account'),
      StockRows(
        _accountsFound(v),
        (a) =>
            AppTile(title: bookName(a.s('name')), note: a.s('code'), onTap: () => pushHr(financeAccountPage(scope, a))),
        empty: 'No account found.',
        first: 40,
      ),
    ];
  },
);
