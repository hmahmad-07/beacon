import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_frame.dart';
import '../stock_module/stock_parts.dart' show stockWhen;
import 'finance_accounts_view.dart';
import 'finance_parts.dart';
import 'finance_profit_view.dart';
import 'finance_vouchers_view.dart';

/// First page of Finance: the money there is, who owes whom, the latest
/// vouchers, and the last month whose books are complete.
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
    report: 'overview',
    title: 'Finance',
    onBody: (body) =>
        _scope.sites = [for (final s in body.j('data').l('businesses')) (s.s('id') ?? '', s.s('name') ?? '')],
    children: _children,
  );

  List<Widget> _children(HrView v) {
    final d = v.body.j('data'), clients = d.j('clients'), suppliers = d.j('suppliers');
    final profit = d.j('profit'), waiting = d.j('waiting');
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
            note: 'The last month with complete books',
            value: bookPkr(profit.n('profit')),
            onTap: openProfit,
          ),
        ], empty: ''),
      ],
      if (!d.b('month_complete'))
        SalesBlock(
          RemarkBox(
            [
              '${bookMonth(_scope.monthKey)} is not complete in the books yet, so it has no profit here.',
              if (waiting.i('receipts') > 0)
                '${salesCount(waiting.i('receipts'), 'purchase')} of the last months '
                    '(${hrPkr(waiting.n('receipts_amount'))}) are not entered yet.',
              if (waiting.i('vouchers') > 0) '${salesCount(waiting.i('vouchers'), 'voucher')} not final.',
            ].join(' '),
          ),
        ),
    ];
  }
}
