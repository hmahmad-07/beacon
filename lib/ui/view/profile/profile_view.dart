import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../components/custom_appbar.dart';
import '../../parc/motion.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../shell/home_tab.dart';
import 'edit_profile_view.dart';

/// The signed-in person's details; their own phone, email, address and photo
/// can be changed, the company's details only on the dashboard.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final user = session.user;
    final name = signedInName(session);
    final site = user.j('site');
    return Scaffold(
      backgroundColor: AppColor.transparent,
      appBar: const CustomAppBar(title: 'My profile'),
      body: ListView(
        padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
        children: entering([
          NightHero(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  Avatar(user.isEmpty ? J({'name': name.isEmpty ? 'P' : name}) : user, size: 28.21.r, ring: true),
                  SizedBox(height: 1.78.h),
                  Text(
                    name.isEmpty ? 'Signed in' : name,
                    textAlign: TextAlign.center,
                    style: AppText.h1.copyWith(color: AppColor.white),
                  ),
                  if (user.has('role_label')) ...[SizedBox(height: 1.18.h), HeroPill(user.s('role_label')!)],
                ],
              ),
            ),
          ),
          const Heading('Details'),
          ParcCard(
            child: Facts([
              ('Employee code', user.s('code') ?? (Constants.code.isEmpty ? null : Constants.code)),
              ('Email', user.s('email')),
              ('Phone', user.s('phone')),
              if (user.has('address')) ('Address', user.s('address')),
              if (site.has('name')) ('Site', site.s('name')),
              if (user.has('department')) ('Department', user.s('department')),
              if (user.has('designation')) ('Designation', user.s('designation')),
            ]),
          ),
          PillButton(
            'Edit profile',
            icon: CupertinoIcons.pencil,
            wide: true,
            onTap: () => AppRoutes.push(const EditProfileView()),
          ),
        ]),
      ),
    );
  }
}
