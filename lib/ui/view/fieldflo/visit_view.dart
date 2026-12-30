import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../people/day_view.dart';
import '../people/person_widgets.dart';
import 'order_lines.dart';

/// One visit with all its orders and photos.
class VisitView extends StatelessWidget {
  const VisitView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/fieldflo/visits/$id',
    title: 'Visit',
    eyebrow: 'FieldFlo',
    blocks: (context, q, v) {
      final person = v.j('person');
      final lat = v.n('lat'), lng = v.n('lng');
      final phone = v.s('phone');
      return [
        NightHero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(child: HeroPill(v.s('channel') ?? 'Visit')),
                  SizedBox(width: 2.56.w),
                  ToneTag.of(v.j('result')),
                ],
              ),
              SizedBox(height: 1.78.h),
              Text(v.s('place') ?? '', style: P.h1.copyWith(color: Colors.white)),
              SizedBox(height: 0.59.h),
              Text(
                when(v.s('at'), 'EEEE, d MMM yyyy · hh:mm a'),
                style: P.body.copyWith(color: Colors.white.withValues(alpha: .72)),
              ),
              if (v.i('value') > 0) ...[
                SizedBox(height: 1.78.h),
                Text(
                  'PKR ${money(v.n('value'))}',
                  style: P.h1.copyWith(color: P.goldLight, fontSize: 7.05.sp),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 2.07.h),
        ParcCard(
          onTap: () => AppRoutes.push(DayView(userId: person.i('id'), date: v.s('at')!.substring(0, 10))),
          child: PersonHead(person, end: const Icon(Icons.chevron_right_rounded, color: P.muted)),
        ),
        ParcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Facts([
                if (v.s('owner') != null) ('Owner / person met', v.s('owner')),
                ('Phone', phone),
                ('Address', v.s('address')),
                ('Time at the place', v.s('stay')),
                ('Remarks', v.s('remarks')),
                ('Received', when(v.s('received'))),
              ]),
              Wrap(
                spacing: 3.21.r,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (lat != null && lng != null) MapLink(lat, lng),
                  if (phone != null)
                    TextButton.icon(
                      onPressed: () => Utils.launchURL('tel:${phone.replaceAll(' ', '')}'),
                      icon: Icon(Icons.call_rounded, size: 5.13.r, color: P.ok),
                      label: const Text(
                        'Call',
                        style: TextStyle(color: P.ok, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (v.strings('photos').isNotEmpty) ...[
          const Heading('Photos'),
          ParcCard(child: PhotoStrip(v.strings('photos'), size: 29.49.r)),
        ],
        for (final o in v.l('orders')) ...[
          Heading(o.b('productive') ? 'Order' : 'Visit result', note: when(o.s('at'))),
          ParcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (o.b('productive') && o.l('items').isNotEmpty)
                  OrderLines(o.l('items'), total: o.n('amount'))
                else if (!o.b('productive'))
                  const ToneTag('Not productive', tone: 'bad'),
                if (o.s('remarks') != null) ...[SizedBox(height: 1.18.h), Text(o.s('remarks')!, style: P.body)],
                if (o.has('stay')) Text('${stayText(o.n('stay'))} at the shop', style: P.small),
                if (o.strings('photos').isNotEmpty) ...[SizedBox(height: 1.48.h), PhotoStrip(o.strings('photos'))],
              ],
            ),
          ),
        ],
      ];
    },
  );
}
