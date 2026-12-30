import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/controllers/api_query.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../notices/day_activity.dart';
import 'device_view.dart';

/// CorpGuard: how many phones are online, what needs attention, and the menu.
class CorpGuardView extends StatelessWidget {
  const CorpGuardView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard',
    fresh: true,
    title: 'CorpGuard',
    blocks: (context, q, d) {
      final t = d.j('totals');
      final phones = t.i('phones');
      void open({String status = '', String compliance = '', String site = ''}) =>
          AppRoutes.push(DevicesView(status: status, compliance: compliance, site: site));
      return [
        NightHero(
          colors: (Section.corpguard.light, Section.corpguard.dark),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Phones online', style: P.small.copyWith(color: Colors.white.withValues(alpha: .7))),
                        Text.rich(
                          TextSpan(
                            text: '${t.i('online')}',
                            children: [
                              TextSpan(
                                text: ' of $phones',
                                style: TextStyle(fontSize: 5.45.sp, color: Colors.white.withValues(alpha: .7)),
                              ),
                            ],
                          ),
                          style: P.h1.copyWith(color: const Color(0xFF67E8F9), fontSize: 10.26.sp),
                        ),
                        SizedBox(height: 1.48.h),
                        PillButton('All phones', trailing: CupertinoIcons.arrow_right, onTap: open),
                      ],
                    ),
                  ),
                  PercentRing(phones == 0 ? 0 : (t.i('online') * 100 / phones).round(), size: 26.28.r, dark: true),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 2.07.h),
        StatGrid([
          Stat(
            '${t.i('attention')}',
            'Need attention',
            icon: CupertinoIcons.exclamationmark_triangle,
            onTap: () => open(compliance: 'attention'),
          ),
          Stat(
            '${t.i('offline')}',
            'Offline',
            icon: CupertinoIcons.wifi_slash,
            onTap: () => open(status: 'offline'),
          ),
          Stat(
            '${t.i('silent')}',
            'Not checking in',
            icon: CupertinoIcons.bell_slash_fill,
            onTap: () => open(status: 'silent'),
          ),
          Stat(
            '${t.i('codes_open')}',
            'Open enrollment codes',
            icon: CupertinoIcons.qrcode,
            onTap: () => AppRoutes.push(const EnrollView()),
          ),
        ]),
        DayActivity(
          '/corpguard/events',
          params: const {'view': 'events'},
          make: _today,
          tick: d.raw,
          onAll: () => AppRoutes.push(const EventsView()),
        ),
        const Heading('Menu'),
        MenuGrid(section: Section.corpguard, [
          MenuTile(
            CupertinoIcons.device_phone_portrait,
            'Phones',
            'Status, battery, storage, security',
            () => const DevicesView(),
          ),
          MenuTile(
            CupertinoIcons.graph_square_fill,
            'Statistics',
            'By site, use, Android versions',
            () => const PhoneStatsView(),
          ),
          MenuTile(
            CupertinoIcons.square_grid_2x2_fill,
            'Installed apps',
            'Every app and its versions',
            () => const AppsView(),
          ),
          MenuTile(CupertinoIcons.timer, 'App usage', 'Time on screen per app and phone', () => const UsageView()),
          MenuTile(
            CupertinoIcons.bolt_fill,
            'Events and sync',
            'Security events, sync history',
            () => const EventsView(),
          ),
          MenuTile(
            CupertinoIcons.qrcode_viewfinder,
            'Enrollment codes',
            'Open, used and expired',
            () => const EnrollView(),
          ),
          MenuTile(
            CupertinoIcons.doc_text_search,
            'Policies',
            'What is collected, and the rules',
            () => const PoliciesView(),
          ),
        ]),
        if (phones == 0) const Message('No phones enrolled yet.', icon: CupertinoIcons.device_phone_portrait),
      ];
    },
  );
}

/// An event of today in the shape of a notification.
J? _today(J e) => !(e.s('at') ?? '').startsWith(isoDay(pkToday()))
    ? null
    : J({
        'kind': e.s('severity') == 'info' ? 'cg_change' : 'cg_alert',
        'title': e.s('device'),
        'body': e.s('text'),
        'at': e.s('at'),
        'link': 'device',
        'link_id': e.i('device_id'),
      });

