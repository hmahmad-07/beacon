import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../sales/sales_widgets.dart';
import 'stock_item_view.dart';
import 'stock_moves_view.dart';

/// "12.5 kgs"
String stockQty(J row, [String key = 'qty']) {
  final uom = stockUnit(row.s('uom'));
  return '${salesQty((row.n(key) ?? 0).toDouble())}${uom == null ? '' : ' $uom'}';
}

/// The ERP's short word of a unit as people write it.
String? stockUnit(String? uom) => switch (uom) {
  null => null,
  'KGS' => 'kg',
  'NOS' => 'pcs',
  'GRM' => 'g',
  'LTR' => 'litre',
  _ => uom.toLowerCase(),
};

/// A value with its sign in front of the currency.
String stockPkr(num? v) => (v ?? 0) < 0 ? '– ${hrPkr(v!.abs())}' : hrPkr(v);

bool stockThisMonth(HrScope scope) => scope.monthKey == isoMonth(pkToday());

/// "now", or "at the end of November" for a month that is over.
String stockWhen(HrScope scope) =>
    stockThisMonth(scope) ? 'now' : 'at the end of ${dayText('${scope.monthKey}-01', 'MMMM')}';

/// What a group of movements is called in a sum, and whether it adds.
const stockGroups = [
  ('bought', 'Purchased', true),
  ('made', 'Made in production', true),
  ('returned', 'Came back to the stores', true),
  ('other_in', 'Other receipts', true),
  ('used', 'Used', false),
  ('sold', 'Issued for sale', false),
  ('sent_back', 'Returned to suppliers', false),
  ('other_out', 'Damaged or corrected', false),
];

IconData stockIcon(String? group) => switch (group) {
  'bought' => CupertinoIcons.cart_fill,
  'made' => CupertinoIcons.hammer_fill,
  'returned' => CupertinoIcons.arrow_uturn_left,
  'used' => CupertinoIcons.arrow_up_right,
  'sold' => CupertinoIcons.tag_fill,
  'moved_in' || 'moved_out' => CupertinoIcons.arrow_right_arrow_left,
  'sent_back' => CupertinoIcons.arrow_uturn_right,
  'other_out' => CupertinoIcons.exclamationmark_triangle_fill,
  _ => CupertinoIcons.arrow_down_left,
};

/// One document of the stock in a list.
Widget stockDocumentTile(HrScope scope, HrView v, J d, {bool day = false}) => AppTile(
  leading: day ? SalesDayBadge(d.s('date') ?? '', v.accent) : TileIcon(stockIcon(d.s('group')), color: v.accent),
  title: d.has('party') ? plainName(d.s('party')) : (d.s('kind') ?? ''),
  titleLines: 1,
  note: [
    if (d.has('party')) d.s('kind') ?? '',
    if (scope.site == null) plainName(d.s('store')),
    d.has('item') ? plainName(d.s('item')) : salesCount(d.i('items'), 'item'),
  ].join(' · '),
  noteLines: 1,
  value: hrMoney(d.n('value')),
  valueNote: d.b('in') ? 'in' : 'out',
  onTap: () => pushHr(stockDocumentPage(scope, d)),
);

/// An item in a list: how much, and what it is worth.
Widget stockItemTile(HrScope scope, J item, {String? note, String qty = 'qty'}) => AppTile(
  title: plainName(item.s('name')),
  note: note,
  noteLines: 1,
  value: stockQty(item, qty),
  valueNote: item.has('value') ? stockPkr(item.n('value')) : null,
  onTap: () => pushHr(stockItemPage(scope, item)),
);

/// Shares of a whole by value: stores, types, suppliers.
List<Widget> stockShares(Color accent, List<J> parts, {void Function(J part)? onTap}) {
  final total = parts.fold<double>(0, (s, p) => s + ((p.n('value') ?? 0) > 0 ? p.n('value')! : 0));
  return [
    for (final (i, p) in parts.indexed)
      SalesShareTile.of(
        accent,
        place: i + 1,
        name: plainName(p.s('name')),
        note: p.has('in_stock') ? '${salesCount(p.i('in_stock'), 'item')} in stock' : null,
        amount: (p.n('value') ?? 0).toDouble(),
        share: total <= 0 ? 0 : (p.n('value') ?? 0) / total,
        shareText: total <= 0 || (p.n('value') ?? 0) < 0
            ? null
            : '${(100 * p.n('value')! / total).toStringAsFixed(1)}%',
        onTap: onTap == null ? null : () => onTap(p),
      ),
  ];
}

/// A long list: some rows first, and more at a tap.
class StockRows extends StatefulWidget {
  const StockRows(this.rows, this.tile, {super.key, required this.empty, this.first = 30, this.inset = false});

  final List<J> rows;
  final Widget Function(J row) tile;
  final String empty;
  final int first;
  final bool inset;

  @override
  State<StockRows> createState() => _StockRowsState();
}

class _StockRowsState extends State<StockRows> {
  late int _shown = widget.first;

  @override
  Widget build(BuildContext context) {
    final more = widget.rows.length - _shown;
    return SalesList(
      [
        for (final r in widget.rows.take(_shown)) widget.tile(r),
        if (more > 0)
          AppTile(
            leading: widget.inset ? const TileIcon(CupertinoIcons.chevron_down) : null,
            title: 'Show more',
            note: '${hrMoney(more)} more in this list',
            onTap: () => setState(() => _shown += 50),
          ),
      ],
      empty: widget.empty,
      inset: widget.inset,
    );
  }
}
