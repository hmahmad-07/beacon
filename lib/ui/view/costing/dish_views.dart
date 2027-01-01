import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../people/person_widgets.dart';
import 'costing_widgets.dart';
import 'quote_view.dart';
import '../../../core/network/api_paths.dart';

/// Every dish on the menu with its cost, its rate and what is left of it.
class DishesView extends StatelessWidget {
  const DishesView({super.key, this.show = ''});

  final String show;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.dishes,
    params: {if (show.isNotEmpty) 'show': show},
    title: 'Dishes and costs',
    filters: (context, q) {
      final c = q.data?.j('counts');
      return [
        SearchFilterBar(query: q, hint: 'Dish name or code'),
        OptionChips(q, 'show', [
          ('', 'All', c?.i('all')),
          ('low', 'Low margin', c?.i('low')),
          ('check', 'Needs a look', c?.i('check')),
        ]),
        if (q.data != null)
          OptionChips(q, 'category', [
            ('', 'Every category', null),
            for (final name in q.data!.strings('categories')) (name, name, null),
          ]),
      ];
    },
    empty: 'No dishes match.',
    row: (context, r) => ParcCard(
      edge: r.b('low') ? AppColor.bad : (r.b('check') ? AppColor.gold : null),
      onTap: () => AppRoutes.push(DishView(id: r.i('id'))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientIcon(Icons.restaurant_rounded, section: Section.costing, size: 12.18.r),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.s('name') ?? '', style: AppText.title),
                    Text([r.s('code'), r.s('category')].whereType<String>().join(' · '), style: AppText.small),
                  ],
                ),
              ),
              Icon(CupertinoIcons.chevron_right, size: 4.81.r, color: AppColor.muted),
            ],
          ),
          SizedBox(height: 1.48.h),
          MiniStats([
            (rate(r.n('cost')), 'Cost / ${r.s('unit')}'),
            (rate(r.n('rate')), 'Rate / ${r.s('unit')}'),
            (percent(r.n('gp_pct')), 'Gross profit'),
            (percent(r.n('target_gp_pct')), 'Target'),
          ]),
        ],
      ),
    ),
  );
}

/// One dish: how its cost comes together and what other sources charge.
class DishView extends StatelessWidget {
  const DishView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.dish(id),
    title: 'Dish',
    loading: 'Loading the dish…',
    blocks: (context, q, d) {
      final unit = d.s('unit') ?? '';
      final batch = d.j('batch');
      return [
        NightHero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HeroPill([d.s('code'), d.s('category')].whereType<String>().join(' · ')),
              SizedBox(height: 1.48.h),
              Text(d.s('name') ?? '', style: AppText.h1.copyWith(color: AppColor.white)),
              SizedBox(height: 0.89.h),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'PKR ${rate(d.n('rate'))}',
                  style: AppText.h1.copyWith(color: AppColor.goldLight, fontSize: 8.97.sp),
                ),
              ),
              Text(
                'Rate on quotations, per $unit${d.has('grams') ? ' of ${d.i('grams')} g' : ''}',
                style: AppText.small.copyWith(color: AppColor.white.withValues(alpha: .72)),
              ),
              SizedBox(height: 2.07.h),
              MiniStats(dark: true, [
                (rate(d.n('cost')), 'Cost'),
                (percent(d.n('gp_pct')), 'Gross profit'),
                (percent(d.n('target_gp_pct')), 'Target'),
                ('${d.i('quoted')}', 'Quoted, 90 days'),
              ]),
            ],
          ),
        ),
        SizedBox(height: 1.78.h),
        if (d.b('low')) ...[
          const NoteBox(
            'The gross profit is more than 10 points under its target.',
            tone: 'bad',
            icon: CupertinoIcons.arrow_down_right,
          ),
          SizedBox(height: 1.78.h),
        ],
        if (d.strings('warnings').isNotEmpty) ...[
          NoteBox(d.strings('warnings').join('\n'), tone: 'warn', icon: CupertinoIcons.info_circle),
          SizedBox(height: 1.78.h),
        ],
        Heading('Cost per $unit'),
        ParcCard(
          child: Facts([
            ('Ingredients', 'PKR ${rate(d.n('material'))}'),
            ('Other cost (${rate(d.n('other_pct'))}%)', 'PKR ${rate(d.n('other'))}'),
            ('Total cost', 'PKR ${rate(d.n('cost'))}'),
            ('Standard price', 'PKR ${rate(d.n('standard'))} · ${d.s('price_basis') ?? ''}'),
            ('One guest gets', d.s('serving')),
          ]),
        ),
        Heading('Ingredients', note: 'One batch makes ${batch.s('yield')} (${rate(batch.n('weight'))} kg)'),
        ParcCard(
          child: AmountRows(
            [
              for (final x in d.l('lines'))
                (
                  name: itemName(x.s('name')),
                  note: '${x.s('qty')} @ ${rate(x.n('rate'))} / ${x.s('unit')}',
                  amount: rate(x.n('amount')),
                  onTap: null,
                ),
            ],
            total: ('Batch cost', 'PKR ${rate(batch.n('cost'))}'),
          ),
        ),
        if (d.l('sources').isNotEmpty) ...[
          const Heading("Cost at each source's rates", note: 'Where a source has no rate, the rate list is used'),
          ParcCard(
            child: AmountRows([
              for (final s in d.l('sources'))
                (
                  name: s.s('name') ?? '',
                  note: '${s.s('kind')} · ${s.i('covered')} of ${s.i('of')} ingredients',
                  amount: rate(s.n('cost')),
                  onTap: null,
                ),
            ]),
          ),
        ],
        if (d.has('description')) ...[
          const Heading('Notes'),
          ParcCard(child: Text(d.s('description')!, style: AppText.body)),
        ],
      ];
    },
  );
}

/// Dishes Marketing asked Finance to cost.
class DishRequestsView extends StatelessWidget {
  const DishRequestsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.dishRequests,
    title: 'Dish requests',
    filters: (context, q) {
      final c = q.data?.j('counts');
      return [
        OptionChips(q, 'status', [
          ('', 'All', null),
          ('open', 'Waiting for Finance', c?.i('open')),
          ('done', 'Done', c?.i('done')),
        ]),
      ];
    },
    empty: 'No dish requests.',
    row: (context, r) => ParcCard(
      onTap: r.has('recipe_id')
          ? () => AppRoutes.push(DishView(id: r.i('recipe_id')))
          : r.has('quote_id')
          ? () => AppRoutes.push(QuoteView(id: r.i('quote_id')))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientIcon(Icons.restaurant_menu_rounded, section: Section.costing, size: 12.18.r),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.s('dish') ?? '', style: AppText.title),
                    Text([r.s('number'), r.s('quote')].whereType<String>().join(' · '), style: AppText.small),
                  ],
                ),
              ),
              SizedBox(width: 2.56.w),
              ToneTag.of(r.j('status')),
            ],
          ),
          SizedBox(height: 1.33.h),
          ChipWrap([
            if (r.s('by') != null) InfoChip(CupertinoIcons.person, r.s('by')!),
            InfoChip(CupertinoIcons.clock, when(r.s('at'))),
          ]),
          if (r.has('details')) ...[SizedBox(height: 1.18.h), RemarkBox(r.s('details')!)],
          if (r.has('note')) ...[SizedBox(height: 0.89.h), RemarkBox(r.s('note')!, label: 'Finance')],
        ],
      ),
    ),
  );
}
