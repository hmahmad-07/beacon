import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../stock_module/stock_item_view.dart';
import '../stock_module/stock_moves_view.dart';
import '../stock_module/stock_parts.dart';
import 'purchase_parts.dart';
import '../../../../core/network/api_paths.dart';

/// Everybody something was bought from in the month.
Widget purchaseSuppliersPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.suppliers,
  title: 'Suppliers',
  search: 'Search a supplier',
  children: (v) {
    final all = v.body.l('data');
    return [
      SalesFigure.of(
        v.accent,
        label: 'Bought in ${dayText('${scope.monthKey}-01', 'MMMM')}',
        value: hrPkr(v.summary.n('value')),
        note: [
          salesCount(all.length, 'supplier'),
          if (v.summary.i('new') > 0) '${v.summary.i('new')} for the first time in 12 months',
        ].join(' · '),
      ),
      const HrSearchPlace(),
      const Heading('Highest first'),
      StockRows(
        v.found(all),
        (r) => supplierTiles(scope, v, [r], v.summary.n('value') ?? 0, from: all.indexOf(r)).single,
        empty: v.search.isEmpty ? 'Nothing was bought in this month.' : 'Nobody found.',
        inset: true,
      ),
    ];
  },
  pdf: (v) => (
    facts: [('Bought', hrPkr(v.summary.n('value'))), ('Suppliers', '${v.summary.i('suppliers')}')],
    tables: [
      SalesTable(
        'Suppliers',
        const [
          SalesColumn('Name', flex: 5),
          SalesColumn('Deliveries', right: true),
          SalesColumn('Items', right: true, flex: 1.4),
          SalesColumn('Month before', right: true, flex: 2.2),
          SalesColumn('This month', right: true, flex: 2.2),
        ],
        [
          for (final r in v.body.l('data'))
            [
              plainName(r.s('name')),
              '${r.i('bills')}',
              '${r.i('items')}',
              hrMoney(r.n('before')),
              hrMoney(r.n('value')),
            ],
        ],
        total: [
          'Total',
          '',
          '',
          hrMoney(v.body.l('data').fold<num>(0, (s, r) => s + (r.n('before') ?? 0))),
          hrMoney(v.summary.n('value')),
        ],
      ),
    ],
    note: null,
  ),
);

