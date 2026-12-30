import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../people/person_widgets.dart';
import 'corpguard_views.dart';

/// Everything one company phone reports.
class DeviceView extends StatelessWidget {
  const DeviceView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/devices/$id',
    params: const {'apps': 'user'},
    title: 'Phone',
    loading: 'Loading the phone…',
    eyebrow: 'CorpGuard',
    blocks: (context, q, d) {
      final sec = d.j('security');
      final used = d.l('usage_apps');
      String? onOff(String key) => sec.has(key) ? (sec.b(key) ? 'On' : 'Off') : null;
      final total = d.n('storage_total'), free = d.n('storage_free');
      final battery = d.n('battery');
      return [
        NightHero(
          colors: (Section.corpguard.light, Section.corpguard.dark),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 17.31.r,
                    height: 17.31.r,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(5.45.r),
                    ),
                    child: Icon(CupertinoIcons.device_phone_portrait, color: const Color(0xFF67E8F9), size: 8.97.r),
                  ),
                  SizedBox(width: 4.49.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.s('title') ?? '',
                          style: P.h2.copyWith(color: Colors.white, fontSize: 6.09.sp),
                        ),
                        Text(
                          [d.s('model'), d.j('site').s('name')].whereType<String>().join(' · '),
                          style: P.small.copyWith(color: Colors.white.withValues(alpha: .7)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.78.h),
              Wrap(
                spacing: 2.56.r,
                runSpacing: 2.56.r,
                children: [ToneTag.of(d.j('state')), ToneTag.of(d.j('compliance'))],
              ),
              SizedBox(height: 1.78.h),
              Text(
                'Last check-in ${when(d.s('last_seen'))}',
                style: P.small.copyWith(color: Colors.white.withValues(alpha: .8)),
              ),
            ],
          ),
        ),
        SizedBox(height: 2.07.h),
        if (d.has('person')) ParcCard(child: PersonHead(d.j('person'), end: SiteTag(d.j('site')))),
        if (d.strings('issues').isNotEmpty)
          ParcCard(
            edge: P.warn,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Needs attention', style: P.title),
                Notes(d.strings('issues')),
              ],
            ),
          ),
        StatGrid([
          Stat(
            battery == null ? '–' : '$battery%',
            d.b('charging') ? 'Battery, charging' : 'Battery',
            icon: CupertinoIcons.battery_25,
            tone: battery != null && battery < 20 ? 'bad' : null,
          ),
          Stat(
            bytes(free),
            'Storage free',
            small: total == null ? null : ' / ${bytes(total)}',
            icon: CupertinoIcons.archivebox_fill,
          ),
          Stat(d.s('android') ?? '–', 'Android version', icon: Icons.android_rounded),
          Stat('${d.i('user_apps')}', 'Apps installed', small: ' + system', icon: CupertinoIcons.square_grid_2x2_fill),
        ]),
        const Heading('Phone details'),
        ParcCard(
          child: Facts([
            ('Make and model', d.s('model')),
            ('Security update', d.has('security_patch') ? dayText(d.s('security_patch'), 'd MMM yyyy') : null),
            ('Memory (RAM)', d.has('ram_total') ? bytes(d.n('ram_total')) : null),
            (
              'Network',
              const {'wifi': 'Wi-Fi', 'cellular': 'Mobile data', 'none': 'Not connected'}[d.s('network')] ??
                  d.s('network'),
            ),
            if (d.has('sim')) ('SIM', d.s('sim')),
            ('CorpGuard app', d.s('agent')),
            ('Enrolled', when(d.s('enrolled'), 'd MMM yyyy')),
            (
              'Policy',
              '${d.j('policy').s('name')}${d.j('policy').has('version') ? ', v${d.j('policy').i('version')}' : ''}',
            ),
            if (d.has('notes')) ('Notes', d.s('notes')),
          ]),
        ),
        const Heading('Security'),
        ParcCard(
          child: Facts([
            ('Screen lock', onOff('screen_lock')),
            ('Encryption', onOff('encrypted')),
            ('USB debugging', onOff('usb_debugging')),
            ('Developer options', onOff('developer_options')),
          ]),
        ),
        const Heading('What this phone can report'),
        ParcCard(
          child: TileGroup([
            for (final c in d.l('capabilities'))
              AppTile(
                leading: TileIcon(
                  c.s('tone') == 'ok' ? CupertinoIcons.checkmark_shield_fill : CupertinoIcons.shield,
                  tone: c.s('tone') ?? 'plain',
                ),
                title: c.s('label') ?? '',
                quiet: true,
                trailing: ToneTag(c.s('state') ?? '', tone: c.s('tone')),
              ),
          ]),
        ),
        Heading('App usage', note: 'Last 7 days · ${duration(d.n('usage_total'))}'),
        ParcCard(
          child: Column(
            children: [
              WeekBars(d.l('usage_days')),
              if (sec.has('usage_access') && !sec.b('usage_access'))
                Text('Usage access is not allowed on this phone.', style: P.small),
              for (final a in used.take(10))
                AppLine(a, end: duration(a.n('seconds')), note: 'opened ${a.i('opened')} times'),
            ],
          ),
        ),
        Heading('Installed apps', note: '${d.l('app_list').length} shown'),
        ChipRowInline(
          children: [
            for (final (key, label) in [('user', 'By user'), ('system', 'System'), ('all', 'All')])
              ParcChip(label, on: q.param('apps') == key, onTap: () => q.set({'apps': key})),
          ],
        ),
        SizedBox(height: 1.48.h),
        ParcCard(
          padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.89.h),
          child: Column(
            children: [
              if (d.l('app_list').isEmpty) const Message('No apps for this filter.'),
              for (final a in d.l('app_list'))
                AppLine(
                  a,
                  note: [a.s('version'), a.s('from')].whereType<String>().join(' · '),
                  end: a.has('size') ? bytes(a.n('size')) : '',
                  onTap: () => AppRoutes.push(AppView(package: a.s('package')!)),
                ),
            ],
          ),
        ),
        if (d.l('events').isNotEmpty) ...[
          const Heading('Events'),
          ParcCard(child: Column(children: [for (final e in d.l('events')) EventLine(e, device: false)])),
        ],
        if (d.l('commands').isNotEmpty) ...[
          const Heading('Commands sent'),
          ParcCard(
            child: Facts([for (final c in d.l('commands')) ('${c.s('label')}\n${when(c.s('at'))}', c.s('status'))]),
          ),
        ],
        if (d.l('syncs').isNotEmpty) ...[
          const Heading('Sync history'),
          ParcCard(
            child: Facts([for (final s in d.l('syncs')) (when(s.s('at')), '${s.s('kind')} · ${bytes(s.n('bytes'))}')]),
          ),
        ],
        if (d.l('notices').isNotEmpty) ...[
          const Heading('Data notice accepted'),
          ParcCard(
            child: Notes([
              for (final n in d.l('notices'))
                'Version ${n.i('version')} · ${when(n.s('at'))}${n.s('by') == null ? '' : ' by ${n.s('by')}'}',
            ]),
          ),
        ],
      ];
    },
  );
}