/// The company phones in numbers: by site, use, apps and Android versions.
class PhoneStatsView extends StatelessWidget {
  const PhoneStatsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard',
    title: 'Statistics',
    blocks: (context, q, d) {
      final t = d.j('totals');
      final phones = t.i('phones');
      void open({String site = ''}) => AppRoutes.push(DevicesView(site: site));
      List<(String, num, String)> bars(String key) => [
        for (final r in d.l(key)) (r.s('label') ?? '', r.n('n') ?? 0, '${r.i('n')}'),
      ];
      return [
        const Heading('By site'),
        for (final s in d.l('sites'))
          ParcCard(
            onTap: () => open(site: '${s.j('site').i('id')}'),
            child: Row(
              children: [
                if (unitBrand(s.j('site').s('key')).logo != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3.85.r),
                    child: Image.asset(unitBrand(s.j('site').s('key')).logo!, width: 13.46.r, height: 13.46.r),
                  ),
                  SizedBox(width: 3.85.w),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.j('site').s('name') ?? '', style: P.title),
                      Text(
                        '${s.i('online')} of ${s.i('total')} online'
                        '${s.i('attention') > 0 ? ' · ${s.i('attention')} need attention' : ''}',
                        style: P.small,
                      ),
                    ],
                  ),
                ),
                Text('${s.i('total')}', style: P.h2),
              ],
            ),
          ),
        if (d.l('top_usage').isNotEmpty) ...[
          Heading('Most used apps', note: 'Last 7 days', onMore: () => AppRoutes.push(const UsageView())),
          ParcCard(
            child: Bars(section: Section.corpguard, [
              for (final a in d.l('top_usage')) (a.s('label') ?? '', a.n('seconds') ?? 0, duration(a.n('seconds'))),
            ]),
          ),
        ],
        if (d.l('top_apps').isNotEmpty) ...[
          Heading('Most installed apps', onMore: () => AppRoutes.push(const AppsView())),
          ParcCard(child: Bars(bars('top_apps'), section: Section.corpguard)),
        ],
        if (phones > 0) ...[
          const Heading('Android versions'),
          ParcCard(child: Bars(bars('android'), section: Section.corpguard)),
          Heading(
            'Security update age',
            note: '${t.i('low_storage')} low on storage · ${t.i('low_battery')} low on battery',
          ),
          ParcCard(child: Bars(bars('patches'), section: Section.corpguard)),
        ],
        if (phones == 0) const Message('No phones enrolled yet.', icon: CupertinoIcons.device_phone_portrait),
      ];
    },
  );
}

class DeviceRow extends StatelessWidget {
  const DeviceRow(this.d, {super.key});

  final J d;

