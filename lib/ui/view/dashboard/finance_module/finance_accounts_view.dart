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
import 'finance_aging_view.dart';
import 'finance_parts.dart';
import 'finance_vouchers_view.dart';
import '../../../../core/network/api_paths.dart';

/// Cash and every bank, the days, and what the money was for.
Widget financeMoneyPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.money,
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

/// The ledger of the cash or of one bank account: 12 months, or one of them.
Widget _bankPage(HrScope scope, J money, {bool month = false}) => _linesPage(
  scope.at(scope.month)..site = money.s('business') ?? noBusiness,
  title: plainName(money.s('name')),
  query: {'bank': money.b('cash') ? 'cash' : money.s('bank') ?? ''},
  label: (scope) => 'There ${stockWhen(scope)}',
  more: 'Came in',
  less: 'Paid out',
  span: month ? _Span.month : _Span.ledger,
  ofOneMonth: (scope) => _bankPage(scope, money, month: true),
);

/// What a list of entries is about.
enum _Span { month, year, ledger }

/// What went into one income or cost account in a month, or in the year so
/// far, as the profit and loss counts it.
Widget financeAccountPage(HrScope scope, J account, {bool year = false}) =>
    _accountPage(scope, account, year ? _Span.year : _Span.month);

/// The ledger of an account: its balance as in the trial balance, 12 months
/// one by one, and the entries.
Widget financeLedgerPage(HrScope scope, J account) => _accountPage(scope, account, _Span.ledger);