/// Chips inside a card list that is already padded.
class ChipRowInline extends StatelessWidget {
  const ChipRowInline({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(children: children);
}

/// Seven upright bars, one per day.
class WeekBars extends StatelessWidget {
  const WeekBars(this.days, {super.key});

  final List<J> days;

  @override
  Widget build(BuildContext context) {
    final top = days.fold<num>(1, (m, d) => (d.n('seconds') ?? 0) > m ? d.n('seconds')! : m);
    return SizedBox(
      height: 42.31.r,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final d in days)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FittedBox(
                    child: Text(
                      d.i('seconds') == 0 ? '' : duration(d.n('seconds')),
                      style: P.small.copyWith(fontSize: 2.16.sp),
                    ),
                  ),
                  SizedBox(height: 0.59.h),
                  Container(
                    width: 6.41.r,
                    height: 1.28.r + 23.7.r * (d.n('seconds') ?? 0) / top,
                    decoration: BoxDecoration(
                      gradient: Section.corpguard.fill,
                      borderRadius: BorderRadius.circular(2.24.r),
                    ),
                  ),
                  SizedBox(height: 0.74.h),
                  Text(dayText(d.s('date'), 'EEE'), style: P.small.copyWith(fontSize: 2.74.sp)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// App icon, name, package or note, and a value.
class AppLine extends StatelessWidget {
  const AppLine(this.app, {super.key, this.note, this.end = '', this.onTap});

  final J app;
  final String? note;
  final String end;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 1.18.h),
      child: Row(
        children: [
          AppIcon(app.s('icon')),
          SizedBox(width: 3.85.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.s('label') ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: P.title.copyWith(fontSize: 4.2.sp),
                ),
                Text(
                  note ?? app.s('package') ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: P.small.copyWith(fontSize: 3.03.sp),
                ),
              ],
            ),
          ),
          SizedBox(width: 2.56.w),
          Text(end, style: P.title.copyWith(fontSize: 3.61.sp)),
        ],
      ),
    ),
  );
}

