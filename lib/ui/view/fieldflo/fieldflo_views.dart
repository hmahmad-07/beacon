import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/motion.dart';
import '../../parc/page.dart';
import '../../parc/charts.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../people/day_view.dart';
import '../notices/day_activity.dart';
import '../people/people_view.dart';
import '../people/person_widgets.dart';
import 'order_lines.dart';
import 'visit_view.dart';
import '../../../core/network/api_paths.dart';

/// FieldFlo: the day's totals and every report.
class FieldFloView extends StatelessWidget {
  const FieldFloView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.fieldfloDaily,
    params: const {'trend': '1'},
    fresh: true,
    title: 'FieldFlo',
    filters: (context, q) => [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 5.77.w),
        child: DaySwitch(q),
      ),
    ],
    blocks: (context, q, d) {
      final t = d.j('totals');
      final admin = context.read<ParcSession>().isAdmin;
      final week = d.l('trend');
      final best = [
        for (final r in d.l('rows'))
          if ((r.n('value') ?? 0) > 0) r,
      ]..sort((a, b) => b.n('value')!.compareTo(a.n('value')!));
      return [
        TeamHero(t),
        if (week.any((x) => x.i('visits') > 0)) ...[
          const Heading('Booked value', note: 'Last 7 days'),
          ParcCard(
            child: BarChart(
              color: Section.fieldflo.dark,
              text: (n) => 'PKR ${money(n)}',
              bars: [
                for (final x in week)
                  ChartBar(
                    dayText(x.s('date'), 'EEE'),
                    (x.n('value') ?? 0).toDouble(),
                    full: dayText(x.s('date'), 'EEEE, d MMMM'),
                    note: '${x.i('visits')} visits · ${x.i('productive')} with an order · ${x.i('present')} people',
                    highlight: x.s('date') == d.s('date'),
                  ),
              ],
            ),
          ),
        ],
        if (t.i('visits') > 0) ...[
          const Heading('Visits'),
          ParcCard(
            child: RingChart(
              center: '${t.i('visits')}',
              note: 'visits',
              shares: false,
              parts: [
                (
                  name: 'With an order',
                  value: t.i('productive').toDouble(),
                  text: '${t.i('productive')}',
                  color: Section.fieldflo.dark,
                ),
                (
                  name: 'No order',
                  value: (t.i('visits') - t.i('productive')).clamp(0, 1 << 30).toDouble(),
                  text: '${(t.i('visits') - t.i('productive')).clamp(0, 1 << 30)}',
                  color: AppColor.rest,
                ),
              ],
            ),
          ),
        ],
        if (best.isNotEmpty) ...[
          const Heading('Best of the day'),
          ParcCard(
            child: Bars(section: Section.fieldflo, [
              for (final r in best.take(5))
                (r.j('person').s('name') ?? '', r.n('value') ?? 0, 'PKR ${money(r.n('value'))}'),
            ]),
          ),
        ],
        DayActivity(
          ApiPath.fieldfloActivity,
          params: {'date': d.s('date') ?? ''},
          day: d.s('date'),
          tick: d.raw,
          onAll: () => AppRoutes.push(DailyView(date: d.s('date'))),
        ),
        const Heading('Menu'),
        MenuGrid(section: Section.fieldflo, [
          MenuTile(
            Icons.directions_walk_rounded,
            'Daily activity',
            'Who came in, visits and sales',
            () => DailyView(date: d.s('date')),
          ),
          MenuTile(
            CupertinoIcons.calendar,
            'People and months',
            'Each person, day by day, PDF',
            () => const PeopleView(app: 'fieldflo'),
          ),
          MenuTile(
            Icons.fingerprint_rounded,
            'Attendance',
            'Check-in and check-out with selfie',
            () => const AttendanceView(),
          ),
          MenuTile(Icons.storefront_rounded, 'Visits', 'Shops visited and the result', () => const VisitsView()),
          MenuTile(
            CupertinoIcons.doc_text_fill,
            'Orders and sales',
            'By order, salesman and product',
            () => const OrdersView(),
          ),
          if (admin) ...[
            MenuTile(
              CupertinoIcons.tag_fill,
              'SKUs and rates',
              'Products and their rate range',
              () => const SkusView(),
            ),
            MenuTile(Icons.store_mall_directory_rounded, 'Shops', 'Shops and their salesman', () => const ShopsView()),
          ],
        ]),
      ];
    },
  );
}

/// Dark card with the team's day in numbers.
class TeamHero extends StatelessWidget implements Flush {
  const TeamHero(this.t, {super.key});

  final J t;

