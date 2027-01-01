import 'package:flutter/cupertino.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../people/people_view.dart';
import '../notices/day_activity.dart';
import '../people/person_widgets.dart';
import '../../../core/network/api_paths.dart';

/// The Super Admin's lists: people, sites, departments, designations and the
/// activity log.
class AdminView extends StatelessWidget {
  const AdminView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.home,
    title: 'Admin',
    blocks: (context, q, d) {
      final counts = d.j('counts');
      return [
        StatGrid([
          for (final (key, label, icon) in [
            ('active', 'All users', CupertinoIcons.person_3_fill),
            ('dashboard', 'Dashboard users', CupertinoIcons.person_crop_circle_badge_checkmark),
            ('fieldflo', 'FieldFlo users', CupertinoIcons.location_solid),
            ('alazeem', 'Al Azeem users', CupertinoIcons.checkmark_rectangle_fill),
          ])
            Stat(
              '${counts.i(key)}',
              label,
              icon: icon,
              onTap: () => AppRoutes.push(UsersView(access: key == 'active' ? '' : key)),
            ),
        ]),
        DayActivity(
          ApiPath.adminActivity,
          make: (r) => !(r.s('at') ?? '').startsWith(isoDay(pkToday()))
              ? null
              : J({
                  'kind': 'admin',
                  'title': r.s('text'),
                  'body': r.has('by') ? 'By ${r.s('by')}' : null,
                  'at': r.s('at'),
                }),
          tick: d.raw,
          onAll: () => AppRoutes.push(const ActivityView()),
        ),
        const Heading('Menu'),
        MenuGrid(section: Section.admin, [
          MenuTile(CupertinoIcons.person_3_fill, 'Users', 'Accounts and what they can open', () => const UsersView()),
          MenuTile(
            CupertinoIcons.building_2_fill,
            'Sites',
            'CC, Paani, AA and RTH',
            () => const ListsView(kind: 'sites', title: 'Sites'),
          ),
          MenuTile(
            CupertinoIcons.rectangle_3_offgrid_fill,
            'Departments',
            'And how many people are in each',
            () => const ListsView(kind: 'departments', title: 'Departments'),
          ),
          MenuTile(
            CupertinoIcons.rosette,
            'Designations',
            'Titles people can have',
            () => const ListsView(kind: 'designations', title: 'Designations'),
          ),
          MenuTile(CupertinoIcons.clock, 'Activity log', 'Who changed what', () => const ActivityView()),
          MenuTile(CupertinoIcons.calendar, 'People and months', 'Day by day record and PDF', () => const PeopleView()),
        ]),
      ];
    },
  );
}

/// Everyone with an account, and what they may open.
class UsersView extends StatelessWidget {
  const UsersView({super.key, this.access = ''});

