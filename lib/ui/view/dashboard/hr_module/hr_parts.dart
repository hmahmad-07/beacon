import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/utils/json_x.dart';
import '../../../components/site_design.dart';
import '../../../../core/resources/resources.dart';
import '../../../parc/widgets.dart';
import '../sales/sales_frame.dart';
import '../sales/sales_ui.dart';
import '../sales/sales_widgets.dart';

String hrPkr(num? v) => salesPkr((v ?? 0).toDouble());
String hrMoney(num? v) => salesMoney((v ?? 0).toDouble());

/// 27.5 -> "27.5", 27 -> "27"
String hrDays(num? v) => rate(v);

String hrPeople(int n) => n == 1 ? '1 person' : '${hrMoney(n)} people';

/// "BEACON AMTEX" and "QLTY. ASSURANCE" as people write them; "IT" stays.
String hrName(String? text) {
  final t = text ?? '';
  return t.length <= 3 || t != t.toUpperCase() ? t : titleCase(t);
}

/// What a day is called and its colour. The running day is not worked out yet,
/// so whoever came has only come in.
(String, String) hrKind(String? kind, {bool today = false}) => switch (kind) {
  'present' when today => ('Came in', 'ok'),
  'present' => ('On time', 'ok'),
  'late' => ('Late', 'warn'),
  'short' => ('Short day', 'warn'),
  'half' => ('Half day', 'warn'),
  'outdoor' => ('Outdoor duty', 'info'),
  'leave' => ('On leave', 'info'),
  'holiday' => ('Public holiday', 'info'),
  'rest' => ('Weekly rest', 'info'),
  'absent' => ('Absent', 'bad'),
  _ => ('No record', 'warn'),
};

const hrCame = {'present', 'late', 'short', 'half', 'outdoor'};

/// "9:01 AM – 5:05 PM", "In 9:01 AM", or null: the first time in and the last
/// time out.
String? hrTimes(J day) {
  final came = salesClock(day.s('in')), left = salesClock(day.s('out'));
  if (came == null) return left == null ? null : 'Out $left';
  return left == null ? 'In $came' : '$came – $left';
}

/// "7 h 40 min", or null when there is no time yet.
String? hrHours(num? hours) {
  final minutes = ((hours ?? 0) * 60).round();
  if (minutes <= 0) return null;
  final h = minutes ~/ 60, m = minutes % 60;
  return [if (h > 0) '$h h', if (m > 0) '$m min'].join(' ');
}

/// "9:01 AM – 5:05 PM · 7 h 40 min"
String? hrDayTimes(J day) {
  final times = hrTimes(day), hours = hrHours(day.n('hours'));
  return times == null || hours == null ? times : '$times · $hours';
}

/// Where a time was: what HR wrote on it ("Market visit"), or the site.
String hrPlace(HrScope scope, J visit) => visit.has('note')
    ? plainName(visit.s('note'))
    : visit.has('site')
    ? scope.nameOf(visit.s('site')!, visit.s('site_name') ?? visit.s('name'))
    : plainName(visit.s('name'));

/// On how many days somebody was at each place, the most days first.
List<(String, int)> hrPlacesOf(HrScope scope, List<J> days) {
  final count = <String, int>{};
  for (final day in days) {
    for (final name in {for (final x in day.l('visits')) hrPlace(scope, x)}) {
      if (name.isNotEmpty) count[name] = (count[name] ?? 0) + 1;
    }
  }
  return [for (final e in count.entries) (e.key, e.value)]..sort((a, b) => b.$2.compareTo(a.$2));
}

/// "3 check-ins", or that people were there on duty without one.
String hrCheckIns(int n) => n == 0
    ? 'Outdoor duty'
    : n == 1
    ? '1 check-in'
    : '${hrMoney(n)} check-ins';

/// Every time in and out of a day, one under the other with its place. Null
/// for a day of one time: the day itself says all.
Widget? hrVisits(HrScope scope, J day, {required String? date}) {
  final visits = day.l('visits');
  if (visits.length < 2 &&
      !visits.any((x) => x.has('note') || (x.has('site') && day.has('site') && x.s('site') != day.s('site')))) {
    return null;
  }
  return hrVisitLines(scope, visits, date: date);
}