  @override
  Widget build(BuildContext context) {
    final people = t.i('people'), present = t.i('present');
    return NightHero(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Booked value', style: AppText.small.copyWith(color: AppColor.white.withValues(alpha: .7))),
                    SizedBox(height: 0.3.h),
                    FittedBox(
                      child: Text(
                        'PKR ${money(t.n('value'))}',
                        style: AppText.h1.copyWith(color: AppColor.goldLight, fontSize: 8.97.sp),
                      ),
                    ),
                    SizedBox(height: 0.59.h),
                    Text(
                      '$present of $people people active',
                      style: AppText.body.copyWith(color: AppColor.white.withValues(alpha: .85)),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 3.21.w),
              PercentRing(people == 0 ? 0 : (present * 100 / people).round(), size: 23.72.r, dark: true),
            ],
          ),
          SizedBox(height: 2.37.h),
          MiniStats(dark: true, [
            ('${t.i('checked_in')}', 'In'),
            ('${t.i('checked_out')}', 'Out'),
            ('${t.i('visits')}', 'Visits'),
            ('${t.i('productive')}', 'Productive'),
            (t.i('on_duty') == 0 ? '–' : duration(t.n('on_duty')), 'On duty'),
          ]),
        ],
      ),
    );
  }
}

/// One person's line on one day. Opens the full day.
class DayRow extends StatelessWidget {
  const DayRow(this.r, {super.key});

  final J r;

