import 'package:flutter/cupertino.dart';

import '../../../../core/extensions/sizer.dart';
import '../../../../core/utils/json_x.dart';
import '../../../components/site_design.dart' hide AppTile;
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

/// What a day is called and its colour.
(String, String) hrKind(String? kind) => switch (kind) {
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

IconData hrKindIcon(String? kind) => switch (kind) {
  'present' => CupertinoIcons.checkmark_circle_fill,
  'late' || 'short' || 'half' => CupertinoIcons.clock_fill,
  'outdoor' => CupertinoIcons.location_fill,
  'leave' => CupertinoIcons.airplane,
  'holiday' || 'rest' => CupertinoIcons.moon_fill,
  'absent' => CupertinoIcons.xmark_circle_fill,
  _ => CupertinoIcons.question_circle_fill,
};

const hrCame = {'present', 'late', 'short', 'half', 'outdoor'};

/// "9:01 AM – 5:05 PM", "In 9:01 AM", or null.
String? hrTimes(J day) {
  final came = salesClock(day.s('in')), left = salesClock(day.s('out'));
  if (came == null) return null;
  return left == null ? 'In $came' : '$came – $left';
}

/// A person in a list.
class HrPersonTile extends StatelessWidget {
  const HrPersonTile(this.person, {super.key, this.note, this.value, this.valueNote, this.tone, required this.onTap});

  final J person;
  final String? note, value, valueNote;

  /// Colour of a small word under the name, with [valueNote] as the word.
  final String? tone;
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

/// Two sheets that pay the same people for the same days, said plainly.
List<Widget> hrDoubleNotes(List<J> doubles) => [
  for (final d in doubles)
    SalesBlock(
      RemarkBox(
        'The ERP has two salary sheets of ${dayText(d.s('date'), 'd MMMM')} with ${hrPeople(d.i('people'))} on both: '
        '${[for (final s in d.l('sheets')) 'no. ${s.s('sheet')} (${hrPkr(s.n('payable'))})'].join(' and ')}. '
        'Both are counted here, as in the ERP. HR has to say which one is right.',
      ),
    ),
];

/// Allowances on the sheet that the ERP did not add to the amount to pay.
List<Widget> hrOutsideNote(J sum) => [
  if (sum.l('outside').isNotEmpty)
    SalesBlock(
      RemarkBox(
        'On the salary sheet, but not in this total: '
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