  final String access;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.users,
    params: {'access': access},
    title: 'Users',
    filters: (context, q) => [
      SearchFilterBar(query: q, hint: 'Name, code, email or phone', sites: true),
      OptionChips(q, 'access', const [
        ('', 'Everyone', null),
        ('dashboard', 'Dashboard', null),
        ('fieldflo', 'FieldFlo', null),
        ('alazeem', 'Al Azeem', null),
      ]),
    ],
    blocks: (context, q, d) => [
      Padding(
        padding: EdgeInsets.only(bottom: 1.48.h),
        child: Text('${d.i('total')} users', style: AppText.small),
      ),
    ],
    empty: 'No users match.',
    row: (context, u) => ParcCard(
      onTap: () => _details(context, u),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonHead(u, end: SiteTag(u.j('site'))),
          SizedBox(height: 1.48.h),
          Wrap(
            spacing: 1.92.r,
            runSpacing: 1.92.r,
            children: [
              if (u.s('dashboard') != 'none') ToneTag(u.s('dashboard_label') ?? '', tone: 'gold'),
              if (u.s('fieldflo_role') != null) ToneTag('FieldFlo · ${u.s('fieldflo_role')}', tone: 'info'),
              if (u.s('alazeem_role') != null) ToneTag('Al Azeem · ${u.s('alazeem_role')}', tone: 'warn'),
            ],
          ),
        ],
      ),
    ),
  );

  void _details(BuildContext context, J u) => showParcSheet(
    context,
    title: titleCase(u.s('name') ?? ''),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(6.41.w, 0, 6.41.w, 2.96.h),
      child: ParcCard(
        margin: EdgeInsets.zero,
        child: Facts([
          ('Employee code', u.s('code')),
          ('Site', u.j('site').s('name')),
          ('Department', u.s('department')),
          ('Designation', u.s('designation')),
          ('Phone', u.s('phone')),
          ('Email', u.s('email')),
          (
            'Can see on the dashboard',
            u.strings('views').isEmpty
                ? 'Nothing'
                : [
                    for (final v in u.strings('views'))
                      const {'fieldflo': 'FieldFlo', 'alazeem': 'Al Azeem', 'whatsapp': 'WhatsApp'}[v] ?? v,
                  ].join(', '),
          ),
          ('Last app login', u.has('last_app_login') ? when(u.s('last_app_login')) : 'Never'),
          ('Last dashboard login', u.has('last_dashboard_login') ? when(u.s('last_dashboard_login')) : 'Never'),
        ]),
      ),
    ),
  );
}

/// Sites, departments or designations.
class ListsView extends StatelessWidget {
  const ListsView({super.key, required this.kind, required this.title});

  final String kind, title;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.adminList(kind),
    title: title,
    empty: 'Nothing here yet.',
    row: (context, r) => ParcCard(
      margin: EdgeInsets.only(bottom: 1.18.h),
      padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.59.h),
      child: AppTile(
        leading: GradientIcon(
          switch (kind) {
            'sites' => CupertinoIcons.building_2_fill,
            'departments' => CupertinoIcons.rectangle_3_offgrid_fill,
            _ => CupertinoIcons.rosette,
          },
          section: Section.admin,
          size: 11.86.r,
        ),
        title: r.s('name') ?? '',
        note:
            '${r.i('people')} ${r.i('people') == 1 ? 'person' : 'people'}${r.s('short') == null ? '' : ' · ${r.s('short')}'}',
        trailing: ToneTag(r.b('active') ? 'Active' : 'Off', tone: r.b('active') ? 'ok' : 'plain'),
      ),
    ),
  );
}

/// Who changed what.
class ActivityView extends StatelessWidget {
  const ActivityView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.adminActivity,
    title: 'Activity log',
    empty: 'Nothing yet.',
    row: (context, r) => ParcCard(
      margin: EdgeInsets.only(bottom: 1.18.h),
      child: ActivityLine(r),
    ),
  );
}

class ActivityLine extends StatelessWidget {
  const ActivityLine(this.r, {super.key});

  final J r;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TileIcon(switch ((r.s('text') ?? '').toLowerCase()) {
        final t when t.contains('logged in') => CupertinoIcons.square_arrow_left,
        final t when t.contains('delet') || t.contains('remov') => CupertinoIcons.trash,
        final t when t.contains('add') || t.contains('creat') => CupertinoIcons.plus_circle_fill,
        final t when t.contains('password') => CupertinoIcons.lock_fill,
        _ => CupertinoIcons.pencil,
      }),
      SizedBox(width: 3.53.w),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.s('text') ?? '',
              style: AppText.title.copyWith(fontSize: 3.9.sp, fontWeight: FontWeight.w600),
            ),
            if (r.strings('changed').isNotEmpty)
              Text('Changed: ${r.strings('changed').join(', ').replaceAll('_', ' ')}', style: AppText.small),
            SizedBox(height: 0.74.h),
            ChipWrap([
              InfoChip(CupertinoIcons.clock, when(r.s('at'))),
              if (r.s('by') != null) InfoChip(CupertinoIcons.person, titleCase(r.s('by')!)),
            ]),
          ],
        ),
      ),
    ],
  );
}