/// Times in and out, one under the other with their places.
Widget hrVisitLines(HrScope scope, List<J> visits, {required String? date}) {
  return Padding(
    padding: EdgeInsets.only(top: .89.h),
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 3.21.w, vertical: .59.h),
      decoration: BoxDecoration(color: AppColor.cream, borderRadius: BorderRadius.circular(3.21.r)),
      child: Column(
        children: [
          for (final (i, x) in visits.indexed)
            Padding(
              padding: EdgeInsets.symmetric(vertical: .59.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      hrPlace(scope, x).isEmpty ? '${i + 1}' : hrPlace(scope, x),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  SizedBox(width: 2.56.w),
                  Text(
                    [
                      hrTimes(x) ?? 'Outdoor duty',
                      if (x.s('in') != null &&
                          x.s('out') == null &&
                          (i < visits.length - 1 || date != isoDay(pkToday())))
                        'no check-out',
                    ].join(' · '),
                    style: AppText.small.copyWith(
                      color: AppColor.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// A person in a list.
class HrPersonTile extends StatelessWidget {
  const HrPersonTile(
    this.person, {
    super.key,
    this.note,
    this.value,
    this.valueNote,
    this.tone,
    this.below,
    required this.onTap,
  });

  final J person;
  final String? note, value, valueNote;

  /// Colour of a small word under the name, with [valueNote] as the word.
  final String? tone;
  final Widget? below;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppTile(
    leading: SiteAvatar(name: person.s('name') ?? '?', imageUrl: person.s('photo'), size: 11.2.r),
    title: hrName(person.s('name')),
    titleLines: 1,
    note: note ?? hrJob(person),
    noteLines: 1,
    value: value,
    valueNote: tone == null ? valueNote : null,
    trailing: tone == null ? null : ToneTag(valueNote ?? '', tone: tone),
    below: below,
    onTap: onTap,
  );
}

/// "Accountant · Finance"
String hrJob(J person) => [
  if (person.has('designation')) hrName(person.s('designation')),
  if (person.has('department')) hrName(person.s('department')),
].join(' · ');

/// Groups with their share: departments and sites.
List<Widget> hrShares(Color accent, List<J> groups, {bool money = false, void Function(String name)? onTap}) {
  final total = groups.fold<double>(0, (s, g) => s + (g.n(money ? 'amount' : 'count') ?? 0));
  return [
    for (final (i, g) in groups.indexed)
      SalesShareTile.of(
        accent,
        place: i + 1,
        name: hrName(g.s('name')),
        note: money ? hrPeople(g.i('count')) : null,
        amount: (g.n(money ? 'amount' : 'count') ?? 0).toDouble(),
        share: total <= 0 ? 0 : (g.n(money ? 'amount' : 'count') ?? 0) / total,
        shareText: total <= 0 ? null : '${(100 * (g.n(money ? 'amount' : 'count') ?? 0) / total).toStringAsFixed(1)}%',
        onTap: onTap == null ? null : () => onTap(g.s('name') ?? ''),
      ),
  ];
}

/// A pay slip: every part of a salary and what is left to pay.
class HrSlip extends StatelessWidget {
  const HrSlip(this.sum, {super.key});

  final J sum;

  @override
  Widget build(BuildContext context) => SalesList(
    [
      for (final p in sum.l('parts'))
        AppTile(
          title: p.s('name') ?? '',
          value: p.s('key') == 'basic'
              ? hrMoney(p.n('amount'))
              : '${(p.n('amount') ?? 0) < 0 ? '–' : '+'} ${hrMoney((p.n('amount') ?? 0).abs())}',
          quiet: true,
        ),
      AppTile(title: 'To pay', value: hrPkr(sum.n('payable'))),
    ],
    empty: '',
    inset: false,
  );
}

/// Two sheets that pay the same people for the same days.
List<Widget> hrDoubleNotes(List<J> doubles, {bool one = false}) => [
  for (final d in doubles)
    SalesBlock(
      RemarkBox(
        one
            ? 'Paid on two salary sheets of ${dayText(d.s('date'), 'd MMMM')}. Both are counted.'
            : '${hrPeople(d.i('people'))} are on two salary sheets of ${dayText(d.s('date'), 'd MMMM')} '
                  '(${[for (final s in d.l('sheets')) hrPkr(s.n('payable'))].join(' and ')}). Both are counted.',
      ),
    ),
];

/// Allowances on the sheet that the ERP did not add to the amount to pay.
List<Widget> hrOutsideNote(J sum) => [
  if (sum.l('outside').isNotEmpty)
    SalesBlock(
      RemarkBox(
        'Not in this total: '
        '${[for (final p in sum.l('outside')) '${p.s('name')?.toLowerCase()} ${hrPkr(p.n('amount'))}'].join(', ')}.',
      ),
    ),
];

/// The age in years; null when the date cannot be the one of somebody who works.
int? hrAge(String? date) {
  final born = DateTime.tryParse(date ?? ''), today = pkToday();
  if (born == null) return null;
  final had = today.month > born.month || (today.month == born.month && today.day >= born.day);
  final age = today.year - born.year - (had ? 0 : 1);
  return age >= 14 && age <= 90 ? age : null;
}

/// "Loan", "Annual", "Charge sheet": what one record is about.
String hrRecordTitle(String kind, J r) {
  final title = r.s('title') ?? '';
  return switch (kind) {
    'chargesheets' => 'Charge sheet',
    'advances' when title.isEmpty || title == 'No type' => 'Advance',
    'increments' when title.isEmpty || title == 'No type' => 'Increment',
    _ => title,
  };
}

/// Paid or not; how far the accounts are with it says nothing to the reader.
String? hrRecordState(String kind, J r) => kind == 'encashments' ? null : r.s('state');
