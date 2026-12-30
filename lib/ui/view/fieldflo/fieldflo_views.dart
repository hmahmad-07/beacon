import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../people/day_view.dart';
import '../people/people_view.dart';
import '../people/person_widgets.dart';
import 'order_lines.dart';
import 'visit_view.dart';

const _eyebrow = 'FieldFlo';

/// FieldFlo: the day's totals and every report.
class FieldFloView extends StatelessWidget {
  const FieldFloView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/fieldflo/daily',
    fresh: true,
    title: 'FieldFlo',
    eyebrow: 'Field activity',
    filters: (context, q) => [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 5.77.w),
        child: DaySwitch(q),
      ),
    ],
    blocks: (context, q, d) {
      final t = d.j('totals');
      final admin = context.read<ParcSession>().isAdmin;
      return [
        TeamHero(t),
        const Heading('Reports'),
        MenuGrid(section: Section.fieldflo, [
          MenuTile(
            Icons.directions_walk_rounded,
            'Daily activity',
            'Who came in, visits and sales',
            () => DailyView(date: d.s('date')),
          ),
          MenuTile(
            Icons.calendar_month_rounded,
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
            Icons.receipt_long_rounded,
            'Orders and sales',
            'By order, salesman and product',
            () => const OrdersView(),
          ),
          if (admin) ...[
            MenuTile(Icons.sell_rounded, 'SKUs and rates', 'Products and their rate range', () => const SkusView()),
            MenuTile(Icons.store_mall_directory_rounded, 'Shops', 'Shops and their salesman', () => const ShopsView()),
          ],
        ]),
      ];
    },
  );
}

