import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/charts.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_frame.dart';
import '../stock_module/stock_parts.dart' show stockWhen;
import 'finance_accounts_view.dart';
import 'finance_aging_view.dart';
import 'finance_parts.dart';
import 'finance_profit_view.dart';
import 'finance_vouchers_view.dart';
import '../../../../core/network/api_paths.dart';

/// First page of Finance: the money there is, who owes whom, income against
/// costs, the last closed month, and money in and out day by day; below it,
/// where to look further.
class FinanceHubView extends StatefulWidget {
  const FinanceHubView({super.key});

  @override
  State<FinanceHubView> createState() => _FinanceHubViewState();
}

class _FinanceHubViewState extends State<FinanceHubView> {
  final _scope = FinanceScope();

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HrPage(
    scope: _scope,
    report: Report.overview,
    title: 'Finance',
    onBody: (body) =>
        _scope.sites = [for (final s in body.j('data').l('businesses')) (s.s('id') ?? '', s.s('name') ?? '')],
    children: _children,
  );

  List<Widget> _children(HrView v) {
    final d = v.body.j('data'), clients = d.j('clients'), suppliers = d.j('suppliers');
    final profit = d.j('profit'), days = d.l('days');
    final closed = [
      for (final m in d.l('months'))
        if (m.b('complete')) m,
    ];
    final month = dayText('${_scope.monthKey}-01', 'MMM');
    final done = bookAt(_scope, profit.s('month'));
    void openProfit() => pushHr(financeProfitPage(done));
    final loss = (profit.n('profit') ?? 0) < 0;
    return [
      SalesFigure.of(
        v.accent,
        label: 'Cash and banks ${stockWhen(_scope)}',
        value: bookPkr((d.n('cash') ?? 0) + (d.n('bank') ?? 0)),
        note: 'Cash ${bookMoney(d.n('cash'))} · banks ${bookMoney(d.n('bank'))}',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.arrow_down_left, 'Came in, $month', hrMoney(d.n('came_in'))),
        (CupertinoIcons.arrow_up_right, 'Paid out, $month', hrMoney(d.n('went_out'))),
        (CupertinoIcons.person_2_fill, 'Clients owe us', hrMoney(clients.n('open'))),
        (CupertinoIcons.cart_fill, 'We owe suppliers', hrMoney(suppliers.n('open'))),
      ]),
      if (closed.length > 1) ...[
        Heading('Income and costs', note: 'Closed months', onMore: openProfit),
        ParcCard(
          child: BarChart(
            color: v.accent,
            names: const ('Income', 'Costs'),
            text: hrMoney,
            bars: [
              for (final x in closed)
                ChartBar(
                  bookMonth(x.s('month'), 'MMM'),
                  (x.n('income') ?? 0).toDouble(),
                  second: (x.n('costs') ?? 0).toDouble(),
                  full: bookMonth(x.s('month')),
                  note: '${(x.n('profit') ?? 0) < 0 ? 'Loss' : 'Profit'} ${hrMoney((x.n('profit') ?? 0).abs())}',
                  highlight: x.s('month') == profit.s('month'),
                ),
            ],
          ),
        ),
      ],
      if (!profit.isEmpty) ...[
        Heading(bookMonth(profit.s('month')), onMore: openProfit),
        SalesList([
          AppTile(
            leading: TileIcon(CupertinoIcons.arrow_down_circle_fill, color: v.accent),
            title: 'Income',
            value: bookMoney(profit.n('income')),
          ),
          AppTile(
            leading: TileIcon(CupertinoIcons.arrow_up_circle_fill, color: v.accent),
            title: 'Costs',
            value: '– ${hrMoney(profit.n('costs'))}',
          ),
          AppTile(
            leading: TileIcon(CupertinoIcons.equal_circle_fill, color: v.accent),
            title: loss ? 'Loss' : 'Profit',
            note: 'The last closed month',
            value: bookPkr(profit.n('profit')),
            onTap: openProfit,
          ),
        ], empty: ''),
      ],
      if (days.length > 1) ...[
        Heading('Money in and out', note: bookMonth(_scope.monthKey), onMore: () => pushHr(financeMoneyPage(_scope))),
        ParcCard(
          child: BarChart(
            color: chartColors[2],
            secondColor: chartColors[3],
            names: const ('Came in', 'Paid out'),
            text: hrMoney,
            bars: [
              for (final x in days)
                ChartBar(
                  dayText(x.s('date'), 'd'),
                  (x.n('in') ?? 0).toDouble(),
                  second: (x.n('out') ?? 0).toDouble(),
                  full: dayText(x.s('date'), 'EEEE, d MMMM'),
                ),
            ],
          ),
        ),
      ],
      Heading('Latest vouchers', onMore: () => pushHr(financeVouchersPage(_scope))),
      SalesList([
        for (final x in d.l('latest').take(3)) voucherTile(_scope, v, x, day: true),
      ], empty: 'No vouchers in the last 10 days.'),
      const Heading('Finance'),
      SalesBlock(
        MenuGrid(accent: v.accent, [
          MenuTile(
            CupertinoIcons.money_dollar_circle_fill,
            'Cash and banks',
            'Every account and day',
            () => financeMoneyPage(_scope),
          ),
          MenuTile(
            CupertinoIcons.chart_bar_fill,
            'Profit and loss',
            'Income and costs of a month',
            () => financeProfitPage(done),
          ),
          MenuTile(
            CupertinoIcons.person_2_fill,
            'Clients',
            '${hrMoney(clients.i('people'))} owe us',
            () => financePartiesPage(_scope, 'clients'),
          ),
          MenuTile(
            CupertinoIcons.cart_fill,
            'Suppliers',
            '${hrMoney(suppliers.i('people'))} to be paid',
            () => financePartiesPage(_scope, 'suppliers'),
          ),
          MenuTile(
            CupertinoIcons.creditcard_fill,
            'Advances',
            'Advances and deposits',
            () => financePartiesPage(_scope, 'advances'),
          ),
          MenuTile(
            CupertinoIcons.building_2_fill,
            'Balance sheet',
            'What we own and owe',
            () => financePositionPage(_scope),
          ),
          MenuTile(
            CupertinoIcons.equal_square_fill,
            'Trial balance',
            'Debit and credit',
            () => financeTrialPage(_scope),
          ),
          MenuTile(CupertinoIcons.book_fill, 'Ledgers', 'Every name and account', () => financeLedgersPage(_scope)),
        ]),
      ),
      const Heading('How old the money is'),
      SalesList([
        for (final (kind, title, icon) in const [
          ('clients', 'To receive from clients', CupertinoIcons.person_2_fill),
          ('suppliers', 'To pay to suppliers', CupertinoIcons.cart_fill),
        ])
          AppTile(
            leading: TileIcon(icon, color: v.accent),
            title: title,
            note: 'Waiting for 30, 60, 90 days or longer',
            onTap: () => pushHr(financeAgingPage(_scope, kind)),
          ),
      ], empty: ''),
      if (!d.b('month_complete'))
        SalesBlock(RemarkBox('${bookMonth(_scope.monthKey)} is not closed yet. Its profit will show after that.')),
    ];
  }
}