Widget _accountPage(HrScope scope, J account, _Span span) {
  final code = account.s('code') ?? '', first = int.tryParse(code.length < 2 ? '' : code.substring(0, 2)) ?? 0;
  return _linesPage(
    scope,
    title: bookName(account.s('name')),
    query: {'code': code},
    label: (scope) => 'Balance ${stockWhen(scope)}',
    more: 'Debit',
    less: 'Credit',
    // Income and costs are counted by month and have no balance to speak of.
    ofMonth: first >= 6 && span != _Span.ledger,
    span: span,
    ofOneMonth: (scope) => _accountPage(scope, account, _Span.month),
    whole: (scope) => _accountPage(scope, account, _Span.ledger),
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
    report: Report.parties,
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
        onTap: () => pushHr(financePartyPage(scope, kind, p)),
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
        if (kind != 'advances')
          SalesList([
            AppTile(
              leading: TileIcon(CupertinoIcons.clock_fill, color: v.accent),
              title: 'How old it is',
              note: 'Waiting for 30, 60, 90 days or longer',
              onTap: () => pushHr(financeAgingPage(scope, kind)),
            ),
          ], empty: ''),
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

/// The ledger of one client or supplier.
Widget financePartyPage(HrScope scope, String kind, J party) {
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
    span: _Span.ledger,
    asked: false,
  );
}

/// Debit and credit as they are written, or what made the balance more and
/// less.
(num?, num?) _moreLess(J sum, String more) =>
    more == 'Debit' ? (sum.n('debit'), sum.n('credit')) : (sum.n('more'), sum.n('less'));

/// "Debit 12,000 · credit 3,000"; a debit is "more" for clients and banks and
/// "less" for suppliers.
String _monthNote(J m, String more, String less) {
  final debit = m.n('debit') ?? 0, credit = m.n('credit') ?? 0;
  final (a, b) = more == 'Bought' ? (credit, debit) : (debit, credit);
  return [if (a != 0) '$more ${hrMoney(a)}', if (b != 0) '$less ${hrMoney(b)}'].join(' · ');
}

/// What is written on an account, newest first, with the balance after each
/// entry; over 12 months also each month added up.
Widget _linesPage(
  HrScope scope, {
  required String title,
  required Map<String, String> query,
  required String Function(HrScope scope) label,
  required String more,
  required String less,
  String? below,
  bool ofMonth = false,
  _Span span = _Span.month,
  bool asked = true,
  Widget Function(HrScope scope)? ofOneMonth,
  Widget Function(HrScope scope)? whole,
}) => HrPage(
  scope: scope,
  report: Report.lines,
  query: {...query, if (asked && span != _Span.month) 'span': span.name},
  title: title,
  search: 'Search in the text',
  children: (v) {
    final s = v.summary, closing = s.n('closing') ?? 0, ledger = span == _Span.ledger;
    final (inside, outside) = _moreLess(s, more);
    final rows = [
      for (final l in v.body.l('data'))
        if (v.search.isEmpty || '${l.s('text')} ${l.s('party')} ${l.s('kind')}'.toLowerCase().contains(v.search)) l,
    ];
    final months = ledger ? v.body.l('months') : const <J>[];
    return [
      SalesFigure.of(
        v.accent,
        label: ofMonth
            ? (span == _Span.year ? 'In the year so far' : 'In this month')
            : below != null && closing < 0
            ? below
            : label(scope),
        value: ofMonth
            ? bookPkr((s.n('more') ?? 0) - (s.n('less') ?? 0))
            : below != null
            ? hrPkr(closing.abs())
            : bookPkr(closing),
        note: s.i('lines') == 0
            ? (ledger ? 'No entries in 12 months' : 'No entries in this month')
            : '${hrMoney(s.i('lines'))} ${s.i('lines') == 1 ? 'entry' : 'entries'}${ledger ? ' in 12 months' : ''}',
      ),
      if (!ofMonth && s.i('lines') > 0)
        SalesBoxes.of(v.accent, [
          (CupertinoIcons.plus_circle_fill, ledger ? '$more, 12 months' : more, hrMoney(inside)),
          (CupertinoIcons.minus_circle_fill, ledger ? '$less, 12 months' : less, hrMoney(outside)),
        ]),
      if (whole != null && !ledger && s.i('lines') == 0)
        SalesList([
          AppTile(
            leading: TileIcon(CupertinoIcons.calendar, color: v.accent),
            title: 'All 12 months',
            note: 'Balance and entries',
            onTap: () => pushHr(whole(scope)),
          ),
        ], empty: ''),
      if (months.isNotEmpty && v.search.isEmpty) ...[
        const Heading('Month by month'),
        SalesList(
          [
            for (final m in months)
              AppTile(
                title: bookMonth(m.s('month')),
                note: _monthNote(m, more, less),
                value: bookMoney(m.n('closing')),
                valueNote: 'balance',
                onTap: ofOneMonth == null
                    ? null
                    : () => pushHr(ofOneMonth(scope.at(DateTime.parse('${m.s('month')}-01')))),
              ),
          ],
          empty: '',
          inset: false,
        ),
      ],
      if (rows.isNotEmpty || s.i('lines') > 0) ...[
        const HrSearchPlace(),
        const Heading('Newest first'),
        StockRows(
          rows,
          (l) => AppTile(
            leading: SalesDayBadge(l.s('date') ?? '', v.accent),
            title: plainName(l.s('party') == null || below != null ? l.s('text') ?? l.s('kind') : l.s('party')),
            note: [l.s('kind') ?? '', if (scope.site == null) l.s('business_name') ?? ''].join(' · '),
            noteLines: 1,
            value: '${(l.n('change') ?? 0) < 0 ? '–' : '+'} ${hrMoney((l.n('change') ?? 0).abs())}',
            valueNote: ofMonth ? null : bookMoney(l.n('balance')),
            onTap: () => pushHr(financeVoucherPage(scope, l.s('id') ?? '')),
          ),
          empty: 'Nothing found.',
          first: ledger ? 15 : 30,
          inset: true,
        ),
      ],
    ];
  },
  pdf: (v) => (
    facts: [
      ('Start', bookPkr(v.summary.n('opening'))),
      (more, hrPkr(_moreLess(v.summary, more).$1)),
      (less, hrPkr(_moreLess(v.summary, more).$2)),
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
              if (more == 'Debit') ...[
                (l.n('debit') ?? 0) == 0 ? '' : hrMoney(l.n('debit')),
                (l.n('credit') ?? 0) == 0 ? '' : hrMoney(l.n('credit')),
              ] else ...[
                (l.n('change') ?? 0) > 0 ? hrMoney(l.n('change')) : '',
                (l.n('change') ?? 0) < 0 ? hrMoney(l.n('change')!.abs()) : '',
              ],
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
  report: Report.position,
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
        note: stockWhen(scope) == 'now' ? 'Now' : 'At the end of the month',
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
          AppTile(title: 'Capital', value: bookMoney(s.n('capital')), quiet: true),
          AppTile(title: 'Profit or loss to date', value: bookMoney(s.n('result')), quiet: true),
          if ((s.n('difference') ?? 0).abs() >= 1)
            AppTile(title: 'Difference', value: bookMoney(s.n('difference')), quiet: true),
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
  report: Report.position,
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
        bookShares(v.accent, now.l('accounts'), onTap: (a) => pushHr(financeLedgerPage(scope, a))),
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
  report: Report.position,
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
        SalesBlock(RemarkBox('Debit and credit differ by ${hrPkr((debit - credit).abs())}.')),
      const HrSearchPlace(),
      const Heading('Accounts'),
      StockRows(
        [
          for (final a in _accountsFound(v))
            if ((a.n('balance') ?? 0).abs() >= .5 || (a.n('debit') ?? 0) != 0 || (a.n('credit') ?? 0) != 0) a,
        ],
        (a) => AppTile(
          title: bookName(a.s('name')),
          note: [
            a.s('code') ?? '',
            if ((a.n('debit') ?? 0) != 0 || (a.n('credit') ?? 0) != 0)
              '${dayText('${scope.monthKey}-01', 'MMM')}: ${_monthNote(a, 'Debit', 'Credit').toLowerCase()}',
          ].join(' · '),
          value: hrMoney((a.n('balance') ?? 0).abs()),
          valueNote: _side(a.n('balance')),
          onTap: () => pushHr(financeLedgerPage(scope, a)),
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
    note: null,
  ),
);

/// Every ledger of the books: clients, suppliers, advances, cash and banks,
/// and each account.
Widget financeLedgersPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.position,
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
            AppTile(title: bookName(a.s('name')), note: a.s('code'), onTap: () => pushHr(financeLedgerPage(scope, a))),
        empty: 'No account found.',
        first: 40,
      ),
    ];
  },
);