  @override
  Widget build(BuildContext context) {
    final battery = d.n('battery');
    final issues = d.strings('issues');
    return ParcCard(
      edge: unitBrand(d.j('site').s('key')).main,
      onTap: () => AppRoutes.push(DeviceView(id: d.i('id'))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GradientIcon(CupertinoIcons.device_phone_portrait, section: Section.corpguard, size: 13.46.r),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.s('title') ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: P.title),
                    Text(
                      titleCase(d.j('person').s('name') ?? 'No employee'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: P.small,
                    ),
                  ],
                ),
              ),
              ToneTag.of(d.j('state')),
            ],
          ),
          SizedBox(height: 1.48.h),
          ChipWrap([
            InfoChip(
              d.b('charging') ? CupertinoIcons.battery_charging : CupertinoIcons.battery_100,
              battery == null ? '–' : '$battery%',
              tone: battery != null && battery < 20 ? 'bad' : null,
            ),
            InfoChip(CupertinoIcons.archivebox, '${bytes(d.n('storage_free'))} free'),
            InfoChip(CupertinoIcons.clock, when(d.s('last_seen'), 'd MMM, hh:mm a')),
          ]),
          if (issues.isNotEmpty) ...[
            SizedBox(height: 1.18.h),
            Text(
              issues.take(2).join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: P.small.copyWith(color: P.warn, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

/// One event with its severity.
class EventLine extends StatelessWidget {
  const EventLine(this.e, {super.key, this.device = true});

  final J e;
  final bool device;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = switch (e.s('severity')) {
      'critical' => (CupertinoIcons.exclamationmark_circle_fill, 'bad'),
      'warning' => (CupertinoIcons.exclamationmark_triangle_fill, 'warn'),
      _ => (CupertinoIcons.info_circle_fill, 'info'),
    };
    final (fg, bg) = toneColors(tone);
    return InkWell(
      onTap: device ? () => AppRoutes.push(DeviceView(id: e.i('device_id'))) : null,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 1.04.h),
        child: Row(
          children: [
            CircleAvatar(
              radius: 5.13.r,
              backgroundColor: bg,
              child: Icon(icon, size: 5.45.r, color: fg),
            ),
            SizedBox(width: 3.53.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.s('text') ?? '',
                    style: P.body.copyWith(color: P.ink, fontSize: 3.9.sp),
                  ),
                  Text(
                    [if (device) e.s('device'), when(e.s('at'))].whereType<String>().join(' · '),
                    style: P.small.copyWith(fontSize: 3.03.sp),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DevicesView extends StatelessWidget {
  const DevicesView({super.key, this.status = '', this.compliance = '', this.site = ''});

  final String status, compliance, site;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/devices',
    params: {'status': status, 'compliance': compliance, 'site': site},
    title: 'Phones',
    export: 'corpguard-devices',
    filters: (context, q) => [
      SearchFilterBar(query: q, hint: 'Phone, model or employee'),
      SiteChips(q),
      ChipRow(children: _states(q)),
    ],
    blocks: (context, q, d) => [
      Padding(
        padding: EdgeInsets.only(bottom: 1.48.h),
        child: Text('${d.i('total')} phones', style: P.small),
      ),
    ],
    empty: 'No phones for these filters.',
    row: (context, d) => DeviceRow(d),
  );

  List<Widget> _states(ApiQuery q) {
    final none = q.param('status').isEmpty && q.param('compliance').isEmpty;
    return [
      ParcChip('All', on: none, onTap: () => q.set({'status': '', 'compliance': ''})),
      ParcChip(
        'Needs attention',
        on: q.param('compliance') == 'attention',
        onTap: () => q.set({'status': '', 'compliance': 'attention'}),
      ),
      for (final (key, label) in [
        ('online', 'Online'),
        ('offline', 'Offline'),
        ('silent', 'Not checking in'),
        ('never', 'Never synced'),
        ('revoked', 'Removed'),
      ])
        ParcChip(label, on: q.param('status') == key, onTap: () => q.set({'status': key, 'compliance': ''})),
    ];
  }
}

class UsageView extends StatelessWidget {
  const UsageView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/usage',
    title: 'App usage',
    export: 'corpguard-usage',
    filters: (context, q) => [
      SearchFilterBar(query: q, hint: 'App name or package'),
      SiteChips(q),
      ChipRow(
        children: [
          ParcChip('Last 7 days', on: q.param('from').isEmpty, onTap: () => q.set({'from': '', 'to': ''})),
          ParcChip(
            q.param('from').isEmpty ? 'Choose dates' : rangeText(q),
            on: q.param('from').isNotEmpty,
            onTap: () => pickRange(context, q),
          ),
        ],
      ),
    ],
    blocks: (context, q, d) => [
      Text(
        '${dayText(d.s('from'), 'd MMM')} to ${dayText(d.s('to'), 'd MMM yyyy')} · '
        '${d.i('with_access')} of ${d.i('device_count')} phones allow usage access',
        style: P.small,
      ),
      if (d.l('phones').isNotEmpty) ...[
        const Heading('By phone'),
        ParcCard(
          child: Bars(section: Section.corpguard, [
            for (final p in d.l('phones').take(8)) (p.s('title') ?? '', p.n('seconds') ?? 0, duration(p.n('seconds'))),
          ]),
        ),
      ],
      const Heading('By app'),
    ],
    empty: 'No usage for these filters.',
    row: (context, a) => ParcCard(
      padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.89.h),
      margin: EdgeInsets.only(bottom: 1.18.h),
      child: AppLine(
        a,
        note: '${a.i('phones')} phones · opened ${money(a.n('opened'))} times',
        end: duration(a.n('seconds')),
        onTap: () => AppRoutes.push(AppView(package: a.s('package')!)),
      ),
    ),
  );
}

class EventsView extends StatelessWidget {
  const EventsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/events',
    params: const {'view': 'events'},
    title: 'Events and sync',
    export: 'corpguard-events',
    filters: (context, q) {
      final sync = q.param('view') == 'sync';
      return [
        OptionChips(q, 'view', const [('events', 'Events', null), ('sync', 'Sync history', null)]),
        SiteChips(q),
        if (!sync)
          OptionChips(q, 'severity', const [
            ('', 'All', null),
            ('critical', 'Critical', null),
            ('warning', 'Warning', null),
            ('info', 'Info', null),
          ]),
      ];
    },
    empty: 'Nothing recorded for these filters.',
    row: (context, e) => ParcCard(
      padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.89.h),
      margin: EdgeInsets.only(bottom: 1.18.h),
      child: e.has('severity')
          ? EventLine(e)
          : Padding(
              padding: EdgeInsets.symmetric(vertical: 1.04.h),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 5.13.r,
                    backgroundColor: P.infoSoft,
                    child: Icon(CupertinoIcons.arrow_2_circlepath, size: 5.45.r, color: P.info),
                  ),
                  SizedBox(width: 3.53.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${e.s('kind')} · ${e.s('device')}', style: P.title.copyWith(fontSize: 3.9.sp)),
                        Text('${when(e.s('at'))} · ${e.i('items')} items', style: P.small),
                      ],
                    ),
                  ),
                  Text(bytes(e.n('bytes')), style: P.small),
                ],
              ),
            ),
    ),
  );
}

