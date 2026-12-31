import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import 'stock_item_view.dart';
import 'stock_moves_view.dart';
import 'stock_parts.dart';

/// Every item with its stock, or those of one [type].
Widget stockBalancePage(HrScope scope, {String? type}) {
  List<J> items(HrView v) => [
    for (final r in v.body.l('data'))
      if (type == null || r.s('type') == type) r,
  ];
  double value(List<J> rows) => rows.fold(0, (s, r) => s + (r.n('value') ?? 0));
  return HrPage(
    scope: scope,
    report: 'balance',
    title: type == null ? 'Stock' : plainName(type),
    search: 'Search an item',
    children: (v) {
      final all = items(v),
          held = [
            for (final r in all)
              if (r.n('qty') != 0) r,
          ];
      return [
        SalesFigure.of(
          v.accent,
          label: 'Stock value ${stockWhen(scope)}',
          value: stockPkr(value(all)),
          note: '${salesCount(all.where((r) => r.i('stores') > 0).length, 'item')} in stock',
        ),
        if (type == null) ...[
          const Heading('What it is'),
          SalesList(
            stockShares(v.accent, v.summary.l('types'), onTap: (t) => pushHr(stockBalancePage(scope, type: t.s('id')))),
            empty: 'No stock.',
          ),
        ],
        const HrSearchPlace(),
        const Heading('Items, highest value first'),
        StockRows(
          v.found(v.search.isEmpty ? held : all),
          (r) => stockItemTile(
            scope,
            r,
            note: scope.site != null
                ? (type == null ? plainName(r.s('type')) : null)
                : r.i('stores') == 0
                ? 'Not in stock'
                : 'In ${salesCount(r.i('stores'), 'store')}',
          ),
          empty: v.search.isEmpty ? 'No stock.' : 'Nothing found.',
        ),
      ];
    },
    pdf: (v) {
      final rows = items(v);
      return (
        facts: [
          ('Stock value', stockPkr(value(rows))),
          ('Items in stock', '${rows.where((r) => r.i('stores') > 0).length}'),
        ],
        tables: [
          SalesTable(
            'Items',
            const [
              SalesColumn('Item', flex: 5),
              SalesColumn('Type', flex: 3),
              SalesColumn('Quantity', right: true),
              SalesColumn('Unit', flex: 1.2),
              SalesColumn('Value', right: true),
            ],
            [
              for (final r in rows)
                if (r.n('qty') != 0)
                  [
                    plainName(r.s('name')),
                    plainName(r.s('type')),
                    stockQty(J({'qty': r.n('qty')})),
                    stockUnit(r.s('uom')) ?? '',
                    hrMoney(r.n('value')),
                  ],
            ],
          ),
        ],
        note: 'Value: every document at the rate written on it in the ERP.',
      );
    },
  );
}

/// What the ERP itself has not right: stock below zero, and value without
/// stock.
Widget stockCheckPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'balance',
  title: 'To check',
  children: (v) {
    final check = v.body.j('check'), below = check.l('below'), left = check.l('leftover');
    Widget tile(J r) => stockItemTile(scope, r, note: scope.site == null ? scope.nameOf(r.s('store_id') ?? '') : null);
    return [
      SalesFigure.of(
        v.accent,
        label: 'To check in the ERP',
        value: hrMoney(below.length + left.length),
        note: '${below.length} below zero · ${left.length} with a value but no stock',
      ),
      const Heading('Below zero'),
      const SalesBlock(
        RemarkBox(
          'More was issued from the store than the ERP says it received, for example because a receipt was not entered.',
        ),
      ),
      StockRows(below, tile, empty: 'Nothing is below zero.', first: 15),
      const Heading('Value but no stock'),
      const SalesBlock(
        RemarkBox('Nothing is left of these items, but they were issued at another rate than they were bought.'),
      ),
      StockRows(left, tile, empty: 'Every item without stock has no value.', first: 15),
    ];
  },
  pdf: (v) {
    SalesTable table(String title, List<J> rows) => SalesTable(
      title,
      const [
        SalesColumn('Item', flex: 5),
        SalesColumn('Store', flex: 3),
        SalesColumn('Quantity', right: true),
        SalesColumn('Value', right: true),
      ],
      [
        for (final r in rows)
          [plainName(r.s('name')), scope.nameOf(r.s('store_id') ?? ''), stockQty(r), hrMoney(r.n('value'))],
      ],
    );
    final c = v.body.j('check');
    return (
      facts: [('Below zero', '${c.l('below').length}'), ('Value but no stock', '${c.l('leftover').length}')],
      tables: [table('Below zero', c.l('below')), table('Value but no stock', c.l('leftover'))],
      note: null,
    );
  },
);

