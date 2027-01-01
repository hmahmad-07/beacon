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
import 'stock_parts.dart';
import '../../../../core/network/api_paths.dart';

double _sum(J row, List<String> groups) => groups.fold(0, (s, g) => s + (row.n(g) ?? 0));

const _in = ['bought', 'made', 'returned', 'other_in'], _out = ['used', 'sold', 'sent_back', 'other_out'];

/// In and out of a day or a month. Between stores counts only for one store.
(double, double) _inOut(HrScope scope, J row) => (
  _sum(row, [..._in, if (scope.site != null) 'moved_in']),
  _sum(row, [..._out, if (scope.site != null) 'moved_out']),
);

/// A month of movements, day by day.
Widget stockDaysPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.days,
  title: 'Daily movement',
  children: (v) {
    final (came, went) = _inOut(scope, v.summary);
    final days = v.body.l('data'), today = isoDay(pkToday());
    return [
      SalesFigure.of(v.accent, label: 'Came in', value: hrPkr(came), note: '${hrPkr(went)} went out'),
      if (days.length > 1) ...[
        const Heading('Went out, day by day'),
        SalesChartCard.of(v.accent, [
          for (final d in days.reversed)
            SalesBar(
              label: salesDayKeyLabel(d.s('date') ?? ''),
              value: _inOut(scope, d).$2,
              highlight: d.s('date') == today,
            ),
        ]),
      ],
      const Heading('Every day'),
      SalesList([
        for (final d in days)
          AppTile(
            leading: SalesDayBadge(d.s('date') ?? '', v.accent),
            title: d.s('date') == today ? 'Today' : salesWeekday(d.s('date') ?? ''),
            titleLines: 1,
            note: salesCount(d.i('documents'), 'document'),
            value: '+ ${hrMoney(_inOut(scope, d).$1)}',
            valueNote: '– ${hrMoney(_inOut(scope, d).$2)}',
            onTap: () => pushHr(stockDayPage(scope, DateTime.parse(d.s('date')!))),
          ),
      ], empty: 'Nothing moved in this month.'),
      const Heading('Kinds of movement'),
      SalesList([
        for (final k in v.body.l('kinds'))
          AppTile(
            leading: TileIcon(stockIcon(k.s('group')), color: v.accent),
            title: k.s('name') ?? '',
            note: salesCount(k.i('documents'), 'document'),
            value: hrMoney(k.n('value')),
            valueNote: k.b('in') ? 'in' : 'out',
          ),
      ], empty: 'Nothing moved in this month.'),
    ];
  },
  pdf: (v) {
    final (came, went) = _inOut(scope, v.summary);
    return (
      facts: [('Came in', hrPkr(came)), ('Went out', hrPkr(went))],
      tables: [
        SalesTable(
          'Every day',
          const [
            SalesColumn('Date', flex: 3),
            SalesColumn('Documents', right: true),
            SalesColumn('Purchased', right: true),
            SalesColumn('Made', right: true),
            SalesColumn('Used and sold', right: true),
            SalesColumn('Other in', right: true),
            SalesColumn('Other out', right: true),
          ],
          [
            for (final d in v.body.l('data'))
              [
                dayText(d.s('date')),
                '${d.i('documents')}',
                hrMoney(d.n('bought')),
                hrMoney(d.n('made')),
                hrMoney(_sum(d, ['used', 'sold'])),
                hrMoney(_sum(d, ['returned', 'other_in', if (scope.site != null) 'moved_in'])),
                hrMoney(_sum(d, ['sent_back', 'other_out', if (scope.site != null) 'moved_out'])),
              ],
          ],
        ),
        SalesTable(
          'Kinds of movement',
          const [
            SalesColumn('Kind', flex: 4),
            SalesColumn('Documents', right: true),
            SalesColumn('Value', right: true),
          ],
          [
            for (final k in v.body.l('kinds')) [k.s('name') ?? '', '${k.i('documents')}', hrMoney(k.n('value'))],
          ],
        ),
      ],
      note: null,
    );
  },
);