/// One supplier: 12 months, what is bought there and who sells it for less.
Widget purchaseSupplierPage(HrScope scope, J supplier) => HrPage(
  scope: scope,
  report: Report.suppliers,
  query: {'party': supplier.s('id') ?? '-'},
  title: plainName(supplier.s('name')),
  search: 'Search an item',
  children: (v) {
    final s = v.summary;
    final cheaper = [
      for (final r in v.body.l('data'))
        if (r.has('cheaper')) r,
    ];
    return [
      SalesFigure.of(
        v.accent,
        label: 'Bought in ${dayText('${scope.monthKey}-01', 'MMMM')}',
        value: hrPkr(s.n('value')),
        note: '${hrPkr(s.n('year'))} in 12 months',
      ),
      const Heading('12 months'),
      purchaseMonths(scope, v, v.body.l('months')),
      if (cheaper.isNotEmpty) ...[
        const Heading('Others were cheaper'),
        StockRows(
          cheaper,
          (r) => AppTile(
            leading: TileIcon(CupertinoIcons.arrow_down_right, color: v.accent),
            title: plainName(r.s('name')),
            note:
                '${hrRate(r.j('cheaper').n('rate'))} at ${plainName(r.j('cheaper').s('supplier'))}, ${dayText(r.j('cheaper').s('date'), 'd MMM')}',
            value: hrRate(r.n('rate')),
            valueNote: 'here',
            onTap: () => pushHr(purchaseItemPage(scope, r)),
          ),
          empty: '',
          first: 5,
          inset: true,
        ),
      ],
      const HrSearchPlace(),
      const Heading('Items, 12 months'),
      StockRows(
        v.found(v.body.l('data')),
        (r) => AppTile(
          title: plainName(r.s('name')),
          note: '${stockQty(r)} · last price ${hrRate(r.n('rate'))}',
          noteLines: 1,
          value: hrMoney(r.n('value')),
          onTap: () => pushHr(purchaseItemPage(scope, r)),
        ),
        empty: 'Nothing found.',
        first: 15,
      ),
      const Heading('Deliveries'),
      StockRows(
        v.body.l('receipts'),
        (r) => receiptTile(scope, v, r, supplier: false),
        empty: 'Nothing was delivered.',
        first: 10,
        inset: true,
      ),
    ];
  },
  pdf: (v) => (
    facts: [
      ('This month', hrPkr(v.summary.n('value'))),
      ('12 months', hrPkr(v.summary.n('year'))),
      ('Items', '${v.summary.i('items')}'),
    ],
    tables: [
      SalesTable(
        'Items, 12 months',
        const [
          SalesColumn('Item', flex: 4.4),
          SalesColumn('Quantity', right: true, flex: 2.2),
          SalesColumn('Last price', right: true, flex: 1.8),
          SalesColumn('Cheaper at', flex: 4),
          SalesColumn('Value', right: true),
        ],
        [
          for (final r in v.body.l('data'))
            [
              plainName(r.s('name')),
              stockQty(r),
              hrRate(r.n('rate')),
              r.has('cheaper') ? '${plainName(r.j('cheaper').s('supplier'))}, ${hrRate(r.j('cheaper').n('rate'))}' : '',
              hrMoney(r.n('value')),
            ],
        ],
      ),
      SalesTable(
        'Deliveries',
        const [
          SalesColumn('Date'),
          SalesColumn('Store', flex: 4),
          SalesColumn('Items', right: true),
          SalesColumn('Value', right: true),
        ],
        [
          for (final r in v.body.l('receipts'))
            [dayText(r.s('date'), 'd MMM yyyy'), plainName(r.s('store')), '${r.i('items')}', hrMoney(r.n('value'))],
        ],
      ),
    ],
    note: null,
  ),
);

/// What became dearer and what became cheaper.
Widget purchasePricesPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.prices,
  title: 'Prices',
  search: 'Search an item',
  children: (v) {
    final d = v.body.j('data'), s = v.summary;
    return [
      SalesFigure.of(
        v.accent,
        label: 'Dearer prices cost us',
        value: hrPkr(s.n('dearer')),
        note: '${hrPkr(s.n('cheaper'))} saved on cheaper ones',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.arrow_up_right, 'Items dearer', '${s.i('up')}'),
        (CupertinoIcons.arrow_down_right, 'Items cheaper', '${s.i('down')}'),
      ]),
      const SalesBlock(
        RemarkBox('The average price of this month against the last month in which the item was bought.'),
      ),
      const HrSearchPlace(),
      for (final (title, key, empty) in const [
        ('Dearer, highest cost first', 'up', 'Nothing became dearer.'),
        ('Cheaper, highest saving first', 'down', 'Nothing became cheaper.'),
      ]) ...[
        Heading(title),
        StockRows(
          v.found(d.l(key)),
          (p) => priceTile(scope, v, p),
          empty: v.search.isEmpty ? empty : 'Nothing found.',
          first: 15,
          inset: true,
        ),
      ],
      if (d.l('check').isNotEmpty) ...[
        const Heading('Please check'),
        const SalesBlock(RemarkBox('These prices are more than 3 times apart: another unit, or a wrong price.')),
        StockRows(v.found(d.l('check')), (p) => priceTile(scope, v, p), empty: 'Nothing found.', inset: true),
      ],
    ];
  },
  pdf: (v) => (
    facts: [
      ('Dearer prices cost', hrPkr(v.summary.n('dearer'))),
      ('Cheaper prices saved', hrPkr(v.summary.n('cheaper'))),
    ],
    tables: [
      for (final (title, key) in const [('Dearer', 'up'), ('Cheaper', 'down'), ('Please check', 'check')])
        if (v.body.j('data').l(key).isNotEmpty) pricesTable(title, v.body.j('data').l(key)),
    ],
    note: 'The average price of this month against the last month in which the item was bought.',
  ),
);

