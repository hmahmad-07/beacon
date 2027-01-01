import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../components/site_widgets.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../notices/notifications_view.dart';
import '../privacy/privacy_policy_view.dart';
import '../privacy/terms_conditions_view.dart';
import '../profile/profile_view.dart';
import 'home_tab.dart';

/// The dark menu at the left, in the look of the dashboard's, with a small
/// gold top.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static const _soft = Color(0xFFCBD5E1);
  static const _faint = Color(0xFF8391A7);

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final unread = context.select<NoticesController, int>((n) => n.unread);
    final name = signedInName(session);
    void open(Widget page) {
      Scaffold.of(context).closeDrawer();
      AppRoutes.push(page);
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Drawer(
        width: (MediaQuery.sizeOf(context).width * .7).clamp(0, 340),
        backgroundColor: const Color(0xFF0B0E17),
        shape: const RoundedRectangleBorder(),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0D111B), Color(0xFF05060A)],
            ),
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1.1,
                colors: [Color(0x33E5B952), Color(0x00E5B952)],
              ),
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.bottomRight,
                  radius: .9,
                  colors: [Color(0x241C91B5), Color(0x001C91B5)],
                ),
              ),
              child: Column(
                children: [
                  const _Brand(),
                  Expanded(
                    child: SafeArea(
                      top: false,
                      child: Column(
                        children: [
                          Expanded(
                            child: ListView(
                              padding: EdgeInsets.fromLTRB(3.85.w, 1.93.h, 3.85.w, 1.78.h),
                              children: entering(from: const Offset(-28, 0), [
                                _Person(name: name, session: session, onTap: () => open(const ProfileView())),
                                SizedBox(height: 1.78.h),
                                _Link(
                                  CupertinoIcons.house_fill,
                                  'Home',
                                  on: true,
                                  onTap: () => Scaffold.of(context).closeDrawer(),
                                ),
                                _Link(CupertinoIcons.person_fill, 'My profile', onTap: () => open(const ProfileView())),
                                _Link(
                                  CupertinoIcons.bell_fill,
                                  'Notifications',
                                  count: unread,
                                  onTap: () => open(const NotificationsView()),
                                ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(3.21.w, 2.07.h, 3.21.w, 0.89.h),
                                  child: Text(
                                    'ABOUT',
                                    style: TextStyle(
                                      fontSize: 2.74.sp,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1,
                                      color: _faint,
                                    ),
                                  ),
                                ),
                                _Link(
                                  CupertinoIcons.hand_raised_fill,
                                  'Privacy policy',
                                  onTap: () => open(const PrivacyPolicyView()),
                                ),
                                _Link(
                                  CupertinoIcons.doc_plaintext,
                                  'Terms and conditions',
                                  onTap: () => open(const TermsConditionsView()),
                                ),
                              ]),
                            ),
                          ),
                          Container(height: 1, color: Colors.white.withValues(alpha: .07)),
                          Padding(
                            padding: EdgeInsets.fromLTRB(3.85.w, 1.18.h, 3.85.w, 1.48.h),
                            child: _Link(
                              CupertinoIcons.square_arrow_right,
                              'Sign out',
                              color: const Color(0xFFFDA4AF),
                              onTap: () => confirmLogout(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The small gold top, up to the phone's status bar.
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFF6DB90), P.gold, Color(0xFFBC8624)],
      ),
    ),
    child: SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(5.77.w, 1.33.h, 5.77.w, 1.48.h),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(3.21.r),
              child: Image.asset('assets/units/parc.png', width: 10.58.r, height: 10.58.r, fit: BoxFit.cover),
            ),
            SizedBox(width: 3.21.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PARC', style: P.title.copyWith(color: P.night, height: 1.2)),
                  Text(
                    'Everything in one place',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: P.small.copyWith(
                      fontSize: 3.03.sp,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF3B2A08),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Who is signed in; a tap opens the profile.
class _Person extends StatelessWidget {
  const _Person({required this.name, required this.session, required this.onTap});

  final String name;
  final ParcSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final user = session.user;
    return Material(
      color: Colors.white.withValues(alpha: .05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5.13.r),
        side: BorderSide(color: Colors.white.withValues(alpha: .08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(3.85.r),
          child: Row(
            children: [
              Avatar(user.isEmpty ? J({'name': name.isEmpty ? 'P' : name}) : user, size: 14.74.r, ring: true),
              SizedBox(width: 3.85.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Signed in' : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: P.title.copyWith(color: Colors.white),
                    ),
                    Text(
                      [
                        user.s('role_label'),
                        user.s('code') ?? Constants.code,
                      ].whereType<String>().where((t) => t.isNotEmpty).join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: P.small.copyWith(color: AppDrawer._faint),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link(this.icon, this.text, {required this.onTap, this.on = false, this.count = 0, this.color});

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final bool on;
  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? (on ? Colors.white : AppDrawer._soft);
    final shape = BorderRadius.circular(4.17.r);
    return Padding(
      padding: EdgeInsets.only(bottom: 0.44.h),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          gradient: on ? const LinearGradient(colors: [Color(0x38E5B952), Color(0x0AE5B952)]) : null,
          border: Border.all(color: on ? const Color(0x4DE5B952) : Colors.transparent),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: shape,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 3.85.w, vertical: 1.63.h),
              child: Row(
                children: [
                  Icon(icon, size: 6.09.r, color: on ? P.goldLight : fg.withValues(alpha: .85)),
                  SizedBox(width: 3.85.w),
                  Expanded(
                    child: Text(
                      text,
                      style: TextStyle(fontSize: 4.2.sp, fontWeight: on ? FontWeight.w700 : FontWeight.w600, color: fg),
                    ),
                  ),
                  if (count > 0)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 2.24.w, vertical: 0.3.h),
                      decoration: BoxDecoration(gradient: P.goldFill, borderRadius: BorderRadius.circular(99)),
                      child: Text(
                        count > 99 ? '99+' : '$count',
                        style: TextStyle(fontSize: 3.03.sp, fontWeight: FontWeight.w800, color: P.night),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
