import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/network/parc_api.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/pdf_page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../alazeem/sheet_view.dart';
import 'day_view.dart';
import 'person_widgets.dart';

/// One person's month: totals, every day, summary and the monthly PDF.
class MonthView extends StatelessWidget {
  const MonthView({super.key, required this.userId, required this.app, this.month});

  final int userId;
  final String app;
  final String? month;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/people/$userId',
    params: {'app': app, 'month': month ?? isoMonth(pkToday())},
    title: 'Month',
    loading: 'Loading the month…',
    eyebrow: app == 'fieldflo' ? 'FieldFlo' : 'Al Azeem',
    blocks: (context, q, d) {
      final field = d.s('app') == 'fieldflo';
      final person = d.j('person');
      final t = d.j('totals');
      final sales = d.b('sales'), onlyAttendance = d.b('attendance_only');
      final apps = d.strings('apps');
      return [
        PersonHero(
          person: person,
          pill: person.s(field ? 'fieldflo_role' : 'alazeem_role') ?? '',
          child: Column(
            children: [
              MonthSwitch(q, light: true),
              SizedBox(height: 1.78.h),
              SizedBox(
                width: double.infinity,
                child: PillButton(
                  'Monthly PDF',
                  icon: CupertinoIcons.doc_richtext,
                  onTap: () {
                    final params = q.params;
                    AppRoutes.push(
                      PdfPage(
                        title: 'Monthly PDF',
                        eyebrow: '${titleCase(person.s('name') ?? '')} · ${dayText('${d.s('month')}-01', 'MMM yyyy')}',
                        name: '${d.s('app')}-${person.s('code')}-${d.s('month')}.pdf',
                        load: () => ParcApi.file('/people/$userId/report.pdf', params),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        if (apps.length > 1) ...[
          SizedBox(height: 1.78.h),
          Row(
            children: [
              for (final a in apps)
                ParcChip(
                  a == 'fieldflo' ? 'FieldFlo' : 'Al Azeem',
                  on: a == d.s('app'),
                  onTap: () => q.set({'app': a}),
                ),
            ],
          ),
        ],
        SizedBox(height: 2.07.h),
        StatGrid(
          field
              ? [
                  Stat(
                    '${t.i('present')}',
                    'Days present',
                    small: ' / ${t.i('days')}',
                    icon: CupertinoIcons.calendar_badge_plus,
                  ),
                  if (!onlyAttendance) Stat('${t.i('visits')}', 'Visits', icon: Icons.storefront_rounded),
                  if (sales) ...[
                    Stat(
                      '${t.i('productive')}',
                      'Productive',
                      small: ' · ${t.i('productivity')}%',
                      icon: CupertinoIcons.checkmark_circle,
                    ),
                    Stat('${t.i('non_productive')}', 'Non-productive', icon: CupertinoIcons.nosign),
                    Stat('PKR ${money(t.n('value'))}', 'Booked value', icon: CupertinoIcons.money_dollar_circle_fill),
                  ],
                  Stat(duration(t.n('on_duty')), 'Time on duty', icon: CupertinoIcons.stopwatch_fill),
                  if (!onlyAttendance)
                    Stat(
                      duration(t.n('stay')),
                      sales ? 'Time in shops' : 'Time at places',
                      icon: CupertinoIcons.hourglass,
                    ),
                  Stat('${t.i('missing_checkouts')}', 'Missing check-outs', icon: CupertinoIcons.square_arrow_right),
                ]
              : [
                  Stat(
                    '${t.i('started')}',
                    'Days started',
                    small: ' / ${t.i('days')}',
                    icon: CupertinoIcons.play_circle,
                  ),
                  Stat('${t.i('complete')}', 'Days complete', icon: CupertinoIcons.checkmark_seal_fill),
                  Stat('${t.i('average')}%', 'Average completion', icon: CupertinoIcons.speedometer),
                  Stat('${t.i('tasks')}', 'Tasks ticked', icon: CupertinoIcons.list_bullet),
                  Stat('${t.i('photos')}', 'Photos', icon: CupertinoIcons.camera_fill),
                ],
        ),
        const Heading('Month summary'),
        ParcCard(child: Notes(d.strings('summary'))),
        Heading('Day by day', note: field ? 'Tap a day to open it' : 'Tap a day to see its checklist'),
        for (final day in d.l('days').reversed) field ? _fieldDay(day, sales, onlyAttendance) : _checklistDay(day),
      ];
    },
  );

  Widget _fieldDay(J d, bool sales, bool onlyAttendance) {
    final present = d.b('present');
    return Opacity(
      opacity: present ? 1 : .6,
      child: ParcCard(
        margin: EdgeInsets.only(bottom: 1.18.h),
        onTap: present ? () => AppRoutes.push(DayView(userId: userId, date: d.s('date')!)) : null,
        child: Row(
          children: [
            DateBadge(d.s('date')!, dim: !present),
            SizedBox(width: 3.85.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    present ? '${d.s('check_in') ?? '–'}  →  ${d.s('check_out') ?? '–'}' : dayText(d.s('date'), 'EEEE'),
                    style: P.title.copyWith(fontSize: 4.2.sp),
                  ),
                  if (present && !onlyAttendance)
                    Text(
                      '${d.i('visits')} visits'
                      '${sales ? ' · ${d.i('productive')} productive · PKR ${money(d.n('value'))}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: P.small,
                    )
                  else if (present)
                    Text('On duty ${duration(d.n('on_duty'))}', style: P.small),
                ],
              ),
            ),
            SizedBox(width: 1.92.w),
            ToneTag.of(d.j('status')),
          ],
        ),
      ),
    );
  }

  Widget _checklistDay(J d) {
    final sheet = d.l('sheets').firstOrNull;
    return Opacity(
      opacity: sheet == null ? .6 : 1,
      child: ParcCard(
        margin: EdgeInsets.only(bottom: 1.18.h),
        onTap: sheet == null ? null : () => AppRoutes.push(SheetView(id: sheet.i('id'))),
        child: Row(
          children: [
            DateBadge(d.s('date')!, dim: sheet == null),
            SizedBox(width: 3.85.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${d.i('done')} of ${d.i('total')} daily tasks',
                          style: P.title.copyWith(fontSize: 3.9.sp),
                        ),
                      ),
                      ToneTag.of(d.j('status')),
                    ],
                  ),
                  SizedBox(height: 1.18.h),
                  ProgressLine(d.i('percent') / 100),
                  if (sheet != null) ...[
                    SizedBox(height: 0.89.h),
                    Text(
                      '${d.s('first_tick') ?? '–'} to ${d.s('last_tick') ?? '–'}'
                      '${d.i('photos') > 0 ? ' · ${d.i('photos')} photos' : ''}'
                      '${d.i('other') > 0 ? ' · ${d.i('other')} other tasks' : ''}',
                      style: P.small,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Day number over the month's short name.
class DateBadge extends StatelessWidget {
  const DateBadge(this.date, {super.key, this.dim = false});

  final String date;
  final bool dim;

  @override
  Widget build(BuildContext context) => Container(
    width: 14.74.r,
    height: 15.38.r,
    decoration: BoxDecoration(
      gradient: dim ? null : Section.parc.fill,
      color: dim ? const Color(0xFFEDEAE2) : null,
      borderRadius: BorderRadius.circular(4.49.r),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          dayText(date, 'd'),
          style: TextStyle(
            fontSize: 5.13.sp,
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: dim ? P.ink2 : Colors.white,
          ),
        ),
        Text(
          dayText(date, 'EEE'),
          style: TextStyle(fontSize: 2.45.sp, fontWeight: FontWeight.w700, color: dim ? P.muted : P.goldLight),
        ),
      ],
    ),
  );
}