  @override
  Widget build(BuildContext context) {
    final person = r.j('person');
    final present = r.b('present'), sales = r.b('sales');
    return Opacity(
      opacity: present ? 1 : .66,
      child: ParcCard(
        edge: unitBrand(person.j('site').s('key')).main,
        onTap: () => AppRoutes.push(DayView(userId: person.i('id'), date: r.s('date')!)),
        child: Column(
          children: [
            PersonHead(
              person,
              line: [person.s('code'), r.s('role'), person.j('site').s('label')].whereType<String>().join(' · '),
              end: ToneTag.of(r.j('status')),
            ),
            if (present) ...[
              SizedBox(height: 1.78.h),
              MiniStats([
                (r.s('check_in') ?? '–', 'In'),
                (r.s('check_out') ?? '–', 'Out'),
                ('${r.i('visits')}', 'Visits'),
                if (sales) ('${r.i('productive')}', 'Productive'),
                if (sales) (money(r.n('value')), 'PKR'),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

class DailyView extends StatelessWidget {
  const DailyView({super.key, this.date});

  final String? date;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.fieldfloDaily,
    params: {'date': date ?? isoDay(pkToday())},
    title: 'Daily activity',
    filters: (context, q) => [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 5.77.w),
        child: DaySwitch(q),
      ),
      SiteChips(q),
      OptionChips(q, 'show', const [
        ('', 'Everyone', null),
        ('present', 'Active', null),
        ('absent', 'No activity', null),
      ]),
    ],
    blocks: (context, q, d) => [TeamHero(d.j('totals')), SizedBox(height: 2.07.h)],
    row: (context, r) => DayRow(r),
    empty: 'No one on FieldFlo matches.',
  );
}

class AttendanceView extends StatelessWidget {
  const AttendanceView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.attendance,
    params: const {'range': 'today'},
    title: 'Attendance',
    export: 'fieldflo-attendance',
    filters: (context, q) {
      final c = q.data?.j('counts') ?? const J({});
      int? n(String key) => q.param('result').isEmpty && !c.isEmpty ? c.i(key) : null;
      return [
        SearchFilterBar(
          query: q,
          hint: 'Name or employee code',
          sites: true,
          people: true,
          dates: true,
          app: 'fieldflo',
        ),
        RangeChips(q),
        OptionChips(q, 'result', [
          ('', 'All', null),
          ('in', 'On duty', n('in')),
          ('out', 'Checked out', n('out')),
          ('none', 'Not marked', n('none')),
        ]),
      ];
    },
    row: (context, r) {
      final person = r.j('person');
      final marks = [('In', r.j('in')), ('Out', r.j('out'))];
      final photos = [for (final m in marks) ?m.$2.s('photo')];
      return ParcCard(
        edge: unitBrand(person.j('site').s('key')).main,
        onTap: () => AppRoutes.push(DayView(userId: person.i('id'), date: r.s('date')!)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PersonHead(
              person,
              line: '${person.s('code')} · ${dayText(r.s('date'), 'EEE, d MMM')}',
              end: ToneTag.of(r.j('status')),
            ),
            if (r.has('in') || r.has('out')) ...[
              SizedBox(height: 1.78.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (label, m) in marks)
                          if (!m.isEmpty)
                            Padding(
                              padding: EdgeInsets.only(bottom: 0.59.h),
                              child: Text.rich(
                                TextSpan(
                                  text: '$label  ${m.s('time') ?? '–'}',
                                  style: AppText.title.copyWith(fontSize: 3.9.sp),
                                  children: [
                                    TextSpan(text: '\n${m.s('address') ?? 'No address'}', style: AppText.small),
                                    if (m.s('reason') != null)
                                      TextSpan(
                                        text: '\nReason: ${m.s('reason')}',
                                        style: AppText.small.copyWith(color: AppColor.warn),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                  if (photos.isNotEmpty) PhotoStrip(photos, size: 15.38.r),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );
}

class VisitsView extends StatelessWidget {
  const VisitsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.visits,
    params: const {'range': 'today'},
    title: 'Visits',
    export: 'fieldflo-visits',
    filters: (context, q) {
      final c = q.data?.j('counts') ?? const J({});
      int? n(String key) => q.param('result').isEmpty && !c.isEmpty ? c.i(key) : null;
      return [
        SearchFilterBar(
          query: q,
          hint: 'Shop, owner, address or phone',
          sites: true,
          people: true,
          dates: true,
          app: 'fieldflo',
        ),
        RangeChips(q),
        OptionChips(q, 'result', [
          ('', 'All', q.param('result').isEmpty ? q.data?.i('total') : null),
          ('productive', 'Productive', n('productive')),
          ('not_productive', 'Not productive', n('not_productive')),
          ('none', 'No order yet', n('none')),
          ('activity', 'Activity', n('activity')),
          ('staff', 'Staff visit', n('staff')),
        ]),
      ];
    },
    row: (context, v) => ParcCard(
      onTap: () => AppRoutes.push(VisitView(id: v.i('id'))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GradientIcon(Icons.storefront_rounded, section: Section.fieldflo, size: 12.82.r),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.s('place') ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.title),
                    SizedBox(height: 0.59.h),
                    ToneTag.of(v.j('result')),
                  ],
                ),
              ),
              SizedBox(width: 1.92.w),
              Icon(CupertinoIcons.chevron_right, size: 4.81.r, color: AppColor.muted),
            ],
          ),
          SizedBox(height: 1.48.h),
          ChipWrap([
            InfoChip(CupertinoIcons.clock, when(v.s('at'))),
            if (v.s('channel') != null) InfoChip(CupertinoIcons.tag, titleCase(v.s('channel')!)),
          ]),
          Divider(height: 7.05.r, color: AppColor.line),
          Row(
            children: [
              Avatar(v.j('person'), size: 8.33.r),
              SizedBox(width: 2.56.w),
              Expanded(
                child: Text(
                  titleCase(v.j('person').s('name') ?? ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(fontSize: 3.61.sp),
                ),
              ),
              if (v.i('value') > 0)
                Text('PKR ${money(v.n('value'))}', style: AppText.title.copyWith(color: AppColor.goldText)),
            ],
          ),
        ],
      ),
    ),
  );
}

class OrdersView extends StatelessWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.orders,
    params: const {'range': 'today'},
    title: 'Orders and sales',
    export: 'fieldflo-orders',
    filters: (context, q) => [
      SearchFilterBar(query: q, hint: 'Shop name', sites: true, people: true, dates: true, app: 'fieldflo'),
      RangeChips(q),
      OptionChips(q, 'result', const [
        ('', 'All', null),
        ('productive', 'Productive', null),
        ('not_productive', 'Not productive', null),
      ]),
    ],
    blocks: (context, q, d) {
      final t = d.j('totals');
      final sellers = d.l('by_salesman'), skus = d.l('by_sku');
      return [
        NightHero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sales · ${rangeText(q)}',
                style: AppText.small.copyWith(color: AppColor.white.withValues(alpha: .7)),
              ),
              FittedBox(
                child: Text(
                  'PKR ${money(t.n('amount'))}',
                  style: AppText.h1.copyWith(color: AppColor.goldLight, fontSize: 8.97.sp),
                ),
              ),
              SizedBox(height: 2.07.h),
              MiniStats(dark: true, [
                ('${t.i('orders')}', 'Entries'),
                ('${t.i('productive')}', 'Productive'),
                ('${t.i('not_productive')}', 'Not productive'),
              ]),
            ],
          ),
        ),
        if (sellers.any((s) => s.i('amount') > 0)) ...[
          const Heading('By salesman'),
          ParcCard(
            child: Bars(section: Section.fieldflo, [
              for (final s in sellers)
                (
                  '${titleCase(s.j('person').s('name') ?? '')}  (${s.i('productive')}/${s.i('orders')})',
                  s.n('amount') ?? 0,
                  money(s.n('amount')),
                ),
            ]),
          ),
        ],
        if (skus.isNotEmpty) ...[const Heading('By product'), ParcCard(child: ProductTiles(skus))],
        const Heading('Orders'),
      ];
    },
    row: (context, o) => ParcCard(
      onTap: () => AppRoutes.push(VisitView(id: o.i('visit_id'))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientIcon(
                o.b('productive') ? CupertinoIcons.cart_fill : Icons.storefront_rounded,
                section: Section.fieldflo,
                size: 12.82.r,
              ),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(o.s('place') ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.title),
                    Text('Entry #${o.i('id')}', style: AppText.small),
                  ],
                ),
              ),
              SizedBox(width: 2.56.w),
              ToneTag(o.b('productive') ? 'Productive' : 'Not productive', tone: o.b('productive') ? 'ok' : 'bad'),
            ],
          ),
          SizedBox(height: 1.33.h),
          ChipWrap([
            InfoChip(CupertinoIcons.clock, when(o.s('at'))),
            InfoChip(CupertinoIcons.person, titleCase(o.j('person').s('name') ?? '')),
          ]),
          if (o.b('productive') && o.l('items').isNotEmpty) ...[
            SizedBox(height: 1.48.h),
            OrderLines(o.l('items'), total: o.n('amount')),
          ] else if (o.s('remarks') != null) ...[
            SizedBox(height: 1.18.h),
            RemarkBox(o.s('remarks')!),
          ],
        ],
      ),
    ),
  );
}

