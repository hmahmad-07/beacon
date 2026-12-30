import 'package:flutter/material.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../people/people_view.dart';
import '../people/person_widgets.dart';

const _eyebrow = 'Admin';

/// The Super Admin's lists: people, sites, departments, designations and the
/// activity log.
class AdminView extends StatelessWidget {
  const AdminView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/home',
    title: 'Admin',
    eyebrow: 'Users, sites and lists',
    blocks: (context, q, d) {
      final counts = d.j('counts');
      return [
        StatGrid([
          for (final (key, label, icon) in [
            ('active', 'All users', Icons.groups_rounded),
            ('dashboard', 'Dashboard users', Icons.admin_panel_settings_rounded),
            ('fieldflo', 'FieldFlo users', Icons.location_on_rounded),
            ('alazeem', 'Al Azeem users', Icons.fact_check_rounded),
          ])
            Stat(
              '${counts.i(key)}',
              label,
              icon: icon,
              onTap: () => AppRoutes.push(UsersView(access: key == 'active' ? '' : key)),
            ),
        ]),
        const Heading('Menu'),
        MenuGrid(section: Section.admin, [
          MenuTile(Icons.groups_rounded, 'Users', 'Accounts and what they can open', () => const UsersView()),
          MenuTile(
            Icons.location_city_rounded,
            'Sites',
            'CC, Paani, AA and RTH',
            () => const ListsView(kind: 'sites', title: 'Sites'),
          ),
          MenuTile(
            Icons.account_tree_rounded,
            'Departments',
            'And how many people are in each',
            () => const ListsView(kind: 'departments', title: 'Departments'),
          ),
          MenuTile(
            Icons.workspace_premium_rounded,
            'Designations',
            'Titles people can have',
            () => const ListsView(kind: 'designations', title: 'Designations'),
          ),
          MenuTile(Icons.history_rounded, 'Activity log', 'Who changed what', () => const ActivityView()),
          MenuTile(
            Icons.calendar_month_rounded,
            'People and months',
            'Day by day record and PDF',
            () => const PeopleView(),
          ),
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
    path: '/admin/users',
    params: {'access': access},
    title: 'Users',
    eyebrow: _eyebrow,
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
        child: Text('${d.i('total')} users. Adding and editing is on the web dashboard.', style: P.small),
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
                      const {'fieldflo': 'FieldFlo', 'alazeem': 'Al Azeem', 'corpguard': 'CorpGuard'}[v] ?? v,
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
    path: '/admin/lists/$kind',
    title: title,
    eyebrow: _eyebrow,
    empty: 'Nothing here yet.',
    row: (context, r) => ParcCard(
      margin: EdgeInsets.only(bottom: 1.18.h),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.s('name') ?? '', style: P.title),
                Text('${r.i('people')} people${r.s('short') == null ? '' : ' · ${r.s('short')}'}', style: P.small),
              ],
            ),
          ),
          ToneTag(r.b('active') ? 'Active' : 'Off', tone: r.b('active') ? 'ok' : 'plain'),
        ],
      ),
    ),
  );
}

/// Who changed what.
class ActivityView extends StatelessWidget {
  const ActivityView({super.key});

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/admin/activity',
    title: 'Activity log',
    eyebrow: _eyebrow,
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
      Container(
        width: 2.88.r,
        height: 2.88.r,
        margin: EdgeInsets.only(top: 0.74.h, right: 3.85.w),
        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: P.goldFill),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.s('text') ?? '',
              style: P.body.copyWith(color: P.ink, fontSize: 3.9.sp),
            ),
            if (r.strings('changed').isNotEmpty)
              Text('Changed: ${r.strings('changed').join(', ').replaceAll('_', ' ')}', style: P.small),
            Text(
              [when(r.s('at')), if (r.s('by') != null) titleCase(r.s('by')!)].join(' · '),
              style: P.small.copyWith(fontSize: 3.03.sp),
            ),
          ],
        ),
      ),
    ],
  );
}
