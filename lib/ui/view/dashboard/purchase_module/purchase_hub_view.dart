import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/charts.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_frame.dart';
import 'purchase_lists.dart';
import 'purchase_parts.dart';
import '../../../../core/network/api_paths.dart';

/// First page of Purchasing: what was bought, whether prices rose, from whom,
/// and where to look further.
class PurchaseHubView extends StatefulWidget {
  const PurchaseHubView({super.key});

  @override
  State<PurchaseHubView> createState() => _PurchaseHubViewState();
}

class _PurchaseHubViewState extends State<PurchaseHubView> {
  final _scope = PurchaseScope();

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HrPage(
    scope: _scope,
    report: Report.overview,
    title: 'Purchasing',
    onBody: (body) =>
        _scope.sites = [for (final s in body.j('data').l('businesses')) (s.s('id') ?? '', s.s('name') ?? '')],
    children: _children,
  );

  List<Widget> _children(HrView v) {
    final d = v.body.j('data'), s = v.summary, prices = s.j('prices'), quotes = s.j('quotes');
    final dearer = d.l('dearer'), suppliers = d.l('suppliers'), parts = d.l('parts'), latest = d.l('latest');
    return [
      SalesFigure.of(
        v.accent,
        label: 'Bought in ${dayText('${_scope.monthKey}-01', 'MMMM')}',
        value: hrPkr(s.n('value')),
        note: _against(s),
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.cube_box_fill, 'Deliveries', hrMoney(s.n('bills'))),
        (CupertinoIcons.person_2_fill, 'Suppliers', hrMoney(s.n('suppliers'))),
        (CupertinoIcons.arrow_up_right, 'Higher prices cost', hrMoney(prices.n('dearer'))),
        (CupertinoIcons.arrow_down_right, 'Lower prices saved', hrMoney(prices.n('cheaper'))),
      ]),
      const Heading('What we bought', note: '12 months'),
      purchaseMonths(_scope, v, d.l('months')),
      if (suppliers.length > 1) ...[
        Heading('Who we buy from', onMore: () => pushHr(purchaseSuppliersPage(_scope))),
        ParcCard(
          child: RingChart(
            center: hrMoney(s.n('suppliers')),
            note: 'suppliers',
            parts: ringParts(
              [for (final x in suppliers) (plainName(x.s('name')), (x.n('value') ?? 0).toDouble())],
              hrMoney,
              total: (s.n('value') ?? 0).toDouble(),
            ),
          ),
        ),
      ],
      if (dearer.isNotEmpty) ...[
        Heading('What became dearer', onMore: () => pushHr(purchasePricesPage(_scope))),
        SalesList([for (final p in dearer) priceTile(_scope, v, p)], empty: ''),
      ],
      const Heading('Purchasing'),
      SalesBlock(
        MenuGrid(accent: v.accent, [
          MenuTile(CupertinoIcons.person_2_fill, 'Suppliers', 'Who we buy from', () => purchaseSuppliersPage(_scope)),
          MenuTile(
            CupertinoIcons.tag_fill,
            'Prices',
            '${prices.i('up')} dearer, ${prices.i('down')} cheaper',
            () => purchasePricesPage(_scope),
          ),
          MenuTile(
            CupertinoIcons.doc_text_fill,
            'Orders',
            s.i('open_orders') == 0 ? 'Ordered and received' : '${s.i('open_orders')} still to come',
            () => purchaseOrdersPage(_scope),
          ),
          MenuTile(
            CupertinoIcons.square_list_fill,
            'Quotations',
            quotes.i('items') == 0 ? 'Prices offered to us' : '${quotes.i('one_price')} with one price only',
            () => purchaseQuotesPage(_scope),
          ),
        ]),
      ),
      if (suppliers.isNotEmpty) ...[
        Heading('Largest suppliers', onMore: () => pushHr(purchaseSuppliersPage(_scope))),
        SalesList(supplierTiles(_scope, v, suppliers, s.n('value') ?? 0), empty: ''),
      ],
      if (_scope.site == null && parts.length > 1) ...[
        const Heading('Businesses'),
        SalesList([
          for (final (i, p) in parts.indexed)
            SalesShareTile.of(
              v.accent,
              place: i + 1,
              name: _scope.nameOf(p.s('id') ?? '', p.s('name')),
              amount: (p.n('value') ?? 0).toDouble(),
              share: (s.n('value') ?? 0) <= 0 ? 0 : p.n('value')! / s.n('value')!,
              shareText: percentOf(p.n('value'), s.n('value')),
              onTap: () => _scope.site = p.s('id'),
            ),
        ], empty: ''),
      ],
      const Heading('Latest deliveries'),
      SalesList([for (final r in latest) receiptTile(_scope, v, r)], empty: 'Nothing was delivered.'),
    ];
  }

  /// "12.4% more than in November", or than in the same days of it.
  String _against(J s) {
    final now = s.n('value') ?? 0, before = s.n('before') ?? 0;
    final month = dayText(s.s('before_from'), 'MMMM');
    if (now == 0) return 'Nothing bought yet';
    if (before <= 0) return salesCount(s.i('items'), 'item');
    final change = 100 * (now - before) / before;
    final than = s.b('running') ? '1 to ${dayText(s.s('before_to'), 'd MMMM')}' : month;
    return change.abs() < .05
        ? 'The same as in $than'
        : '${change.abs().toStringAsFixed(1)}% ${change > 0 ? 'more' : 'less'} than ${s.b('running') ? '' : 'in '}$than';
  }
}