class AppIcon extends StatelessWidget {
  const AppIcon(this.url, {super.key, double? size}) : _size = size;

  final String? url;
  final double? _size;
  double get size => _size ?? 12.18.r;

  @override
  Widget build(BuildContext context) {
    final empty = ColoredBox(
      color: const Color(0xFFE8EEF8),
      child: Icon(Icons.android_rounded, size: size * .55, color: Section.corpguard.dark),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .28),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null ? empty : NetPhoto(url!, needsLogin: true, fallback: empty),
      ),
    );
  }
}

/// Where an app is installed, its versions and use.
class AppView extends StatelessWidget {
  const AppView({super.key, required this.package});

  final String package;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/apps/$package',
    title: 'App',
    loading: 'Loading the app…',
    eyebrow: 'CorpGuard',
    blocks: (context, q, d) => [
      ParcCard(
        child: Row(
          children: [
            AppIcon(d.s('icon'), size: 18.59.r),
            SizedBox(width: 4.49.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.s('label') ?? '', style: P.h2),
                  Text(d.s('package') ?? '', style: P.small),
                  Text(
                    'On ${d.l('rows').length} phones',
                    style: P.title.copyWith(color: P.goldText, fontSize: 3.9.sp),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const Heading('Versions'),
      ParcCard(
        child: Bars(section: Section.corpguard, [
          for (final v in d.l('versions')) (v.s('label') ?? '?', v.n('n') ?? 0, '${v.i('n')} phones'),
        ]),
      ),
      const Heading('Phones', note: 'Use in the last 7 days'),
    ],
    row: (context, r) => ParcCard(
      onTap: () => AppRoutes.push(DeviceView(id: r.i('device_id'))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.s('device') ?? '', style: P.title),
                Text('Version ${r.s('version') ?? '?'}', style: P.small),
              ],
            ),
          ),
          SiteTag(r.j('site')),
          SizedBox(width: 3.21.w),
          Text(duration(r.n('seconds')), style: P.title),
        ],
      ),
    ),
  );
}

/// All installed apps over all phones.
class AppsView extends StatelessWidget {
  const AppsView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/corpguard/apps',
    params: const {'type': 'user'},
    title: 'Installed apps',
    eyebrow: 'CorpGuard',
    export: 'corpguard-apps',
    filters: (context, q) => [
      SearchFilterBar(query: q, hint: 'App name or package', sites: true),
      OptionChips(q, 'type', const [('user', 'By user', null), ('system', 'System', null), ('all', 'All apps', null)]),
    ],
    empty: 'No apps for these filters.',
    row: (context, a) => ParcCard(
      padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.89.h),
      margin: EdgeInsets.only(bottom: 1.18.h),
      child: AppLine(
        a,
        note: [
          if (a.has('newest')) 'newest ${a.s('newest')}',
          if (a.i('outdated') > 0) '${a.i('outdated')} on older versions',
        ].join(' · '),
        end: '${a.i('phones')} phones',
        onTap: () => AppRoutes.push(AppView(package: a.s('package')!)),
      ),
    ),
  );
}