/// The price of one item: 12 months, every supplier, the last purchases.
Widget purchaseItemPage(HrScope scope, J item) => HrPage(
  scope: scope,
  report: Report.prices,
  query: {'id': item.s('id') ?? ''},
  title: plainName(item.s('name')),
  children: (v) {
    final d = v.body.j('data'), change = d.j('change'), suppliers = d.l('suppliers');
    return [
      SalesFigure.of(
        v.accent,
        label: 'Last price ${perUnit(d)}',
        value: d.has('rate') ? 'PKR ${hrRate(d.n('rate'))}' : '–',
        note: d.has('rate')
            ? '${plainName(d.s('supplier'))}, ${dayText(d.s('date'), 'd MMM yyyy')}'
            : 'It was not bought in 12 months',
      ),
      if (!change.isEmpty)
        SalesBoxes.of(v.accent, [
          (
            CupertinoIcons.calendar,
            'Average in ${dayText('${change.s('before_month')}-01', 'MMM')}',
            hrRate(change.n('before')),
          ),
          (
            (change.n('percent') ?? 0) < 0 ? CupertinoIcons.arrow_down_right : CupertinoIcons.arrow_up_right,
            'In ${dayText('${scope.monthKey}-01', 'MMM')}, ${signedPercent(change.n('percent'))}',
            hrRate(change.n('rate')),
          ),
        ]),
      if (d.has('rate')) ...[
        const Heading('Average price, 12 months'),
        purchaseMonths(scope, v, d.l('months'), key: 'rate'),
        Heading(suppliers.length == 1 ? 'Supplier' : 'Suppliers, lowest price first'),
        StockRows(
          suppliers,
          (r) => AppTile(
            leading: TileIcon(CupertinoIcons.person_fill, color: v.accent),
            title: plainName(r.s('name')),
            note: '${dayText(r.s('last'), 'd MMM yyyy')} · ${stockQty(J({...r.raw, 'uom': d.s('uom')}))} in 12 months',
            noteLines: 1,
            value: hrRate(r.n('rate')),
            valueNote: 'last price',
            onTap: () => pushHr(purchaseSupplierPage(scope, J({'id': r.s('party'), 'name': r.s('name')}))),
          ),
          empty: '',
          first: 10,
          inset: true,
        ),
        const Heading('Last purchases'),
        StockRows(
          d.l('purchases'),
          (p) => AppTile(
            leading: SalesDayBadge(p.s('date') ?? '', v.accent),
            title: plainName(p.s('supplier')),
            titleLines: 1,
            note: stockQty(J({...p.raw, 'uom': d.s('uom')})),
            value: hrRate(p.n('rate')),
            valueNote: hrMoney(p.n('value')),
            onTap: () => pushHr(stockDocumentPage(storesOf(scope), p)),
          ),
          empty: '',
          first: 10,
          inset: true,
        ),
      ],
      SalesList([
        AppTile(
          leading: TileIcon(CupertinoIcons.cube_box_fill, color: v.accent),
          title: 'Stock of this item',
          note: 'How much there is, and where',
          onTap: () => pushHr(stockItemPage(storesOf(scope), item)),
        ),
      ], empty: ''),
    ];
  },
  pdf: (v) {
    final d = v.body.j('data');
    return (
      facts: [
        if (d.has('rate')) ('Last price', 'PKR ${hrRate(d.n('rate'))} ${perUnit(d)}'),
        ('Bought in 12 months', hrPkr(v.summary.n('value'))),
      ],
      tables: [
        SalesTable(
          'Suppliers',
          const [
            SalesColumn('Name', flex: 5),
            SalesColumn('Last time', flex: 2.2),
            SalesColumn('Quantity', right: true),
            SalesColumn('Average', right: true),
            SalesColumn('Last price', right: true),
          ],
          [
            for (final r in d.l('suppliers'))
              [
                plainName(r.s('name')),
                dayText(r.s('last'), 'd MMM yyyy'),
                rate(r.n('qty')),
                hrRate(r.n('average')),
                hrRate(r.n('rate')),
              ],
          ],
        ),
        SalesTable(
          'Last purchases',
          const [
            SalesColumn('Date'),
            SalesColumn('Supplier', flex: 5),
            SalesColumn('Quantity', right: true),
            SalesColumn('Price', right: true),
            SalesColumn('Value', right: true),
          ],
          [
            for (final p in d.l('purchases'))
              [
                dayText(p.s('date'), 'd MMM yyyy'),
                plainName(p.s('supplier')),
                rate(p.n('qty')),
                hrRate(p.n('rate')),
                hrMoney(p.n('value')),
              ],
          ],
        ),
      ],
      note: null,
    );
  },
);

