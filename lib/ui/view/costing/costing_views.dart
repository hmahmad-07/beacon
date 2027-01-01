import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/motion.dart';
import '../../parc/charts.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../people/person_widgets.dart';
import 'costing_widgets.dart';
import '../notices/day_activity.dart';
import 'dish_views.dart';
import 'rate_views.dart';
import '../../../core/network/api_paths.dart';

/// Corporate Canteen's costing site for the CEO: this month in numbers and
/// the way to every quotation, dish and rate. Only for reading.
class CostingView extends StatelessWidget {
  const CostingView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.costing,
    title: 'Costing',
    blocks: (context, q, d) {
      final c = d.j('counts');
      void push(Widget page) => AppRoutes.push(page);
      return [
        CostingHero(d),
        SizedBox(height: 2.07.h),
        StatGrid([
          Stat(
            '${c.i('pending_approval')}',
            'With Finance',
            icon: CupertinoIcons.hourglass,
            tone: c.i('pending_approval') > 0 ? 'warn' : null,
            onTap: () => push(const QuotesView(status: 'pending_approval')),
          ),
          Stat(
            '${c.i('sent')}',
            'Sent, waiting for the customer',
            icon: CupertinoIcons.paperplane_fill,
            onTap: () => push(const QuotesView(status: 'sent')),
          ),
          Stat(
            '${c.i('confirmed')}',
            'Confirmed orders',
            icon: CupertinoIcons.checkmark_circle,
            onTap: () => push(const QuotesView(status: 'confirmed')),
          ),
          Stat(
            '${d.i('low_count')}',
            'Below the margin policy',
            icon: CupertinoIcons.arrow_down_right,
            tone: d.i('low_count') > 0 ? 'bad' : null,
            onTap: () => push(const QuotesView(low: true)),
          ),
        ]),
        if (d.l('trend').isNotEmpty) ...[
          Heading('Quoted and confirmed', note: 'Last 6 months', onMore: () => push(const CostingReportsView())),
          ParcCard(
            child: BarChart(
              color: Section.costing.light,
              secondColor: Section.costing.dark,
              names: const ('Quoted', 'Confirmed'),
              text: money,
              bars: [
                for (final x in d.l('trend'))
                  ChartBar(
                    dayText('${x.s('month')}-01', 'MMM'),
                    (x.n('quoted') ?? 0).toDouble(),
                    second: (x.n('won') ?? 0).toDouble(),
                    full: dayText('${x.s('month')}-01', 'MMMM yyyy'),
                    highlight: x.s('month') == d.s('month'),
                  ),
              ],
            ),
          ),
        ],
        if (d.l('top_dishes').length > 1) ...[
          const Heading('Most quoted dishes', note: 'Last 90 days'),
          ParcCard(
            child: Bars(section: Section.costing, [
              for (final t in d.l('top_dishes').take(5)) (t.s('name') ?? '', t.i('count'), '${t.i('count')}'),
            ]),
          ),
        ],
        DayActivity.office('costing', tick: d.raw),
        const Heading('Menu'),
        MenuGrid(section: Section.costing, [
          MenuTile(
            CupertinoIcons.doc_text_fill,
            'Quotations',
            'Every quotation, its cost, margin and PDF',
            () => const QuotesView(),
          ),
          MenuTile(
            CupertinoIcons.calendar_badge_plus,
            'Coming events',
            'Confirmed orders, soonest first',
            () => const ComingEventsView(),
          ),
          MenuTile(
            Icons.restaurant_menu_rounded,
            'Dishes',
            '${d.i('dishes')} dishes with cost and profit',
            () => const DishesView(),
          ),
          MenuTile(
            CupertinoIcons.money_dollar_circle,
            'Rate list',
            d.i('rates_to_check') > 0
                ? '${d.i('rates_to_check')} market rates for Finance to check'
                : '${d.i('items')} items and market rates',
            () => const RatesView(),
          ),
          MenuTile(
            Icons.soup_kitchen_rounded,
            'Dish requests',
            d.i('open_requests') > 0 ? '${d.i('open_requests')} waiting for Finance' : 'Nothing waiting',
            () => const DishRequestsView(),
          ),
          MenuTile(
            CupertinoIcons.graph_square_fill,
            'Reports',
            'Months, rate changes, top dishes',
            () => const CostingReportsView(),
          ),
          MenuTile(
            CupertinoIcons.arrow_down_right,
            'Margin watch',
            'Approved below the margin policy',
            () => const QuotesView(low: true),
          ),
          MenuTile(
            CupertinoIcons.list_bullet,
            'Pricing rules',
            'Margins, discount, tax and targets',
            () => const PricingRulesView(),
          ),
        ]),
      ];
    },
  );
}

