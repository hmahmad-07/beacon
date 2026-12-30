import 'package:flutter/cupertino.dart';

import '../../../core/utils/json_x.dart';
import '../../parc/tiles.dart';

/// The products of an order. Closed it is one line with the total; a tap shows
/// every product.
class OrderLines extends StatelessWidget {
  const OrderLines(this.items, {super.key, this.total, this.open = false});

  final List<J> items;
  final num? total;
  final bool open;

  @override
  Widget build(BuildContext context) => FoldTile(
    icon: CupertinoIcons.cart_fill,
    title: '${items.length} ${items.length == 1 ? 'product' : 'products'}',
    value: total == null ? null : 'PKR ${money(total)}',
    open: open,
    child: ProductTiles(items),
  );
}
