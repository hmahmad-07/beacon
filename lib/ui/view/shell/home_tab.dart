import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/constants/constants.dart';
import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/day_phase.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../profile/profile_view.dart';
import '../people/people_view.dart';
import '../notices/notice_links.dart';
import '../notices/notifications_view.dart';
import 'business_modules.dart';

/// Home: a welcome and the modules. What a module shows is inside it.
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final modules = modulesFor(context, session);
    return SafeArea(
      child: RefreshIndicator(
        color: P.goldDeep,
        backgroundColor: Colors.white,
        onRefresh: () async {
          final notices = context.read<NoticesController>();
          await session.refresh();
          await notices.refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: 4.15.h),
          children: [
            const _Header(),
            Padding(padding: EdgeInsets.fromLTRB(5.77.w, 1.48.h, 5.77.w, 0), child: const _Welcome()),
            if (session.canSeePeople) ...[SizedBox(height: 1.93.h), const _SearchPill()],
            if (modules.isEmpty)
              const Message(
                'Your modules appear here when the Super Admin gives you access to them on the dashboard.',
                icon: Icons.lock_outline_rounded,
              )
            else ...[
              Padding(
                padding: EdgeInsets.fromLTRB(5.77.w, 2.67.h, 5.77.w, 1.48.h),
                child: Text('Modules', style: P.h2),
              ),
              ModuleGrid(modules),
            ],
          ],
        ),
      ),
    );
  }
}

/// The signed-in name: from the dashboard account, else from the HR account.
String signedInName(ParcSession session) => titleCase(session.user.s('name') ?? Constants.name);

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final name = signedInName(session);
    return Padding(
      padding: EdgeInsets.fromLTRB(5.77.w, 1.48.h, 5.77.w, 0.3.h),
      child: Row(
        children: [
          RoundIcon(
            Icons.menu_rounded,
            tooltip: 'Menu',
            onTap: () => context.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer(),
          ),
          SizedBox(width: 3.85.w),
          Expanded(
            child: Text('PARC', style: P.h1.copyWith(fontSize: 6.73.sp)),
          ),
          SizedBox(width: 3.21.w),
          const NoticeBell(),
          SizedBox(width: 2.56.w),
          Semantics(
            button: true,
            label: 'My profile',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => AppRoutes.push(const ProfileView()),
              child: Avatar(
                session.user.isEmpty ? J({'name': name.isEmpty ? 'P' : name}) : session.user,
                size: 13.46.r,
                ring: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 5.77.w),
    child: DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), boxShadow: P.shadow),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: () => AppRoutes.push(const PeopleView()),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 5.13.w, vertical: 1.93.h),
            child: Row(
              children: [
                Icon(Icons.search_rounded, size: 6.73.r, color: P.muted),
                SizedBox(width: 3.21.w),
                Expanded(child: Text('Find a person and their record', style: P.small)),
                Icon(Icons.tune_rounded, size: 6.09.r, color: P.goldDeep),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The dark card with the greeting, the day and the unit logos.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final name = signedInName(context.watch<ParcSession>());
    final unread = context.select<NoticesController, int>((n) => n.unread);
    final phase = DayPhase.of(DateTime.now());
    return NightHero(
      padding: EdgeInsets.fromLTRB(5.77.w, 2.67.h, 4.49.w, 2.67.h),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(phase.icon, size: 4.81.r, color: P.goldLight),
                    SizedBox(width: 1.92.w),
                    Flexible(
                      child: Text(phase.greeting, style: P.body.copyWith(color: Colors.white.withValues(alpha: .8))),
                    ),
                  ],
                ),
                SizedBox(height: 0.44.h),
                Text(
                  name.isEmpty ? 'Welcome' : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: P.h1.copyWith(color: P.goldLight),
                ),
                SizedBox(height: 0.44.h),
                Text(
                  dayText(isoDay(pkToday()), 'EEEE, d MMMM'),
                  style: P.small.copyWith(color: Colors.white.withValues(alpha: .7)),
                ),
                if (unread > 0) ...[
                  SizedBox(height: 1.93.h),
                  PillButton(
                    unread > 99 ? '99+ new' : '$unread new',
                    icon: Icons.notifications_rounded,
                    onTap: () => AppRoutes.push(const NotificationsView()),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 3.21.w),
          const _Logos(),
        ],
      ),
    );
  }
}

class _Logos extends StatelessWidget {
  const _Logos();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 33.33.r,
    child: Wrap(
      spacing: 2.56.r,
      runSpacing: 2.56.r,
      children: [
        for (final key in ['cc', 'paani', 'aa', 'rth'])
          Container(
            width: 15.38.r,
            height: 15.38.r,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4.81.r),
              border: Border.all(color: Colors.white.withValues(alpha: .25)),
              image: DecorationImage(image: AssetImage('assets/units/$key.png'), fit: BoxFit.cover),
            ),
          ),
      ],
    ),
  );
}
