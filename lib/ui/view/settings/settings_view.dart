import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../components/site_widgets.dart';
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
    body: ListView(
      padding: EdgeInsets.fromLTRB(5.77.w, 1.48.h, 5.77.w, 4.15.h),
      children: [
        const PageTitle('Settings'),
        const Heading('Notifications'),
        const PhoneSwitch(),
        const Heading('This phone'),
        MenuLine(
          Icons.app_settings_alt_rounded,
          'App permissions',
          note: "Location, camera and notifications, in the phone's settings",
          onTap: openAppSettings,
        ),
        const Heading('Account'),
        MenuLine(
          Icons.person_rounded,
          'My profile',
          note: 'Your details and what you may open',
          onTap: () => AppRoutes.push(const ProfileView()),
        ),
        MenuLine(Icons.logout_rounded, 'Sign out', onTap: () => confirmLogout(context)),
      ],
    ),
  );
}

/// One line that opens something.
class MenuLine extends StatelessWidget {
  const MenuLine(this.icon, this.title, {super.key, this.note, required this.onTap});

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
          decoration: BoxDecoration(color: P.goldSoft, borderRadius: BorderRadius.circular(4.17.r)),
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
        const Icon(Icons.chevron_right_rounded, color: P.muted),
      ],
    ),
  );
}