class EnrollView extends StatelessWidget {
  const EnrollView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/enroll',
    title: 'Enrollment codes',
    filters: (context, q) => [
      OptionChips(q, 'show', const [('', 'Open', null), ('all', 'All codes', null)]),
    ],
    blocks: (context, q, d) => [
      Padding(
        padding: EdgeInsets.only(bottom: 1.78.h),
        child: Text('New codes and their QR are made on the web dashboard.', style: P.small),
      ),
    ],
    empty: 'No codes.',
    row: (context, c) => ParcCard(
      child: Row(
        children: [
          GradientIcon(CupertinoIcons.qrcode, section: Section.corpguard, size: 13.46.r),
          SizedBox(width: 3.85.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('…${c.s('hint') ?? ''}  ${c.s('label') ?? ''}', style: P.title),
                Text(
                  [
                    c.j('site').s('label'),
                    if (c.s('person') != null) titleCase(c.s('person')!),
                    'until ${when(c.s('expires'))}',
                  ].whereType<String>().join(' · '),
                  style: P.small,
                ),
              ],
            ),
          ),
          ToneTag.of(c.j('status')),
        ],
      ),
    ),
  );
}

class PoliciesView extends StatelessWidget {
  const PoliciesView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/policies',
    title: 'Policies',
    blocks: (context, q, d) => [
      Text("Every phone uses its site's policy, or the company-wide policy when its site has none.", style: P.body),
      SizedBox(height: 1.78.h),
      _card(d.j('company'), 'Every site without its own policy'),
      for (final s in d.l('sites'))
        s.has('policy')
            ? _card(s.j('policy'), s.j('site').s('name') ?? '')
            : ParcCard(
                padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.59.h),
                child: AppTile(
                  leading: const TileIcon(CupertinoIcons.building_2_fill, tone: 'info'),
                  title: s.j('site').s('name') ?? '',
                  note: 'Company-wide policy',
                ),
              ),
    ],
  );

  Widget _card(J p, String note) => ParcCard(
    onTap: () => AppRoutes.push(PolicyView(id: p.i('id'))),
    child: Row(
      children: [
        GradientIcon(CupertinoIcons.doc_text_search, section: Section.corpguard, size: 13.46.r),
        SizedBox(width: 3.85.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.s('name') ?? '', style: P.title),
              Text('$note · ${p.i('phones')} phones · version ${p.i('version')}', style: P.small),
            ],
          ),
        ),
        const Icon(CupertinoIcons.chevron_right, color: P.muted),
      ],
    ),
  );
}

class PolicyView extends StatelessWidget {
  const PolicyView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/policies/$id',
    title: 'Policy',
    loading: 'Loading the policy…',
    blocks: (context, q, d) {
      final s = d.j('settings');
      final rules = s.j('compliance'), keep = s.j('retention'), help = s.j('support');
      String yes(bool on) => on ? 'Yes' : 'No';
      return [
        ParcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.s('name') ?? '', style: P.h2),
              Text('Version ${d.i('version')} · changed ${when(d.s('updated'), 'd MMM yyyy')}', style: P.small),
            ],
          ),
        ),
        const Heading('How often'),
        ParcCard(
          child: Facts([
            ('Check-in', 'every ${s.i('heartbeat_minutes')} min'),
            ('Phone details', 'every ${s.i('inventory_hours')} h'),
            ('App list', s.b('app_inventory') ? 'every ${s.i('apps_hours')} h' : 'Off'),
            ('App usage', s.b('usage_summary') ? 'last ${s.i('usage_days')} days' : 'Off'),
          ]),
        ),
        const Heading('Compliance rules'),
        ParcCard(
          child: Facts([
            ('Screen lock needed', yes(rules.b('require_screen_lock'))),
            ('Encryption needed', yes(rules.b('require_encryption'))),
            ('USB debugging allowed', yes(rules.b('allow_usb_debugging'))),
            ('Security update not older than', '${rules.i('max_patch_age_days')} days'),
            ('Free storage at least', '${rules.i('min_free_storage_pct')}%'),
            ('Longest time without check-in', '${rules.i('max_offline_hours')} h'),
            if (s.strings('blocked_apps').isNotEmpty) ('Blocked apps', s.strings('blocked_apps').join('\n')),
            if (s.strings('required_apps').isNotEmpty) ('Required apps', s.strings('required_apps').join('\n')),
          ]),
        ),
        const Heading('Kept for'),
        ParcCard(
          child: Facts([
            ('Phone details', '${keep.i('inventory_days')} days'),
            ('App usage', '${keep.i('usage_days')} days'),
            ('Events', '${keep.i('events_days')} days'),
            ('Sync history', '${keep.i('sync_days')} days'),
            ('Support', [help.s('name'), help.s('phone'), help.s('email')].whereType<String>().join('\n')),
          ]),
        ),
        const Heading('Data notice', note: 'What the employee accepts'),
        ParcCard(child: Text(d.s('notice') ?? '', style: P.body)),
      ];
    },
  );
}
