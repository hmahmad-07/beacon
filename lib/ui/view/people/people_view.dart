import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/controllers/api_query.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import 'month_view.dart';
import 'person_widgets.dart';
import '../../../core/network/api_paths.dart';

/// Everyone on FieldFlo or Al Azeem with the month's numbers.
class PeopleView extends StatelessWidget {
  const PeopleView({super.key, this.app});

  final String? app;

  @override
  Widget build(BuildContext context) {
    final session = context.read<ParcSession>();
    final apps = [
      for (final a in ['fieldflo', 'alazeem'])
        if (session.canOpen(a)) a,
    ];
    final first = app ?? apps.firstOrNull ?? 'fieldflo';
    return ApiPage(
      path: ApiPath.people,
      params: {'app': first, 'month': isoMonth(pkToday())},
      title: 'People and months',
      filters: (context, q) => [
        SearchFilterBar(query: q, hint: 'Name or employee code'),
        if (apps.length > 1)
          OptionChips(q, 'app', const [('fieldflo', 'FieldFlo', null), ('alazeem', 'Al Azeem', null)]),
        SiteChips(q),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 5.77.w),
          child: MonthSwitch(q),
        ),
      ],
      empty: 'No one matches.',
      row: (context, r) {
        final person = r.j('person');
        final field = r.has('visits');
        return ParcCard(
          edge: unitBrand(person.j('site').s('key')).main,
          onTap: () => AppRoutes.push(
            MonthView(
              userId: person.i('id'),
              app: field ? 'fieldflo' : 'alazeem',
              month: context.read<ApiQuery>().param('month'),
            ),
          ),
          child: Column(
            children: [
              PersonHead(
                person,
                line: '${person.s('code') ?? ''} · ${r.s('role') ?? ''}',
                end: SiteTag(person.j('site')),
              ),
              SizedBox(height: 1.78.h),
              MiniStats([
                ('${r.i('days')}', 'Days'),
                if (field) ('${r.i('visits')}', 'Visits'),
                if (r.b('sales')) ('${r.i('productive')}', 'Productive'),
                if (r.b('sales')) (money(r.n('value')), 'Sales PKR'),
                if (!field) ('${r.i('tasks')}', 'Tasks ticked'),
              ]),
            ],
          ),
        );
      },
    );
  }
}