/// Confirmed orders that are still to come.
class ComingEventsView extends StatelessWidget {
  const ComingEventsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.costing,
    title: 'Coming events',
    blocks: (context, q, d) => [
      if (d.l('coming').isEmpty)
        const Message('No confirmed orders are coming up.', icon: CupertinoIcons.calendar_badge_minus),
      for (final r in d.l('coming')) QuoteCard(r),
    ],
  );
}

/// The last months, the biggest rate changes and the most quoted dishes.
class CostingReportsView extends StatelessWidget {
  const CostingReportsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.costing,
    title: 'Reports',
    blocks: (context, q, d) => [
      const Heading('Last 6 months'),
      ParcCard(child: MonthBars(d.l('trend'))),
      if (d.l('top_dishes').isNotEmpty) ...[
        const Heading('Most quoted dishes', note: 'Last 90 days'),
        ParcCard(
          child: Bars(section: Section.costing, [
            for (final t in d.l('top_dishes')) (t.s('name') ?? '', t.i('count'), '${t.i('count')}'),
          ]),
        ),
      ],
      if (d.l('movers').isNotEmpty) ...[
        Heading(
          'Biggest rate changes',
          note: 'Last 30 days',
          onMore: () => AppRoutes.push(const RatesView(show: 'changed')),
        ),
        ParcCard(
          child: Column(
            children: [
              for (final (i, h) in d.l('movers').indexed) ...[
                if (i > 0) Divider(height: 5.13.r, color: AppColor.line),
                RateChange(h),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

/// The month's money on the dark card.
class CostingHero extends StatelessWidget implements Flush {
  const CostingHero(this.d, {super.key});

  final J d;

  @override
  Widget build(BuildContext context) {
    final soft = AppColor.white.withValues(alpha: .72);
    return NightHero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Confirmed orders, ${dayText('${d.s('month')}-01', 'MMMM yyyy')}',
            style: AppText.small.copyWith(color: soft),
          ),
          SizedBox(height: 0.3.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: CountUp(
              'PKR ${money(d.n('won'))}',
              builder: (context, value) => Text(
                value,
                style: AppText.h1.copyWith(color: AppColor.goldLight, fontSize: 8.97.sp),
              ),
            ),
          ),
          Text('of PKR ${money(d.n('quoted'))} quoted', style: AppText.body.copyWith(color: soft)),
          SizedBox(height: 2.07.h),
          MiniStats(dark: true, [
            ('${d.i('quotations')}', 'Quotations'),
            (percent(d.n('margin_pct')), 'Average margin'),
            (d.has('conversion') ? '${d.i('conversion')}%' : '–', 'Orders won'),
          ]),
        ],
      ),
    );
  }
}

class QuotesView extends StatelessWidget {
  const QuotesView({super.key, this.status = '', this.low = false});

  final String status;

  /// Only the ones approved below the margin policy.
  final bool low;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.quotations,
    params: {if (status.isNotEmpty) 'status': status, if (low) 'show': 'low'},
    title: low ? 'Margin watch' : 'Quotations',
    filters: (context, q) {
      final c = q.data?.j('counts');
      return [
        SearchFilterBar(query: q, hint: 'Customer, number or phone'),
        OptionChips(q, 'status', [
          ('', 'All', null),
          if (!low) ('pending_approval', 'With Finance', c?.i('pending_approval')),
          ('approved', 'Approved', c?.i('approved')),
          ('sent', 'Sent', c?.i('sent')),
          ('confirmed', 'Confirmed', c?.i('confirmed')),
          if (!low) ...[('draft', 'Draft', c?.i('draft')), ('lost', 'Lost', c?.i('lost'))],
        ]),
      ];
    },
    empty: low ? 'Nothing was approved below the margin policy.' : 'No quotations match.',
    row: (context, r) => QuoteCard(r),
  );
}

/// The margin policy and each category's target.
class PricingRulesView extends StatelessWidget {
  const PricingRulesView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.pricingRules,
    title: 'Pricing rules',
    blocks: (context, q, d) => [
      const Heading('Margin and price'),
      ParcCard(
        child: Facts([
          ('Minimum margin', percent(d.n('min_margin_pct'))),
          ('Largest discount', percent(d.n('max_discount_pct'))),
          ('Premium above standard', percent(d.n('premium_uplift_pct'))),
          ('Prices rounded to', 'PKR ${d.i('round_to')}'),
        ]),
      ),
      const Heading('Costs and payment'),
      ParcCard(
        child: Facts([
          ('Catering cost', percent(d.n('catering_pct'))),
          ('Other cost on ingredients', percent(d.n('other_cost_pct'))),
          ('Sales tax', percent(d.n('tax_pct'))),
          ('Advance', percent(d.n('advance_pct'))),
          ('Quotation valid for', '${d.i('valid_days')} days'),
        ]),
      ),
      const Heading('Target gross profit', note: 'By category'),
      ParcCard(child: Facts([for (final c in d.l('categories')) (c.s('name') ?? '', percent(c.n('target_gp_pct')))])),
    ],
  );
}
