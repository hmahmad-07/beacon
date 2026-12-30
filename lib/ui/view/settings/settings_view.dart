import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/services/push_service.dart';
import '../../components/site_widgets.dart';
import '../../components/custom_appbar.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../notices/notifications_view.dart';
import '../profile/profile_view.dart';

/// Notifications on this phone, its permissions and the account.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: const CustomAppBar(title: 'Settings'),
    body: ListView(
      padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
      children: entering([
        const Heading('Notifications'),
        const PhoneSwitch(),
        if (PushService.hasPopupPage)
          MenuLine(
            CupertinoIcons.app_badge,
            'Pop-up and number on the icon',
            note:
                "The phone's own switches: floating or pop-up, sound, and the badge on the app icon",
            onTap: PushService.openPopups,
          ),
        if (PushService.hasPopupPage) const _BadgeTest(),
        const Heading('This phone'),
        MenuLine(
          CupertinoIcons.gear,
          'App permissions',
          note: "Location, camera and notifications, in the phone's settings",
          onTap: openAppSettings,
        ),
        const Heading('Account'),
        MenuLine(
          CupertinoIcons.person_fill,
          'My profile',
          note: 'Your details and what you may open',
          onTap: () => AppRoutes.push(const ProfileView()),
        ),
        MenuLine(
          CupertinoIcons.square_arrow_right,
          'Sign out',
          onTap: () => confirmLogout(context),
        ),
      ]),
    ),
  );
}

/// Tries the number on the app icon, with what this phone says about it.
class _BadgeTest extends StatefulWidget {
  const _BadgeTest();

  @override
  State<_BadgeTest> createState() => _BadgeTestState();
}

class _BadgeTestState extends State<_BadgeTest> {
  late final AppLifecycleListener _back = AppLifecycleListener(onResume: _ask);
  String? _report;

  @override
  void initState() {
    super.initState();
    _back;
    _ask();
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final report = await PushService.badgeReport();
    if (mounted && report != null) setState(() => _report = report);
  }

  @override
  Widget build(BuildContext context) => MenuLine(
    CupertinoIcons.number_circle,
    'Test the number on the icon',
    note: ['Shows a 5 on the app icon', ?_report].join('\n'),
    onTap: PushService.badgeTest,
  );
}

/// One line that opens something.
class MenuLine extends StatelessWidget {
  const MenuLine(
    this.icon,
    this.title, {
    super.key,
    this.note,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ParcCard(
    onTap: onTap,
    child: Row(
      children: [
        Container(
          width: 12.82.r,
          height: 12.82.r,
          decoration: BoxDecoration(
            color: P.goldSoft,
            borderRadius: BorderRadius.circular(4.17.r),
          ),
          child: Icon(icon, size: 6.41.r, color: P.goldText),
        ),
        SizedBox(width: 3.85.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: P.title),
              if (note != null) Text(note!, style: P.small),
            ],
          ),
        ),
        const Icon(CupertinoIcons.chevron_right, color: P.muted),
      ],
    ),
  );
}
