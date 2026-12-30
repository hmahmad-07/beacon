import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/theme.dart';

/// Items of an order with quantity, rate and amount, like a small bill.
class OrderLines extends StatelessWidget {
  const OrderLines(this.items, {super.key, this.total});

  final List<J> items;
  final num? total;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(3.85.w, 1.48.h, 3.85.w, 1.48.h),
    decoration: BoxDecoration(
      color: const Color(0xFFFBF9F4),
      borderRadius: BorderRadius.circular(4.49.r),
      border: Border.all(color: P.line),
    ),
    child: Column(
      children: [
        for (final i in items)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 0.59.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(i.s('name') ?? '', style: P.title.copyWith(fontSize: 3.9.sp)),
                      Text(
                        [
                          if (i.i('pcs') > 0) '${i.i('pcs')} pcs',
                          if (i.i('box') > 0) '${i.i('box')} box',
                          if (i.i('foc') > 0) '${i.i('foc')} FOC',
                          '@ ${rate(i.n('rate'))}',
                        ].join(' · '),
                        style: P.small.copyWith(fontSize: 3.03.sp),
                      ),
                    ],
                  ),
                ),
                Text(money(i.n('amount')), style: P.title.copyWith(fontSize: 3.9.sp)),
              ],
            ),
          ),
        if (total != null) ...[
          Divider(height: 4.49.r, color: P.line),
          Row(
            children: [
              Expanded(child: Text('Total', style: P.title)),
              Text('PKR ${money(total)}', style: P.title.copyWith(color: P.goldText)),
            ],
          ),
        ],
      ],
    ),
  );
}