class SkusView extends StatelessWidget {
  const SkusView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.skus,
    title: 'SKUs and rates',
    blocks: (context, q, d) => [
      Text('${d.l('rows').length} products, ${d.i('in_app')} shown in the FieldFlo app.', style: AppText.body),
      SizedBox(height: 1.78.h),
      LayoutBuilder(
        builder: (context, box) => Wrap(
          spacing: 3.85.r,
          runSpacing: 3.85.r,
          children: [for (final s in d.l('rows')) SizedBox(width: (box.maxWidth - 3.85.r) / 2 - .1, child: _Sku(s))],
        ),
      ),
    ],
  );
}

class _Sku extends StatelessWidget {
  const _Sku(this.s);

  final J s;

  @override
  Widget build(BuildContext context) {
    final empty = DecoratedBox(
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColor.infoSoft, AppColor.goldSoft])),
      child: Center(
        child: Text(
          (s.s('name') ?? '?')[0],
          style: TextStyle(fontSize: 10.9.sp, fontWeight: FontWeight.w800, color: AppColor.info),
        ),
      ),
    );
    final low = s.n('min_rate'), high = s.n('max_rate');
    return Opacity(
      opacity: s.b('active') ? 1 : .6,
      child: ParcCard(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.all(3.21.r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(4.49.r),
              child: SizedBox(
                height: 30.77.r,
                width: double.infinity,
                child: s.s('photo') == null ? empty : NetPhoto(s.s('photo')!, fit: BoxFit.contain, fallback: empty),
              ),
            ),
            SizedBox(height: 1.48.h),
            Text(s.s('name') ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title),
            Text(
              s.s('subtitle') ?? '${s.i('pcs_per_unit')} pcs per unit',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small,
            ),
            SizedBox(height: 0.89.h),
            FittedBox(
              child: Text(
                low == high ? 'Rs ${rate(low)}' : 'Rs ${rate(low)} – ${rate(high)}',
                style: AppText.title.copyWith(color: AppColor.goldText),
              ),
            ),
            SizedBox(height: 1.18.h),
            Wrap(
              spacing: 1.92.r,
              runSpacing: 1.92.r,
              children: [
                ToneTag(s.b('active') ? 'Active' : 'Hidden', tone: s.b('active') ? 'ok' : 'bad'),
                if (s.b('foc')) const ToneTag('FOC', tone: 'info'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ShopsView extends StatelessWidget {
  const ShopsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.shops,
    title: 'Shops',
    filters: (context, q) => [SearchFilterBar(query: q, hint: 'Name, code, address or phone')],
    blocks: (context, q, d) => [
      Padding(
        padding: EdgeInsets.only(bottom: 1.48.h),
        child: Text('${d.i('total')} shops', style: AppText.small),
      ),
    ],
    empty: 'No shops found.',
    row: (context, s) => ParcCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientIcon(Icons.store_rounded, section: Section.fieldflo, size: 12.82.r),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.s('name') ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.title),
                    if (s.s('code') != null) Text(s.s('code')!, style: AppText.small),
                  ],
                ),
              ),
              SizedBox(width: 2.56.w),
              ToneTag(s.b('active') ? 'Active' : 'Closed', tone: s.b('active') ? 'ok' : 'bad'),
            ],
          ),
          SizedBox(height: 1.33.h),
          ChipWrap([
            InfoChip(CupertinoIcons.person, titleCase(s.s('salesman') ?? 'No salesman')),
            if (s.s('phone') != null) InfoChip(CupertinoIcons.phone, s.s('phone')!),
            if (s.s('address') != null) InfoChip(CupertinoIcons.location, s.s('address')!),
          ]),
        ],
      ),
    ),
  );
}
