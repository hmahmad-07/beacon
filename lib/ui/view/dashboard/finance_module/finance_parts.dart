import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../stock_module/stock_parts.dart' show stockPkr;
import 'finance_vouchers_view.dart';

/// "PKR 1,200", or "– PKR 1,200".
String bookPkr(num? v) => stockPkr(v);

/// "1,200", or "– 1,200".
String bookMoney(num? v) => (v ?? 0) < 0 ? '– ${hrMoney(v!.abs())}' : hrMoney(v);

/// "November 2026" from "2026-11".
String bookMonth(String? month, [String pattern = 'MMMM yyyy']) => dayText('$month-01', pattern);

/// The scope in the month of a figure, e.g. of the last complete one.
HrScope bookAt(HrScope scope, String? month) => scope.at(DateTime.tryParse('$month-01') ?? scope.month);

/// Names of accounts as people write them; the two most used ones by what
/// they are.
String bookName(String? text) => switch (text) {
  'LOCAL DEBTORS' => 'Clients (debtors)',
  'CREDITORS ACCRUED AND OTHERS LIABILITY' => 'Suppliers (creditors)',
  _ => plainName(text).replaceAll(' ,', ','),
};

const _icons = {
  'Bank payment': CupertinoIcons.arrow_up_right,
  'Cash payment': CupertinoIcons.arrow_up_right,
  'Bank receipt': CupertinoIcons.arrow_down_left,
  'Cash receipt': CupertinoIcons.arrow_down_left,
  'Sale': CupertinoIcons.chart_bar_fill,
  'Purchase': CupertinoIcons.cart_fill,
};

/// A voucher in a list.
Widget voucherTile(HrScope scope, HrView v, J d, {bool day = false}) {
  final money = d.n('money') ?? 0;
  return AppTile(
    leading: day
        ? SalesDayBadge(d.s('date') ?? '', v.accent)
        : TileIcon(_icons[d.s('kind')] ?? CupertinoIcons.doc_text_fill, color: v.accent),
    title: d.has('party') ? plainName(d.s('party')) : (plainName(d.s('text') ?? d.s('kind'))),
    titleLines: 1,
    note: [d.s('kind') ?? '', if (scope.site == null) scope.nameOf(d.s('business') ?? '')].join(' · '),
    noteLines: 1,
    value: hrMoney(d.n('amount')),
    valueNote: money > 0
        ? 'came in'
        : money < 0
        ? 'paid'
        : null,
    onTap: () => pushHr(financeVoucherPage(scope, d.s('id') ?? '')),
  );
}

/// Parts of a whole by amount.
List<Widget> bookShares(Color accent, List<J> parts, {void Function(J part)? onTap}) {
  final total = parts.fold<double>(0, (s, p) => s + ((p.n('amount') ?? 0) > 0 ? p.n('amount')! : 0));
  return [
    for (final (i, p) in parts.indexed)
      SalesShareTile.of(
        accent,
        place: i + 1,
        name: bookName(p.s('name')),
        amount: (p.n('amount') ?? 0).toDouble(),
        share: total <= 0 ? 0 : (p.n('amount') ?? 0) / total,
        shareText: total <= 0 || (p.n('amount') ?? 0) < 0
            ? null
            : '${(100 * p.n('amount')! / total).toStringAsFixed(1)}%',
        onTap: onTap == null ? null : () => onTap(p),
      ),
  ];
}
