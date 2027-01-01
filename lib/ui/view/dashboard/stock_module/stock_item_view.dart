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
import 'stock_moves_view.dart';
import 'stock_parts.dart';
import '../../../../core/network/api_paths.dart';

/// One item: how much there is and where, what was paid for it, and what
/// came and went.
Widget stockItemPage(HrScope scope, J item) => HrPage(
  scope: scope,
  report: Report.itemCard,
  query: {'id': item.s('id') ?? ''},
  title: plainName(item.s('name') ?? 'Item'),
  byMonth: false,
  children: (v) {
    final d = v.body.j('data'), bought = d.l('purchases');
    final last = bought.firstOrNull;
    // The purchase before the last one that had another rate.
    final before = bought.skip(1).where((p) => p.n('rate') != last?.n('rate')).firstOrNull;
    final uom = stockUnit(d.s('uom')) ?? 'piece';
    J unit(J row) => J({'uom': d.s('uom'), 'qty': row.n('qty')});
    return [
      SalesFigure.of(
        v.accent,
        label: 'In stock now',
        value: stockQty(d),
        note: [
          if (d.has('type')) plainName(d.s('type')),
          'worth ${stockPkr(d.n('value'))}',
          if (!d.b('active')) 'not active',
        ].join(' · '),
      ),
      if (last != null)
        SalesBoxes.of(v.accent, [
          (CupertinoIcons.tag_fill, 'Last price per $uom', 'PKR ${hrRate(last.n('rate'))}'),
          (
            CupertinoIcons.arrow_right_arrow_left,
            before == null ? 'Price before' : 'Price on ${dayText(before.s('date'), 'd MMM yy')}',
            before == null ? 'The same' : 'PKR ${hrRate(before.n('rate'))}',
          ),
        ]),
      const Heading('Where it is'),
      SalesList(
        [
          for (final s in d.l('stores'))
            AppTile(title: plainName(s.s('name')), value: stockQty(unit(s)), valueNote: stockPkr(s.n('value'))),
        ],
        empty: 'It was never in this store.',
        inset: false,
      ),
      const Heading('Went out, 12 months'),
      SalesChartCard.of(v.accent, [
        for (final m in d.l('months').reversed)
          SalesBar(
            label: dayText('${m.s('month')}-01', 'MMM'),
            value: (m.n('out') ?? 0).toDouble(),
            highlight: m.s('month') == isoMonth(pkToday()),
          ),
      ]),
      const Heading('Last purchases'),
      StockRows(
        bought,
        (p) => AppTile(
          leading: SalesDayBadge(p.s('date') ?? '', v.accent),
          title: plainName(p.s('supplier')),
          titleLines: 1,
          note: stockQty(unit(p)),
          value: 'PKR ${hrRate(p.n('rate'))}',
          valueNote: 'per $uom',
          onTap: () => pushHr(stockDocumentPage(scope, _ofLine(p))),
        ),
        empty: 'It was never bought.',
        first: 5,
        inset: true,
      ),
      const Heading('Latest movements'),
      StockRows(
        d.l('moves'),
        (m) => AppTile(
          leading: SalesDayBadge(m.s('date') ?? '', v.accent),
          title: m.s('kind') ?? '',
          titleLines: 1,
          note: plainName(m.s('store')),
          value: '${m.b('in') ? '+' : '–'} ${stockQty(unit(m))}',
          valueNote: hrMoney(m.n('value')),
          onTap: () => pushHr(stockDocumentPage(scope, _ofLine(m))),
        ),
        empty: 'Nothing moved.',
        first: 10,
        inset: true,
      ),
    ];
  },
  pdf: (v) {
    final d = v.body.j('data');
    return (
      facts: [
        ('In stock', stockQty(d)),
        ('Value', stockPkr(d.n('value'))),
        if (d.l('purchases').isNotEmpty) ('Last price', 'PKR ${hrRate(d.l('purchases').first.n('rate'))}'),
      ],
      tables: [
        SalesTable(
          'Where it is',
          const [
            SalesColumn('Store', flex: 5),
            SalesColumn('Quantity', right: true),
            SalesColumn('Value', right: true),
          ],
          [
            for (final s in d.l('stores')) [plainName(s.s('name')), stockQty(s), hrMoney(s.n('value'))],
          ],
        ),
        SalesTable(
          'Last purchases',
          const [
            SalesColumn('Date'),
            SalesColumn('Supplier', flex: 4),
            SalesColumn('Quantity', right: true),
            SalesColumn('Rate', right: true),
          ],
          [
            for (final p in d.l('purchases'))
              [dayText(p.s('date'), 'd MMM yyyy'), plainName(p.s('supplier')), stockQty(p), hrRate(p.n('rate'))],
          ],
        ),
        SalesTable(
          'Latest movements',
          const [
            SalesColumn('Date'),
            SalesColumn('Kind', flex: 3),
            SalesColumn('Store', flex: 3),
            SalesColumn('In', right: true),
            SalesColumn('Out', right: true),
          ],
          [
            for (final m in d.l('moves'))
              [
                dayText(m.s('date'), 'd MMM yyyy'),
                m.s('kind') ?? '',
                plainName(m.s('store')),
                m.b('in') ? stockQty(m) : '',
                m.b('in') ? '' : stockQty(m),
              ],
          ],
        ),
      ],
      note: null,
    );
  },
);

/// The document of a line of an item's page: "P|1204567|2026-12-30|2".
J _ofLine(J line) => J({'doc': line.s('doc'), 'no': (line.s('doc') ?? '').split('|').elementAtOrNull(1)});
