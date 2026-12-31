import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_frame.dart';
import 'stock_lists.dart';
import 'stock_moves_view.dart';
import 'stock_parts.dart';

/// First page of Inventory: what the stock is worth, what came in and went
/// out, the latest documents, each store, and where to look further.
class StockHubView extends StatefulWidget {
  const StockHubView({super.key});

  @override
  State<StockHubView> createState() => _StockHubViewState();
}

class _StockHubViewState extends State<StockHubView> {
  final _scope = StoreScope();

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HrPage(
    scope: _scope,
    report: 'overview',
    title: 'Inventory',
    onBody: (body) => _scope.sites = [for (final s in body.j('data').l('stores')) (s.s('id') ?? '', s.s('name') ?? '')],
    children: _children,
  );

  List<Widget> _children(HrView v) {
    final d = v.body.j('data'), stock = d.j('stock'), moves = d.j('moves'), orders = d.j('orders');
    final month = dayText('${_scope.monthKey}-01', 'MMM'), monthName = dayText('${_scope.monthKey}-01', 'MMMM');
    // What moved between stores leaves the total as it is, but not one store's.
    final moved = (moves.n('moved_in') ?? 0) - (moves.n('moved_out') ?? 0);
    Widget row(IconData icon, String title, String note, Widget Function() page) => AppTile(
      leading: TileIcon(icon, color: v.accent),
      title: title,
      note: note,
      onTap: () => pushHr(page()),
    );
    return [
      SalesFigure.of(
        v.accent,
        label: 'Stock value ${stockWhen(_scope)}',
        value: stockPkr(stock.n('value')),
        note: '${stockPkr(stock.n('opening'))} at the start of $monthName',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.cart_fill, 'Purchased in $month', hrMoney(moves.n('bought'))),
        (
          CupertinoIcons.arrow_up_right,
          'Used and sold in $month',
          hrMoney((moves.n('used') ?? 0) + (moves.n('sold') ?? 0)),
        ),
        (CupertinoIcons.cube_box_fill, 'Items in stock', hrMoney(stock.i('in_stock'))),
        (CupertinoIcons.exclamationmark_triangle_fill, 'Items below zero', hrMoney(stock.i('below_zero'))),
      ]),
      Heading('Latest movements', onMore: () => pushHr(stockDaysPage(_scope))),
      SalesList([
        for (final x in d.l('latest').take(3)) stockDocumentTile(_scope, v, x, day: true),
      ], empty: 'Nothing moved in the last 7 days.'),
      const Heading('Inventory'),
      SalesBlock(
        MenuGrid(accent: v.accent, [
          MenuTile(CupertinoIcons.cube_box_fill, 'Stock', 'Every item and its value', () => stockBalancePage(_scope)),
          MenuTile(CupertinoIcons.calendar, 'Daily movement', 'In and out, every day', () => stockDaysPage(_scope)),
          MenuTile(
            CupertinoIcons.cart_fill,
            'Purchases',
            'Suppliers, items, 12 months',
            () => stockFlowPage(_scope, 'bought'),
          ),
          MenuTile(
            CupertinoIcons.arrow_up_right,
            'Used and sold',
            'Where the stock went',
            () => stockFlowPage(_scope, 'used'),
          ),
          MenuTile(
            CupertinoIcons.doc_text_fill,
            'Purchase orders',
            orders.i('waiting') == 0 ? 'Ordered and received' : '${orders.i('waiting')} not all received',
            () => stockRecordsPage(_scope, 'purchase_orders'),
          ),
          MenuTile(
            CupertinoIcons.checkmark_shield_fill,
            'To check',
            'What does not fit in the ERP',
            () => stockCheckPage(_scope),
          ),
        ]),
      ),
      Heading('How $monthName adds up'),
      SalesList(
        [
          AppTile(title: 'Stock at the start', value: stockPkr(stock.n('opening')), quiet: true),
          for (final (key, name, adds) in stockGroups)
            if ((moves.n(key) ?? 0) != 0)
              AppTile(title: name, value: '${adds ? '+' : '–'} ${hrMoney(moves.n(key))}', quiet: true),
          if (moved.abs() >= 1)
            AppTile(
              title: _scope.site == null ? 'Between stores, different rates' : 'Moved between stores',
              value: '${moved < 0 ? '–' : '+'} ${hrMoney(moved.abs())}',
              quiet: true,
            ),
          AppTile(title: 'Stock ${stockWhen(_scope)}', value: stockPkr(stock.n('value'))),
        ],
        empty: '',
        inset: false,
      ),
      if (_scope.site == null) ...[
        const Heading('Stores'),
        SalesList(stockShares(v.accent, d.l('stores'), onTap: (s) => _scope.site = s.s('id')), empty: 'No stores.'),
      ],
      const Heading('Other documents'),
      SalesList([
        row(
          CupertinoIcons.hammer_fill,
          'Production',
          'What was made and from what',
          () => stockRecordsPage(_scope, 'production'),
        ),
        row(
          CupertinoIcons.arrow_right_arrow_left,
          'Transfers',
          'From one store to another',
          () => stockRecordsPage(_scope, 'transfers'),
        ),
        row(
          CupertinoIcons.square_list_fill,
          'Demands',
          'What the stores asked to buy',
          () => stockRecordsPage(_scope, 'demands'),
        ),
        row(
          CupertinoIcons.tray_arrow_up_fill,
          'Requests',
          'What was asked from the stores',
          () => stockRecordsPage(_scope, 'requests'),
        ),
        row(
          CupertinoIcons.arrow_uturn_right,
          'Returned to suppliers',
          'Goods sent back',
          () => stockRecordsPage(_scope, 'supplier_returns'),
        ),
        row(
          CupertinoIcons.checkmark_rectangle_fill,
          'Stock counts',
          'Counted by hand, against the ERP',
          () => stockRecordsPage(_scope, 'counts'),
        ),
        row(CupertinoIcons.hourglass, 'Expiry dates', 'Expired or soon to expire', () => stockExpiryPage(_scope)),
      ], empty: ''),
    ];
  }
}