/// The documents of one day.
Widget stockDayPage(HrScope scope, DateTime day) {
  List<J> between(HrView v) => [
    for (final d in v.body.l('data'))
      // Both sides of a transfer are here; for all stores together one is enough.
      if (d.s('group') == 'moved_in' || (scope.site != null && d.s('group') == 'moved_out')) d,
  ];
  List<J> side(HrView v, bool came) => [
    for (final d in v.body.l('data'))
      if (d.b('in') == came && !(d.s('group') ?? '').startsWith('moved')) d,
  ];
  return HrPage(
    scope: scope,
    report: Report.days,
    title: 'Movement of a day',
    day: day,
    children: (v) {
      final (came, went) = _inOut(scope, v.summary);
      return [
        SalesFigure.of(v.accent, label: 'Came in', value: hrPkr(came), note: '${hrPkr(went)} went out'),
        for (final (title, rows, empty) in [
          ('Came in', side(v, true), 'Nothing came in on this day.'),
          ('Went out', side(v, false), 'Nothing went out on this day.'),
          if (between(v).isNotEmpty) ('Moved between stores', between(v), ''),
        ]) ...[Heading(title), StockRows(rows, (d) => stockDocumentTile(scope, v, d), empty: empty, inset: true)],
      ];
    },
    pdf: (v) {
      final (came, went) = _inOut(scope, v.summary);
      return (
        facts: [('Came in', hrPkr(came)), ('Went out', hrPkr(went))],
        tables: [
          for (final (title, rows) in [
            ('Came in', side(v, true)),
            ('Went out', side(v, false)),
            ('Moved between stores', between(v)),
          ])
            if (rows.isNotEmpty)
              SalesTable(
                title,
                const [
                  SalesColumn('Number'),
                  SalesColumn('Kind', flex: 3),
                  SalesColumn('Store', flex: 3),
                  SalesColumn('From or to', flex: 3),
                  SalesColumn('Items', right: true),
                  SalesColumn('Value', right: true),
                ],
                [
                  for (final d in rows)
                    [
                      d.s('no') ?? '',
                      d.s('kind') ?? '',
                      plainName(d.s('store')),
                      plainName(d.s('party')),
                      '${d.i('items')}',
                      hrMoney(d.n('value')),
                    ],
                ],
              ),
        ],
        note: null,
      );
    },
  );
}

/// The lines of one document of the stock.
Widget stockDocumentPage(HrScope scope, J document) => HrPage(
  scope: scope,
  report: Report.document,
  query: {'doc': document.s('doc') ?? ''},
  title: 'Document ${document.s('no') ?? ''}'.trim(),
  byMonth: false,
  bySite: false,
  children: (v) {
    final d = v.body.j('document');
    return [
      SalesFigure.of(
        v.accent,
        label: d.s('kind') ?? 'Value',
        value: hrPkr(d.n('value')),
        note: [
          dayText(d.s('date'), 'd MMM yyyy'),
          plainName(d.s('store')),
          if (d.has('party')) plainName(d.s('party')),
        ].join(' · '),
      ),
      Heading(salesCount(v.body.l('data').length, 'line')),
      StockRows(
        v.body.l('data'),
        (r) => stockItemTile(scope, r, note: 'Rate ${hrRate(r.n('rate'))}'),
        empty: 'No lines.',
      ),
    ];
  },
);

/// "1,250" or "12.50"
String hrRate(num? v) => (v ?? 0) == (v ?? 0).round() ? hrMoney(v) : (v ?? 0).toStringAsFixed(2);

