import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/constants/constants.dart';
import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/day_phase.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../profile/profile_view.dart';
import '../notices/notice_links.dart';
import 'business_modules.dart';
import '../../parc/loading.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final modules = modulesFor(context, session);
    return SafeArea(
      child: PullRefresh(
        onRefresh: () async {
          final notices = context.read<NoticesController>();
          await session.refresh();
          await notices.refresh();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: 4.15.h),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 0),
              child: const Enter(child: _Welcome()),
            ),
            if (modules.isEmpty)
              const Message(
                'Your modules appear here when the Super Admin gives you access to them on the dashboard.',
                icon: CupertinoIcons.lock,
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

String signedInName(ParcSession session) =>
    titleCase(session.user.s('name') ?? Constants.name);

const homeActions = <Widget>[NoticeBell()];

class _Me extends StatelessWidget {
  const _Me();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final name = signedInName(session);
    return Semantics(
      button: true,
      label: 'My profile',
      child: PressScale(
        scale: .9,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => AppRoutes.push(const ProfileView()),
          child: Avatar(
            session.user.isEmpty
                ? J({'name': name.isEmpty ? 'P' : name})
                : session.user,
            size: 13.5.r,
            ring: true,
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final name = signedInName(context.watch<ParcSession>());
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
                    _Me(),
                    Icon(phase.icon, size: 4.81.r, color: P.goldLight),
                    SizedBox(width: 1.92.w),
                    Flexible(
                      child: Text(
                        phase.greeting,
                        style: P.body.copyWith(
                          color: Colors.white.withValues(alpha: .8),
                        ),
                      ),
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
                  style: P.small.copyWith(
                    color: Colors.white.withValues(alpha: .7),
                  ),
                ),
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
        for (final (i, key) in ['cc', 'paani', 'aa', 'rth'].indexed)
          Enter(
            index: i + 2,
            scale: .5,
            from: Offset.zero,
            child: Container(
              width: 15.38.r,
              height: 15.38.r,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4.81.r),
                border: Border.all(color: Colors.white.withValues(alpha: .25)),
                image: DecorationImage(
                  image: AssetImage('assets/units/$key.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
