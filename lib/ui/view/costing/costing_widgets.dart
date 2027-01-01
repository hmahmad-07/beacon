import 'package:flutter/cupertino.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/motion.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import 'quote_view.dart';

/// 1489660 -> "1.49M", 378400 -> "378K"; for places without room.
String shortMoney(num? value) {
  final v = value ?? 0;
  if (v.abs() >= 1000000) return '${rate(double.parse((v / 1000000).toStringAsFixed(2)))}M';
  if (v.abs() >= 10000) return '${(v / 1000).round()}K';
  return money(v);
}

String percent(num? value) => value == null ? '–' : '${rate(double.parse(value.toStringAsFixed(1)))}%';

/// "ATTA (WHEAT FLOUR)" -> "Atta (Wheat Flour)"
String itemName(String? text) =>
    titleCase(text ?? '').replaceAllMapped(RegExp(r'([(/-])([a-z])'), (m) => '${m[1]}${m[2]!.toUpperCase()}');

/// One quotation of a list, with its value and margin.
class QuoteCard extends StatelessWidget {
  const QuoteCard(this.r, {super.key});

  final J r;

  @override
  Widget build(BuildContext context) {
    final tag = r.j('status');
    final guests = r.i('guests');
    return ParcCard(
      edge: toneColors(tag.s('tone')).$1,
      onTap: () => AppRoutes.push(QuoteView(id: r.i('id'))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.s('customer') ?? 'No customer yet',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title,
                    ),
                    Text(
                      [r.s('number'), r.s('event')].whereType<String>().join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 2.56.w),
              ToneTag.of(tag),
            ],
          ),
          SizedBox(height: 1.48.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    r.has('total') ? 'PKR ${money(r.n('total'))}' : 'Not priced yet',
                    style: AppText.h2.copyWith(color: r.has('total') ? AppColor.ink : AppColor.muted),
                  ),
                ),
              ),
              if (r.has('margin_pct')) ...[
                SizedBox(width: 2.56.w),
                Text(
                  '${percent(r.n('margin_pct'))} margin',
                  style: AppText.small.copyWith(
                    color: r.b('low') ? AppColor.bad : AppColor.ok,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 0.59.h),
          SizedBox(height: 0.59.h),
          ChipWrap([
            InfoChip(
              CupertinoIcons.calendar,
              r.has('event_date') ? dayText(r.s('event_date'), 'd MMM yyyy') : 'Date to be confirmed',
            ),
            if (r.b('by_quantity'))
              const InfoChip(CupertinoIcons.cube_box, 'By quantity')
            else if (guests > 0)
              InfoChip(CupertinoIcons.person_2, '${money(guests)} guests'),
            if (r.s('by') != null) InfoChip(CupertinoIcons.person, r.s('by')!),
          ]),
          if (r.has('reason')) ...[SizedBox(height: 1.18.h), _Reason(r.s('reason')!)],
        ],
      ),
    );
  }
}

class _Reason extends StatelessWidget {
  const _Reason(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => NoteBox(text, tone: 'warn', icon: CupertinoIcons.arrow_down_right);
}

/// A sentence that needs attention, in the colour of its [tone].
class NoteBox extends StatelessWidget {
  const NoteBox(this.text, {super.key, required this.tone, required this.icon, this.title});

  final String text, tone;
  final String? title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final (color, soft) = toneColors(tone);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 3.85.w, vertical: 1.33.h),
      decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(4.49.r)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 5.13.r, color: color),
          SizedBox(width: 2.56.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: AppText.title.copyWith(color: color, fontSize: 3.9.sp),
                  ),
                Text(text, style: AppText.small.copyWith(color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Quoted and won value of the last months, side by side.
class MonthBars extends StatelessWidget {
  const MonthBars(this.months, {super.key});

  final List<J> months;

  @override
  Widget build(BuildContext context) {
    final top = months.fold<num>(1, (m, x) => math.max(m, math.max(x.n('quoted') ?? 0, x.n('won') ?? 0)));
    final height = 36.r;
    Widget bar(num value, Color color) => Grow(
      value <= 0 ? 0.64.r : math.max(1.6.r, height * value / top),
      builder: (context, tall) => Container(
        width: 4.49.w,
        height: tall,
        decoration: BoxDecoration(
          color: value <= 0 ? AppColor.line : color,
          borderRadius: BorderRadius.vertical(top: Radius.circular(1.6.r)),
        ),
      ),
    );
    Widget key(Color color, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 3.21.r,
          height: 3.21.r,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1.r)),
        ),
        SizedBox(width: 1.6.w),
        Text(text, style: AppText.small),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 5.13.w, children: [key(AppColor.quoted, 'Quoted'), key(AppColor.won, 'Confirmed orders')]),
        SizedBox(height: 1.78.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final m in months)
              Expanded(
                child: Semantics(
                  label:
                      '${dayText('${m.s('month')}-01', 'MMMM')}: quoted PKR ${money(m.n('quoted'))}, '
                      'confirmed PKR ${money(m.n('won'))}',
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          m.i('quoted') == 0 ? '–' : shortMoney(m.n('quoted')),
                          style: AppText.small.copyWith(
                            fontSize: 2.88.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColor.ink2,
                          ),
                        ),
                      ),
                      SizedBox(height: 0.44.h),
                      SizedBox(
                        height: height,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            bar(m.n('quoted') ?? 0, AppColor.quoted),
                            SizedBox(width: .64.w),
                            bar(m.n('won') ?? 0, AppColor.won),
                          ],
                        ),
                      ),
                      Container(height: 1, color: AppColor.line),
                      SizedBox(height: 0.74.h),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          dayText('${m.s('month')}-01', 'MMM'),
                          style: AppText.small.copyWith(fontSize: 3.03.sp),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// What the bill is made of: one bar in parts, then each part with its share.
