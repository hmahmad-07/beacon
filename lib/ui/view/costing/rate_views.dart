import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import 'costing_widgets.dart';
import 'dish_views.dart';
import '../../../core/network/api_paths.dart';

/// The rate list, with what the last fetch found at the market beside it.
class RatesView extends StatelessWidget {
  const RatesView({super.key, this.show = ''});

  final String show;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.rates,
    params: {if (show.isNotEmpty) 'show': show},
    title: 'Rate list',
    filters: (context, q) {
      final c = q.data?.j('counts');
      return [
        SearchFilterBar(query: q, hint: 'Item name'),
        OptionChips(q, 'show', [
          ('', 'All', c?.i('all')),
          ('check', 'To check', c?.i('check')),
          ('changed', 'Changed, 30 days', c?.i('changed')),
        ]),
        if (q.data != null)
          OptionChips(q, 'category', [
            ('', 'Every category', null),
            for (final name in q.data!.strings('categories')) (name, name, null),
          ]),
      ];
    },
    blocks: (context, q, d) => [
      if (d.has('updated') || d.has('schedule'))
        ParcCard(
          child: Row(
            children: [
              const GradientIcon(CupertinoIcons.arrow_2_circlepath, section: Section.costing),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.has('updated') ? 'Market checked ${when(d.s('updated'))}' : 'Market not checked yet',
                      style: AppText.title.copyWith(fontSize: 4.2.sp),
                    ),
                    Text(
                      [
                        d.s('message'),
                        if (d.has('schedule')) 'Every ${d.s('schedule')}',
                      ].whereType<String>().join('\n'),
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
    empty: 'No items match.',
    row: (context, r) => ParcCard(
      edge: r.b('waiting') ? AppColor.gold : null,
      onTap: () => AppRoutes.push(RateView(id: r.i('id'))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const TileIcon(CupertinoIcons.tag_fill),
              SizedBox(width: 3.53.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(itemName(r.s('name')), style: AppText.title),
                    Text([r.s('category'), r.s('source')].whereType<String>().join(' · '), style: AppText.small),
                  ],
                ),
              ),
              SizedBox(width: 3.21.w),
              _Price(r.n('rate'), r.s('unit')),
            ],
          ),
          for (final f in r.l('fetched').take(r.b('waiting') ? 3 : 0)) ...[
            Divider(height: 5.13.r, color: AppColor.line),
            _Fetched(f),
          ],
        ],
      ),
    ),
  );
}

class _Price extends StatelessWidget {
  const _Price(this.value, this.unit);

  final num? value;
  final String? unit;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: rate(value),
      children: [TextSpan(text: ' / $unit', style: AppText.small)],
    ),
    style: AppText.title,
  );
}

/// One source's fetched rate against the rate in use.
class _Fetched extends StatelessWidget {
  const _Fetched(this.f, {this.full = false});

  final J f;
  final bool full;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              f.s('source') ?? '',
              style: AppText.body.copyWith(fontSize: 3.9.sp, color: AppColor.ink),
            ),
            Text(
              full
                  ? [f.s('product'), f.s('note'), when(f.s('at'))].whereType<String>().join('\n')
                  : f.s('note') ?? 'Fetched ${when(f.s('at'))}',
              style: AppText.small,
            ),
            if (full) ...[SizedBox(height: 0.59.h), ToneTag.of(f.j('status'))],
          ],
        ),
      ),
      SizedBox(width: 3.21.w),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _Price(f.n('rate'), f.s('unit')),
          if (f.has('change')) ...[SizedBox(height: 0.44.h), RateMove(f.n('change'))],
        ],
      ),
    ],
  );
}

/// One item: its rate, every source, how it changed and where it is used.
class RateView extends StatelessWidget {
  const RateView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.rate(id),
    title: 'Rate',
    loading: 'Loading the rate…',
    blocks: (context, q, d) => [
      NightHero(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HeroPill([d.s('code'), d.s('category')].whereType<String>().join(' · ')),
            SizedBox(height: 1.48.h),
            Text(itemName(d.s('name')), style: AppText.h1.copyWith(color: AppColor.white)),
            SizedBox(height: 0.89.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'PKR ${rate(d.n('rate'))} / ${d.s('unit')}',
                style: AppText.h1.copyWith(color: AppColor.goldLight, fontSize: 7.69.sp),
              ),
            ),
            Text(
              '${d.s('source') ?? ''} · updated ${when(d.s('updated'), 'd MMM yyyy')}',
              style: AppText.small.copyWith(color: AppColor.white.withValues(alpha: .72)),
            ),
          ],
        ),
      ),
      if (d.l('fetched').isNotEmpty) ...[
        const Heading('At the market', note: 'The rate in use changes only when Finance approves'),
        ParcCard(
          child: Column(
            children: [
              for (final (i, f) in d.l('fetched').indexed) ...[
                if (i > 0) Divider(height: 7.05.r, color: AppColor.line),
                _Fetched(f, full: true),
              ],
            ],
          ),
        ),
      ],
      const Heading('Changes'),
      if (d.l('history').isEmpty)
        ParcCard(child: Text('The rate has not changed since the start.', style: AppText.body))
      else
        ParcCard(
          child: Column(
            children: [
              for (final (i, h) in d.l('history').indexed) ...[
                if (i > 0) Divider(height: 5.13.r, color: AppColor.line),
                RateChange(h, named: false),
              ],
            ],
          ),
        ),
      if (d.l('dishes').isNotEmpty) ...[
        Heading('Used in ${d.l('dishes').length} ${d.l('dishes').length == 1 ? 'dish' : 'dishes'}'),
        ParcCard(
          child: AmountRows([
            for (final x in d.l('dishes'))
              (name: x.s('name') ?? '', note: null, amount: '', onTap: () => AppRoutes.push(DishView(id: x.i('id')))),
          ], icon: Icons.restaurant_rounded),
        ),
      ],
    ],
  );
}

/// "Chicken 700 → 750", who changed it and when.
class RateChange extends StatelessWidget {
  const RateChange(this.h, {super.key, this.named = true});

  final J h;
  final bool named;

  @override
  Widget build(BuildContext context) {
    final added = (h.n('old') ?? 0) == 0;
    final move = added ? 'Added at ${rate(h.n('new'))}' : '${rate(h.n('old'))} → ${rate(h.n('new'))}';
    return InkWell(
      onTap: named ? () => AppRoutes.push(RateView(id: h.i('id'))) : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(named ? itemName(h.s('name')) : move, style: AppText.title.copyWith(fontSize: 3.9.sp)),
                Text(
                  [
                    if (named) '$move / ${h.s('unit')}' else h.s('source'),
                    if (!named) h.s('by'),
                    when(h.s('at'), 'd MMM yyyy'),
                  ].whereType<String>().join(' · '),
                  style: AppText.small,
                ),
              ],
            ),
          ),
          SizedBox(width: 2.56.w),
          if (!added) RateMove(h.n('change')),
        ],
      ),
    );
  }
}
