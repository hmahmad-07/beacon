import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../people/person_widgets.dart';

/// One person's checklist on one day: every task, when it was ticked, photos.
class SheetView extends StatelessWidget {
  const SheetView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/alazeem/sheet/$id',
    title: 'Checklist',
    loading: 'Loading the checklist…',
    eyebrow: 'Al Azeem',
    blocks: (context, q, d) {
      final total = d.i('total');
      return [
        PersonHero(
          person: d.j('person'),
          pill: d.s('role') ?? '',
          child: Row(
            children: [
              PercentRing(total == 0 ? 0 : (d.i('done') * 100 / total).round(), size: 22.44.r, dark: true),
              SizedBox(width: 4.49.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${d.i('done')} of $total daily tasks', style: P.h2.copyWith(color: Colors.white)),
                    Text(
                      '${dayText(d.s('date'))}\n${d.i('ticked')} ticked in all'
                      '${d.s('reports_to') == null ? '' : ' · reports to ${d.s('reports_to')}'}',
                      style: P.small.copyWith(color: Colors.white.withValues(alpha: .72)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final s in d.l('sections')) ...[
          Heading(
            s.s('title') ?? '',
            note: '${s.l('items').where((i) => i.s('state') != 'open').length} of ${s.l('items').length} done',
          ),
          ParcCard(
            padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.59.h),
            child: Column(children: [for (final (n, i) in s.l('items').indexed) _Task(i, line: n > 0)]),
          ),
        ],
      ];
    },
  );
}

class _Task extends StatelessWidget {
  const _Task(this.i, {required this.line});

  final J i;
  final bool line;

  @override
  Widget build(BuildContext context) {
    final state = i.s('state');
    final (icon, color) = switch (state) {
      'done' => (CupertinoIcons.checkmark_circle_fill, P.ok),
      'carried' => (CupertinoIcons.checkmark_circle, P.info),
      _ => (CupertinoIcons.circle, const Color(0xFFC9C4B8)),
    };
    return Container(
      padding: EdgeInsets.symmetric(vertical: 1.63.h),
      decoration: BoxDecoration(
        border: line ? const Border(top: BorderSide(color: P.line)) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 6.73.r, color: color),
          SizedBox(width: 3.21.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.s('task') ?? '',
                  style: P.body.copyWith(color: P.ink, fontSize: 3.9.sp),
                ),
                SizedBox(height: 0.3.h),
                Text(
                  [
                    i.s('time'),
                    i.s('frequency'),
                    if (state == 'done') 'ticked ${when(i.s('at'), 'hh:mm a')}',
                    if (state == 'carried') 'done ${when(i.s('at'), 'd MMM')}',
                  ].whereType<String>().join(' · '),
                  style: P.small.copyWith(fontSize: 3.03.sp),
                ),
                if (i.s('note') != null) Text('Note: ${i.s('note')}', style: P.small.copyWith(color: P.goldText)),
                if (i.strings('photos').isNotEmpty) ...[
                  SizedBox(height: 1.18.h),
                  PhotoStrip(i.strings('photos'), size: 17.31.r),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