/// The orders of the month, those still to come, and what nobody ordered yet.
Widget purchaseOrdersPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.orders,
  title: 'Orders',
  search: 'Search a supplier or number',
  children: (v) {
    final s = v.summary, waiting = v.body.l('waiting'), demands = v.body.l('demands');
    List<J> found(List<J> rows) => v.search.isEmpty
        ? rows
        : [
            for (final r in rows)
              if ('${r.s('who')} ${r.s('no')}'.toLowerCase().contains(v.search)) r,
          ];
    return [
      SalesFigure.of(
        v.accent,
        label: 'Ordered in ${dayText('${scope.monthKey}-01', 'MMMM')}',
        value: hrPkr(s.n('amount')),
        note: [
          salesCount(s.i('count'), 'order'),
          if (s.i('drafts') > 0) '${s.i('drafts')} not approved yet',
        ].join(' · '),
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.money_dollar_circle_fill, 'For cash', hrMoney(s.n('cash'))),
        (CupertinoIcons.calendar, 'On credit', hrMoney((s.n('amount') ?? 0) - (s.n('cash') ?? 0))),
      ]),
      const HrSearchPlace(),
      if (waiting.isNotEmpty) ...[
        const Heading('Still to come'),
        SalesBlock(
          RemarkBox(
            '${hrPkr(s.n('waiting_amount'))} of ${salesCount(waiting.length, 'order')} since ${dayText(s.s('since'), 'd MMMM')}.',
          ),
        ),
        StockRows(
          found(waiting),
          (o) => orderTile(scope, v, o, waiting: true),
          empty: 'Nothing found.',
          first: 10,
          inset: true,
        ),
      ],
      if (demands.isNotEmpty && v.search.isEmpty) ...[
        const Heading('Asked for, not ordered'),
        StockRows(
          demands,
          (d) => AppTile(
            leading: SalesDayBadge(d.s('date') ?? '', v.accent),
            title: plainName(d.s('name')),
            titleLines: 1,
            note: plainName(d.s('store')),
            value: stockQty(d),
            onTap: () => pushHr(purchaseItemPage(scope, d)),
          ),
          empty: '',
          first: 5,
          inset: true,
        ),
      ],
      const Heading('Orders, newest first'),
      StockRows(
        found(v.body.l('data')),
        (o) => orderTile(scope, v, o),
        empty: v.search.isEmpty ? 'No orders in this month.' : 'Nothing found.',
        inset: true,
      ),
    ];
  },
  pdf: (v) {
    SalesTable table(String title, List<J> rows) => SalesTable(
      title,
      const [
        SalesColumn('Date', flex: 1.8),
        SalesColumn('Supplier', flex: 4),
        SalesColumn('Store', flex: 3),
        SalesColumn('Terms', flex: 1.6),
        SalesColumn('To come', right: true, flex: 1.4),
        SalesColumn('Amount', right: true),
      ],
      [
        for (final o in rows)
          [
            dayText(o.s('date'), 'd MMM yyyy'),
            plainName(o.s('who')),
            plainName(o.s('store')),
            o.b('cash') ? 'Cash' : '${o.i('days')} days',
            o.i('open') == 0 ? '' : '${o.i('open')} of ${o.i('items')}',
            hrMoney(o.n('amount')),
          ],
      ],
    );
    return (
      facts: [
        ('Ordered', hrPkr(v.summary.n('amount'))),
        ('Orders', '${v.summary.i('count')}'),
        ('Still to come', hrPkr(v.summary.n('waiting_amount'))),
      ],
      tables: [
        if (v.body.l('waiting').isNotEmpty) table('Still to come', v.body.l('waiting')),
        table('Orders of the month', v.body.l('data')),
      ],
      note: 'Amounts before tax.',
    );
  },
);

