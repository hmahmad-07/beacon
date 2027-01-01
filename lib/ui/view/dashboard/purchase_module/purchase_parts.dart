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
import '../stock_module/stock_moves_view.dart';
import '../stock_module/stock_parts.dart';
import 'purchase_lists.dart';

/// Inventory's pages, opened from here.
StoreScope storesOf(HrScope scope) => StoreScope(month: scope.month);

String? percentOf(num? part, num? whole) =>
    (whole ?? 0) <= 0 ? null : '${(100 * (part ?? 0) / whole!).toStringAsFixed(1)}%';

/// "+5.3%", "–2.0%"
String signedPercent(num? v) => '${(v ?? 0) < 0 ? '–' : '+'}${(v ?? 0).abs().toStringAsFixed(1)}%';

/// The unit of a price: "per kg".
String perUnit(J row) => 'per ${stockUnit(row.s('uom')) ?? 'piece'}';

/// What was bought in each of 12 months; a tap on the chart is not needed,
/// the months are chosen on top.
Widget purchaseMonths(HrScope scope, HrView v, List<J> months, {String key = 'value'}) => SalesChartCard.of(v.accent, [
  for (final m in months)
    SalesBar(
      label: dayText('${m.s('month')}-01', 'MMM'),
      full: dayText('${m.s('month')}-01', 'MMMM yyyy'),
      value: (m.n(key) ?? 0).toDouble(),
      highlight: m.s('month') == scope.monthKey,
    ),
]);

/// An item whose price changed.
Widget priceTile(HrScope scope, HrView v, J p) => AppTile(
  leading: TileIcon(
    (p.n('percent') ?? 0) < 0 ? CupertinoIcons.arrow_down_right : CupertinoIcons.arrow_up_right,
    color: v.accent,
  ),
  title: plainName(p.s('name')),
  note: 'was ${hrRate(p.n('before'))} in ${dayText('${p.s('before_month')}-01', 'MMM')} · ${stockQty(p)}',
  noteLines: 1,
  value: hrRate(p.n('rate')),
  valueNote: signedPercent(p.n('percent')),
  onTap: () => pushHr(purchaseItemPage(scope, p)),
);

/// Suppliers by what was bought from them, [total] being all of it.
List<Widget> supplierTiles(HrScope scope, HrView v, List<J> rows, num total, {int from = 0}) => [
  for (final (i, r) in rows.indexed)
    SalesShareTile.of(
      v.accent,
      place: from + i + 1,
      name: plainName(r.s('name')),
      note: [
        salesCount(r.i('items'), 'item'),
        if (r.b('new')) 'first time in 12 months' else 'before ${hrMoney(r.n('before'))}',
      ].join(' · '),
      amount: (r.n('value') ?? 0).toDouble(),
      share: total <= 0 ? 0 : (r.n('value') ?? 0) / total,
      shareText: percentOf(r.n('value'), total),
      onTap: () => pushHr(purchaseSupplierPage(scope, r)),
    ),
];

Widget receiptTile(HrScope scope, HrView v, J r, {bool supplier = true}) => AppTile(
  leading: SalesDayBadge(r.s('date') ?? '', v.accent),
  title: plainName(supplier ? r.s('supplier') : r.s('store')),
  titleLines: 1,
  note: [if (supplier) plainName(r.s('store')), salesCount(r.i('items'), 'item')].join(' · '),
  noteLines: 1,
  value: hrMoney(r.n('value')),
  onTap: () => pushHr(stockDocumentPage(storesOf(scope), r)),
);

Widget orderTile(HrScope scope, HrView v, J o, {bool waiting = false}) {
  final note = [
    plainName(o.s('store')),
    o.b('cash') ? 'cash' : 'credit, ${salesCount(o.i('days'), 'day')}',
    if (!o.b('final')) 'not approved',
  ].join(' · ');
  return AppTile(
    leading: SalesDayBadge(o.s('date') ?? '', v.accent),
    title: plainName(o.s('who')),
    titleLines: 1,
    note: note,
    noteLines: 1,
    value: hrMoney(waiting ? o.n('open_amount') : o.n('amount')),
    valueNote: o.i('open') > 0 ? '${o.i('open')} of ${o.i('items')} to come' : null,
    onTap: () =>
        pushHr(stockRecordPage(storesOf(scope), 'purchase_orders', o, title: plainName(o.s('who')), note: note)),
  );
}

SalesTable pricesTable(String title, List<J> rows) => SalesTable(
  title,
  const [
    SalesColumn('Item', flex: 5),
    SalesColumn('Before', right: true),
    SalesColumn('Now', right: true),
    SalesColumn('Change', right: true),
    SalesColumn('Quantity', right: true, flex: 2.2),
    SalesColumn('Costs', right: true),
  ],
  [
    for (final p in rows)
      [
        plainName(p.s('name')),
        hrRate(p.n('before')),
        hrRate(p.n('rate')),
        signedPercent(p.n('percent')),
        stockQty(p),
        '${(p.n('extra') ?? 0) < 0 ? '– ' : ''}${hrMoney((p.n('extra') ?? 0).abs())}',
      ],
  ],
);