class BillParts extends StatelessWidget {
  const BillParts(this.cost, {super.key, required this.total});

  final J cost;
  final num total;

  static const _colors = [AppColor.won, AppColor.gold, AppColor.fieldfloLight, AppColor.slate];

  @override
  Widget build(BuildContext context) {
    final parts = cost.l('parts');
    final margin = cost.n('margin') ?? 0;
    final low = cost.b('low');
    final marginColor = low ? AppColor.bad : AppColor.ok;
    final rows = [
      for (final (i, p) in parts.indexed) (p.s('label') ?? '', p.n('amount') ?? 0, _colors[i % _colors.length]),
      ('Margin', margin, marginColor),
    ];
    String share(num v) => total <= 0 ? '' : percent(v * 100 / total);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSize.pill),
          child: Grow(
            1,
            builder: (context, part) => Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: part,
                child: SizedBox(
                  height: 3.85.r,
                  child: Row(
                    children: [
                      for (final r in rows)
                        if (r.$2 > 0 && total > 0)
                          Expanded(
                            flex: math.max(1, (r.$2 * 1000 / total).round()),
                            child: Container(
                              margin: const EdgeInsets.only(right: AppSize.hairline),
                              color: r.$3,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 1.18.h),
        for (final (i, r) in rows.indexed)
          Container(
            padding: EdgeInsets.symmetric(vertical: 1.18.h),
            decoration: BoxDecoration(
              border: i == rows.length - 1 ? null : const Border(bottom: BorderSide(color: AppColor.line)),
            ),
            child: Row(
              children: [
                Container(
                  width: 3.21.r,
                  height: 3.21.r,
                  decoration: BoxDecoration(color: r.$3, borderRadius: BorderRadius.circular(1.r)),
                ),
                SizedBox(width: 2.56.w),
                Expanded(child: Text(r.$1, style: i == rows.length - 1 ? AppText.title : AppText.body)),
                SizedBox(width: 2.56.w),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      money(r.$2),
                      style: AppText.title.copyWith(
                        fontSize: 4.2.sp,
                        color: i == rows.length - 1 ? marginColor : AppColor.ink,
                      ),
                    ),
                    Text(share(r.$2), style: AppText.small.copyWith(fontSize: 3.03.sp)),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Name and detail at the left, amount at the right; one under the other.
class AmountRows extends StatelessWidget {
  const AmountRows(this.rows, {super.key, this.total, this.icon = CupertinoIcons.cube_box_fill});

  final IconData icon;

  final List<({String name, String? note, String amount, VoidCallback? onTap})> rows;
  final (String, String)? total;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TileGroup([
        for (final r in rows)
          AppTile(
            leading: TileIcon(icon, tone: 'gold'),
            title: r.name,
            note: r.note,
            noteLines: 4,
            value: r.amount.isEmpty ? null : r.amount,
            onTap: r.onTap,
          ),
      ]),
      if (total != null) const Divider(height: 1, color: AppColor.line),
      if (total != null)
        Padding(
          padding: EdgeInsets.only(top: 1.48.h),
          child: Row(
            children: [
              Expanded(child: Text(total!.$1, style: AppText.title)),
              SizedBox(width: 3.21.w),
              Text(total!.$2, style: AppText.title.copyWith(color: AppColor.goldText)),
            ],
          ),
        ),
    ],
  );
}

/// Old rate → new rate, with the change in colour (a dearer item is red).
class RateMove extends StatelessWidget {
  const RateMove(this.change, {super.key});

  final num? change;

  @override
  Widget build(BuildContext context) {
    final c = change;
    if (c == null) return const SizedBox.shrink();
    final tone = c > .5 ? 'bad' : (c < -.5 ? 'ok' : 'plain');
    return ToneTag('${c > 0 ? '+' : ''}${percent(c)}', tone: tone);
  }
}
