import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../components/custom_appbar.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';

/// Finance has no reports yet; this page says so and what will be in it.
class FinanceView extends StatelessWidget {
  const FinanceView({super.key});

  static const _planned = [
    (Icons.account_balance_rounded, 'Accounts', 'Balances of every unit'),
    (CupertinoIcons.money_dollar_circle_fill, 'Cash', 'Money in and out, day by day'),
    (CupertinoIcons.chart_pie_fill, 'Budgets', 'Approved budget against spending'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: const CustomAppBar(title: 'Finance', eyebrow: 'Coming soon'),
    body: SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
        children: entering([
          NightHero(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HeroPill('Coming soon'),
                SizedBox(height: 1.78.h),
                Text('Accounts, cash and budgets', style: P.h1.copyWith(color: Colors.white)),
                SizedBox(height: 0.89.h),
                Text(
                  'Finance reports are not ready yet. They will open here.',
                  style: P.body.copyWith(color: Colors.white.withValues(alpha: .75)),
                ),
              ],
            ),
          ),
          const Heading('What will be here'),
          for (final (icon, title, note) in _planned)
            ParcCard(
              child: Row(
                children: [
                  GradientIcon(icon, section: Section.admin),
                  SizedBox(width: 4.49.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: P.title),
                        Text(note, style: P.small),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ]),
      ),
    ),
  );
}