/// Batches with an expiry date that is near or past.
Widget stockExpiryPage(HrScope scope) => HrPage(
  scope: scope,
  report: 'expiring',
  title: 'Expiry dates',
  byMonth: false,
  children: (v) {
    final s = v.summary, rows = v.body.l('data');
    Widget tile(J r) => AppTile(
      leading: SalesDayBadge(r.s('expires') ?? '', v.accent),
      title: plainName(r.s('name')),
      note: [if (scope.site == null) plainName(r.s('store')), '${stockQty(r, 'stock')} in stock'].join(' · '),
      value: stockQty(r, 'received'),
      valueNote: 'received',
      onTap: () => pushHr(stockItemPage(scope, r)),
    );
    return [
      SalesFigure.of(
        v.accent,
        label: 'Expire in the next ${s.i('days')} days',
        value: '${s.i('soon')}',
        note: '${s.i('past')} expired in the last 60 days, of items still in stock',
      ),
      SalesBlock(
        RemarkBox(
          'Only ${hrMoney(s.i('dated'))} of ${hrMoney(s.i('lines'))} receipts in the ERP have an expiry date, '
          'so this list is not complete. It cannot say whether what is left is of this batch.',
        ),
      ),
      const Heading('Expired'),
      StockRows(
        [
          for (final r in rows.reversed)
            if (r.b('past')) r,
        ],
        tile,
        empty: 'Nothing expired.',
        inset: true,
      ),
      const Heading('Soon'),
      StockRows(
        [
          for (final r in rows)
            if (!r.b('past')) r,
        ],
        tile,
        empty: 'Nothing expires soon.',
        inset: true,
      ),
    ];
  },
  pdf: (v) => (
    facts: [('Expired', '${v.summary.i('past')}'), ('Soon', '${v.summary.i('soon')}')],
    tables: [
      SalesTable(
        'Expiry dates',
        const [
          SalesColumn('Expires'),
          SalesColumn('Item', flex: 5),
          SalesColumn('Store', flex: 3),
          SalesColumn('Received', right: true),
          SalesColumn('In stock', right: true),
        ],
        [
          for (final r in v.body.l('data'))
            [
              dayText(r.s('expires'), 'd MMM yyyy'),
              plainName(r.s('name')),
              plainName(r.s('store')),
              stockQty(r, 'received'),
              stockQty(r, 'stock'),
            ],
        ],
      ),
    ],
    note: null,
  ),
);

/// Title, label of the figure, what one is called, and what is said when
/// there is none.
const _records = {
  'purchase_orders': ('Purchase orders', 'Ordered', 'order', 'No purchase orders in this month.'),
  'demands': ('Demands', 'Demands of the stores', 'demand', 'No demands in this month.'),
  'requests': ('Requests', 'Requests to the stores', 'request', 'No requests in this month.'),
  'production': ('Production', 'Production documents', 'document', 'No production in this month.'),
  'transfers': ('Transfers', 'Moved between stores', 'transfer', 'No transfers in this month.'),
  'supplier_returns': ('Returned to suppliers', 'Sent back', 'return', 'Nothing was sent back in this month.'),
  'counts': ('Stock counts', 'Stock counts', 'count', 'No stock counts in the ERP.'),
};

