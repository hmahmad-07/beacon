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
    final erp = [
      for (final m in modules)
        if (m.erp) m,
    ];
    final others = [
      for (final m in modules)
        if (!m.erp) m,
    ];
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
              if (erp.isNotEmpty) ...[
                const _Title('ERP', 'Business reports'),
                ErpGrid(erp),
              ],
              if (others.isNotEmpty) ...[
                _Title(
                  erp.isEmpty ? 'Modules' : 'Other modules',
                  'Apps and tools',
                ),
                ModuleGrid(others),
              ],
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
            size: 17.95.r,
            ring: true,
          ),
        ),
      ),
    );
  }
}

/// The dark card: photo, greeting and name; under them the day and the units.
class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final name = signedInName(context.watch<ParcSession>());
    final phase = DayPhase.of(DateTime.now());
    final soft = Colors.white.withValues(alpha: .75);
    return NightHero(
      child: Column(
        children: [
          Row(
            children: [
              const _Me(),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(phase.icon, size: 4.49.r, color: P.goldLight),
                        SizedBox(width: 1.6.w),
                        Flexible(
                          child: Text(
                            phase.greeting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: P.body.copyWith(color: soft),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: .3.h),
                    Text(
                      name.isEmpty ? 'Welcome' : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: P.h1.copyWith(color: P.goldLight, height: 1.15),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 1.78.h),
            child: Container(
              height: 1,
              color: Colors.white.withValues(alpha: .12),
            ),
          ),
          Row(
            children: [
              Icon(CupertinoIcons.calendar, size: 4.49.r, color: P.goldLight),
              SizedBox(width: 1.6.w),
              Expanded(
                child: Text(
                  dayText(isoDay(pkToday()), 'EEEE, d MMMM'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: P.small.copyWith(color: soft),
                ),
              ),
              const _Logos(),
            ],
          ),
        ],
      ),
    );
  }
}

/// The four units, small, in one row.
class _Logos extends StatelessWidget {
  const _Logos();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final key in ['cc', 'paani', 'aa', 'rth'])
        Container(
          width: 8.33.r,
          height: 8.33.r,
          margin: EdgeInsets.only(left: 1.6.r),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2.56.r),
            border: Border.all(color: Colors.white.withValues(alpha: .25)),
            image: DecorationImage(
              image: AssetImage('assets/units/$key.png'),
              fit: BoxFit.cover,
            ),
          ),
        ),
    ],
  );
}

/// A heading of Home with a few words at the right.
class _Title extends StatelessWidget {
  const _Title(this.text, this.note);

  final String text, note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(5.77.w, 2.67.h, 5.77.w, 1.48.h),
    child: Row(
      children: [
        Expanded(child: Text(text, style: P.h2)),
        Text(note, style: P.small),
      ],
    ),
  );
}
