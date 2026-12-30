import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../components/custom_appbar.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../shell/business_modules.dart';
import '../shell/home_tab.dart';

/// The signed-in person: details and the modules they may open. Changes are
/// made on the dashboard.
class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final user = session.user;
    final name = signedInName(session);
    final site = user.j('site');
    final modules = [
      for (final m in modulesFor(context, session))
        if (!m.soon) m.title,
    ];
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const CustomAppBar(title: 'My profile', eyebrow: 'Your account'),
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
                    style: P.h1.copyWith(color: Colors.white),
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
              if (user.has('phone')) ('Phone', user.s('phone')),
              if (site.has('name')) ('Site', site.s('name')),
              if (user.has('department')) ('Department', user.s('department')),
              if (user.has('designation')) ('Designation', user.s('designation')),
            ]),
          ),
          const Heading('You may open'),
          ParcCard(
            child: modules.isEmpty
                ? Text('Nothing yet. The Super Admin gives access on the dashboard.', style: P.body)
                : Wrap(
                    spacing: 2.56.r,
                    runSpacing: 2.56.r,
                    children: [for (final m in modules) ToneTag(m, tone: 'gold')],
                  ),
          ),
          Text('To change your details or password, ask the Super Admin.', style: P.small),
        ]),
      ),
    );
  }
}