/// The lines of another document: an order, a demand, a count.
Widget stockRecordPage(HrScope scope, String kind, J record, {required String title, required String note}) => HrPage(
  scope: scope,
  report: Report.document,
  query: {'kind': kind, 'no': record.s('no') ?? ''},
  title: record.s('no') ?? 'Document',
  byMonth: false,
  bySite: false,
  children: (v) {
    final other = v.body.s('other'), counts = kind == 'counts';
    return [
      SalesFigure.of(
        v.accent,
        label: title,
        value: record.has('amount')
            ? hrPkr(record.n('amount'))
            : record.has('qty')
            ? '${stockQty(record)} made'
            : salesCount(record.i('items'), 'item'),
        note: '${dayText(record.s('date'), 'd MMM yyyy')} · $note',
      ),
      Heading(kind == 'production' ? 'Made from' : 'Items'),
      StockRows(
        v.body.l('data'),
        (r) => stockItemTile(
          scope,
          r,
          note: [
            if (r.has('rate')) 'Rate ${hrRate(r.n('rate'))}',
            if (other != null) counts ? '${stockQty(r, 'other')} expected' : '${stockQty(r, 'other')} received',
          ].join(' · '),
        ),
        empty: 'No items.',
      ),
    ];
  },
);

/// What was bought in a month, or what was used and sold.
Widget stockFlowPage(HrScope scope, String flow) {
  final bought = flow == 'bought';
  final who = bought ? 'Suppliers' : 'Used by';
  return HrPage(
    scope: scope,
    report: Report.flow,
    query: {'flow': flow},
    title: bought ? 'Purchases' : 'Used and sold',
    search: 'Search an item',
    children: (v) {
      final s = v.summary, months = v.body.l('months'), kinds = v.body.l('kinds');
      return [
        SalesFigure.of(
          v.accent,
          label: bought ? 'Purchased' : 'Used and sold',
          value: hrPkr(s.n('value')),
          note: [
            salesCount(s.i('items'), 'item'),
            if (bought) salesCount(s.i('parties'), 'supplier'),
            if (bought && (s.n('sent_back') ?? 0) > 0) '${hrPkr(s.n('sent_back'))} sent back',
          ].join(' · '),
        ),
        const Heading('12 months'),
        SalesChartCard.of(v.accent, [
          for (final m in months)
            SalesBar(
              label: dayText('${m.s('month')}-01', 'MMM'),
              value: (m.n('value') ?? 0).toDouble(),
              highlight: m.s('month') == scope.monthKey,
            ),
        ]),
        if (!bought) ...[const Heading('How it went out'), SalesList(stockShares(v.accent, kinds), empty: 'Nothing.')],
        Heading(who),
        SalesList(stockShares(v.accent, v.body.l('parties').take(10).toList()), empty: 'Nothing in this month.'),
        if (scope.site == null) ...[
          const Heading('Stores'),
          SalesList(
            stockShares(v.accent, v.body.l('stores'), onTap: (s) => scope.site = s.s('id')),
            empty: 'Nothing in this month.',
          ),
        ],
        const HrSearchPlace(),
        const Heading('Items, highest value first'),
        StockRows(v.found(v.body.l('data')), (r) => stockItemTile(scope, r), empty: 'Nothing found.', first: 20),
      ];
    },
    pdf: (v) => (
      facts: [
        (bought ? 'Purchased' : 'Used and sold', hrPkr(v.summary.n('value'))),
        ('Items', '${v.summary.i('items')}'),
        if (bought) ('Sent back', hrPkr(v.summary.n('sent_back'))),
      ],
      tables: [
        for (final (title, key) in [(who, 'parties'), ('Stores', 'stores')])
          SalesTable(
            title,
            const [SalesColumn('Name', flex: 5), SalesColumn('Value', right: true)],
            [
              for (final r in v.body.l(key)) [plainName(r.s('name')), hrMoney(r.n('value'))],
            ],
          ),
        SalesTable(
          'Items',
          const [SalesColumn('Item', flex: 5), SalesColumn('Quantity', right: true), SalesColumn('Value', right: true)],
          [
            for (final r in v.body.l('data')) [plainName(r.s('name')), stockQty(r), hrMoney(r.n('value'))],
          ],
        ),
      ],
      note: null,
    ),
  );
}