/// One kind of the ERP's store documents.
Widget stockRecordsPage(HrScope scope, String kind) {
  final (title, label, one, empty) = _records[kind]!;
  final money = const {'purchase_orders', 'transfers', 'supplier_returns'}.contains(kind);
  final orders = kind == 'purchase_orders', counts = kind == 'counts';
  String who(J r) => plainName(r.s(kind == 'transfers' ? 'store' : 'who') ?? r.s('store') ?? 'No name');
  String note(J r) => [
    if (kind == 'transfers') 'to ${plainName(r.s('who'))}',
    if (scope.site == null && r.s('store') != r.s('who') && kind != 'transfers') plainName(r.s('store')),
    kind == 'production' ? 'from ${salesCount(r.i('items'), 'material')}' : salesCount(r.i('items'), 'item'),
    if (!r.b('final')) 'not final',
  ].join(' · ');
  return HrPage(
    scope: scope,
    report: 'records',
    query: {'kind': kind},
    title: title,
    byMonth: !counts,
    search: 'Search a name or number',
    children: (v) {
      final s = v.summary;
      final rows = [
        for (final r in v.body.l('data'))
          if (v.search.isEmpty || '${r.s('who')} ${r.s('store')} ${r.s('no')}'.toLowerCase().contains(v.search)) r,
      ];
      return [
        SalesFigure.of(
          v.accent,
          label: label,
          value: money ? hrPkr(s.n('amount')) : hrMoney(s.i('count')),
          note: [
            if (money) salesCount(s.i('count'), one),
            if (counts) '${hrMoney(s.i('open'))} of ${hrMoney(s.i('items'))} lines did not match the ERP',
            if (!money && !counts) '${hrMoney(s.i('items'))} lines',
            if (s.i('not_final') > 0) '${s.i('not_final')} not final',
          ].join(' · '),
        ),
        if (orders)
          SalesBoxes.of(v.accent, [
            (CupertinoIcons.checkmark_circle_fill, 'All received', '${s.i('count') - s.i('open_documents')}'),
            (CupertinoIcons.clock_fill, 'Not all received', '${s.i('open_documents')}'),
          ]),
        const HrSearchPlace(),
        const Heading('Newest first'),
        StockRows(
          rows,
          (r) => AppTile(
            leading: SalesDayBadge(r.s('date') ?? '', v.accent),
            title: who(r),
            titleLines: 1,
            note: note(r),
            noteLines: 1,
            value: money
                ? hrMoney(r.n('amount'))
                : counts
                ? '${r.i('open')}'
                : r.has('qty')
                ? stockQty(r)
                : null,
            valueNote: orders && r.i('open') > 0
                ? '${r.i('open')} to come'
                : counts
                ? 'different'
                : kind == 'production'
                ? 'made'
                : null,
            onTap: () => pushHr(stockRecordPage(scope, kind, r, title: who(r), note: note(r))),
          ),
          empty: v.search.isEmpty ? empty : 'Nothing found.',
          inset: true,
        ),
      ];
    },
    pdf: (v) => (
      facts: [
        ('Documents', '${v.summary.i('count')}'),
        if (money) ('Amount', hrPkr(v.summary.n('amount'))),
        if (orders) ('Not all received', '${v.summary.i('open_documents')}'),
      ],
      tables: [
        SalesTable(
          title,
          [
            const SalesColumn('Date'),
            const SalesColumn('Number', flex: 2.4),
            const SalesColumn('Name', flex: 4),
            const SalesColumn('Details', flex: 4),
            if (money) const SalesColumn('Amount', right: true),
          ],
          [
            for (final r in v.body.l('data'))
              [dayText(r.s('date'), 'd MMM yyyy'), r.s('no') ?? '', who(r), note(r), if (money) hrMoney(r.n('amount'))],
          ],
        ),
      ],
      note: orders ? 'Amounts before tax.' : null,
    ),
  );
}