/// Dark card with the team's day in numbers.
class TeamHero extends StatelessWidget {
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
                    Text('Booked value', style: P.small.copyWith(color: Colors.white.withValues(alpha: .7))),
                    SizedBox(height: 0.3.h),
                    FittedBox(
                      child: Text(
                        'PKR ${money(t.n('value'))}',
                        style: P.h1.copyWith(color: P.goldLight, fontSize: 8.97.sp),
                      ),
                    ),
                    SizedBox(height: 0.59.h),
                    Text(
                      '$present of $people people active',
                      style: P.body.copyWith(color: Colors.white.withValues(alpha: .85)),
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
    path: '/fieldflo/daily',
    params: {'date': date ?? isoDay(pkToday())},
    title: 'Daily activity',
    eyebrow: _eyebrow,
    actions: (context, q) => [SearchFilterBar(query: q, sites: true, roles: true, app: 'fieldflo').button],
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
    path: '/fieldflo/attendance',
    params: const {'range': 'today'},
    title: 'Attendance',
    eyebrow: _eyebrow,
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
                                  style: P.title.copyWith(fontSize: 3.9.sp),
                                  children: [
                                    TextSpan(text: '\n${m.s('address') ?? 'No address'}', style: P.small),
                                    if (m.s('reason') != null)
                                      TextSpan(
                                        text: '\nReason: ${m.s('reason')}',
                                        style: P.small.copyWith(color: P.warn),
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
    path: '/fieldflo/visits',
    params: const {'range': 'today'},
    title: 'Visits',
    eyebrow: _eyebrow,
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
                    Text(v.s('place') ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: P.title),
                    Text([when(v.s('at')), v.s('channel')].whereType<String>().join(' · '), style: P.small),
                  ],
                ),
              ),
              SizedBox(width: 2.56.w),
              ToneTag.of(v.j('result')),
            ],
          ),
          Divider(height: 7.05.r, color: P.line),
          Row(
            children: [
              Avatar(v.j('person'), size: 8.33.r),
              SizedBox(width: 2.56.w),
              Expanded(
                child: Text(
                  titleCase(v.j('person').s('name') ?? ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: P.body.copyWith(fontSize: 3.61.sp),
                ),
              ),
              if (v.i('value') > 0) Text('PKR ${money(v.n('value'))}', style: P.title.copyWith(color: P.goldText)),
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
    path: '/fieldflo/orders',
    params: const {'range': 'today'},
    title: 'Orders and sales',
    eyebrow: _eyebrow,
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
              Text('Sales · ${rangeText(q)}', style: P.small.copyWith(color: Colors.white.withValues(alpha: .7))),
              FittedBox(
                child: Text(
                  'PKR ${money(t.n('amount'))}',
                  style: P.h1.copyWith(color: P.goldLight, fontSize: 8.97.sp),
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
        if (skus.isNotEmpty) ...[
          const Heading('By product'),
          ParcCard(
            child: Column(
              children: [
                for (final s in skus)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 1.04.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.s('name') ?? '', style: P.title.copyWith(fontSize: 4.2.sp)),
                              Text(
                                [
                                  '${money(s.n('pcs'))} pcs',
                                  if (s.i('box') > 0) '${money(s.n('box'))} box',
                                  if (s.i('foc') > 0) '${money(s.n('foc'))} FOC',
                                  'avg ${rate(s.n('avg'))}',
                                ].join(' · '),
                                style: P.small,
                              ),
                            ],
                          ),
                        ),
                        Text(money(s.n('amount')), style: P.title),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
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
              Expanded(
                child: Text(o.s('place') ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: P.title),
              ),
              ToneTag(o.b('productive') ? 'Productive' : 'Not productive', tone: o.b('productive') ? 'ok' : 'bad'),
            ],
          ),
          Text(
            '#${o.i('id')} · ${when(o.s('at'))} · ${titleCase(o.j('person').s('name') ?? '')}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: P.small,
          ),
          if (o.b('productive') && o.l('items').isNotEmpty) ...[
            SizedBox(height: 1.48.h),
            OrderLines(o.l('items'), total: o.n('amount')),
          ] else if (o.s('remarks') != null) ...[
            SizedBox(height: 0.89.h),
            Text('“${o.s('remarks')}”', style: P.body.copyWith(fontSize: 3.61.sp)),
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
    path: '/fieldflo/skus',
    title: 'SKUs and rates',
    eyebrow: _eyebrow,
    blocks: (context, q, d) => [
      Text('${d.l('rows').length} products, ${d.i('in_app')} shown in the FieldFlo app.', style: P.body),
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
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFE8F6FA), Color(0xFFFBF3DF)])),
      child: Center(
        child: Text(
          (s.s('name') ?? '?')[0],
          style: TextStyle(fontSize: 10.9.sp, fontWeight: FontWeight.w800, color: P.info),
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
            Text(s.s('name') ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: P.title),
            Text(
              s.s('subtitle') ?? '${s.i('pcs_per_unit')} pcs per unit',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: P.small,
            ),
            SizedBox(height: 0.89.h),
            FittedBox(
              child: Text(
                low == high ? 'Rs ${rate(low)}' : 'Rs ${rate(low)} – ${rate(high)}',
                style: P.title.copyWith(color: P.goldText),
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
    path: '/fieldflo/shops',
    title: 'Shops',
    eyebrow: _eyebrow,
    filters: (context, q) => [SearchFilterBar(query: q, hint: 'Name, code, address or phone')],
    blocks: (context, q, d) => [
      Padding(
        padding: EdgeInsets.only(bottom: 1.48.h),
        child: Text('${d.i('total')} shops', style: P.small),
      ),
    ],
    empty: 'No shops found.',
    row: (context, s) => ParcCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradientIcon(Icons.store_rounded, section: Section.fieldflo, size: 12.82.r),
          SizedBox(width: 3.85.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.s('name') ?? '', style: P.title),
                Text([s.s('code'), s.s('phone')].whereType<String>().join(' · '), style: P.small),
                if (s.s('address') != null) Text(s.s('address')!, style: P.small),
                Text('Salesman: ${titleCase(s.s('salesman') ?? 'not set')}', style: P.small.copyWith(color: P.ink2)),
              ],
            ),
          ),
          ToneTag(s.b('active') ? 'Active' : 'Closed', tone: s.b('active') ? 'ok' : 'bad'),
        ],
      ),
    ),
  );
}