/// How many suppliers were asked for a price, and whether the lowest was taken.
Widget purchaseQuotesPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.quotes,
  title: 'Quotations',
  search: 'Search an item or supplier',
  children: (v) {
    final s = v.summary;
    final rows = [
      for (final q in v.body.l('data'))
        if (v.search.isEmpty ||
            '${q.s('name')} ${q.l('offers').map((o) => o.s('supplier')).join(' ')}'.toLowerCase().contains(v.search))
          q,
    ];
    J taken(J q) => q.l('offers').where((o) => o.b('approved')).firstOrNull ?? q.l('offers').first;
    List<J> only(bool Function(J q) test) => [
      for (final q in rows)
        if (test(q)) q,
    ];
    final higher = only((q) => (q.n('more') ?? 0) >= 1), several = only((q) => q.l('offers').length > 1);
    Widget tile(J q, {bool several = false}) => AppTile(
      leading: SalesDayBadge(q.s('date') ?? '', v.accent),
      title: plainName(q.s('name')),
      titleLines: 1,
      note: several
          ? q.l('offers').map((o) => '${plainName(o.s('supplier'))} ${hrRate(o.n('rate'))}').join(' · ')
          : '${plainName(taken(q).s('supplier'))} · ${hrRate(taken(q).n('rate'))}',
      noteLines: several ? 3 : 1,
      value: hrMoney(q.n('amount')),
      valueNote: (q.n('more') ?? 0) >= 1
          ? '${hrMoney(q.n('more'))} more'
          : q.b('approved')
          ? null
          : 'waiting',
      onTap: () => pushHr(purchaseItemPage(scope, q)),
    );
    return [
      SalesFigure.of(
        v.accent,
        label: 'Items with one price only',
        value: '${s.i('one_price')} of ${s.i('items')}',
        note: '${hrPkr(s.n('one_price_amount'))} without comparing',
      ),
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.arrow_right_arrow_left, 'Prices compared', '${s.i('items') - s.i('one_price')}'),
        (CupertinoIcons.clock_fill, 'Not approved yet', '${s.i('waiting')}'),
      ]),
      const HrSearchPlace(),
      if (higher.isNotEmpty) ...[
        const Heading('The lowest was not taken'),
        StockRows(higher, (q) => tile(q, several: true), empty: '', first: 10, inset: true),
      ],
      if (several.length > higher.length) ...[
        const Heading('Prices compared'),
        StockRows(
          [
            for (final q in several)
              if ((q.n('more') ?? 0) < 1) q,
          ],
          (q) => tile(q, several: true),
          empty: '',
          first: 10,
          inset: true,
        ),
      ],
      const Heading('One price only, highest first'),
      StockRows(
        only((q) => q.l('offers').length == 1),
        tile,
        empty: v.search.isEmpty ? 'None in this month.' : 'Nothing found.',
        first: 15,
        inset: true,
      ),
    ];
  },
  pdf: (v) => (
    facts: [
      ('Items quoted', '${v.summary.i('items')}'),
      ('With one price only', '${v.summary.i('one_price')}'),
      ('Paid above the lowest', hrPkr(v.summary.n('more'))),
    ],
    tables: [
      SalesTable(
        'Items',
        const [
          SalesColumn('Date', flex: 1.8),
          SalesColumn('Item', flex: 4),
          SalesColumn('Offers', flex: 5),
          SalesColumn('Amount', right: true),
        ],
        [
          for (final q in v.body.l('data'))
            [
              dayText(q.s('date'), 'd MMM yyyy'),
              plainName(q.s('name')),
              q
                  .l('offers')
                  .map(
                    (o) => '${plainName(o.s('supplier'))} ${hrRate(o.n('rate'))}${o.b('approved') ? ' (taken)' : ''}',
                  )
                  .join(', '),
              hrMoney(q.n('amount')),
            ],
        ],
      ),
    ],
    note: null,
  ),
);
