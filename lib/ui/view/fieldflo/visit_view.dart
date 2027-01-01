import 'package:flutter/cupertino.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../parc/page.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../people/day_view.dart';
import '../people/person_widgets.dart';
import 'order_lines.dart';
import '../../../core/network/api_paths.dart';

/// One visit with all its orders and photos.
class VisitView extends StatelessWidget {
  const VisitView({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.visit(id),
    title: 'Visit',
    loading: 'Loading the visit…',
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
              Text(v.s('place') ?? '', style: AppText.h1.copyWith(color: AppColor.white)),
              SizedBox(height: 0.59.h),
              Text(
                when(v.s('at'), 'EEEE, d MMM yyyy · hh:mm a'),
                style: AppText.body.copyWith(color: AppColor.white.withValues(alpha: .72)),
              ),
              if (v.i('value') > 0) ...[
                SizedBox(height: 1.78.h),
                Text(
                  'PKR ${money(v.n('value'))}',
                  style: AppText.h1.copyWith(color: AppColor.goldLight, fontSize: 7.05.sp),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 2.07.h),
        ParcCard(
          onTap: () => AppRoutes.push(DayView(userId: person.i('id'), date: v.s('at')!.substring(0, 10))),
          child: PersonHead(person, end: const Icon(CupertinoIcons.chevron_right, color: AppColor.muted)),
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
              if ((lat != null && lng != null) || phone != null)
                Padding(
                  padding: EdgeInsets.only(top: 0.89.h),
                  child: Row(
                    children: [
                      if (lat != null && lng != null) Expanded(child: MapLink(lat, lng, wide: true)),
                      if (lat != null && lng != null && phone != null) SizedBox(width: 3.21.w),
                      if (phone != null)
                        Expanded(
                          child: ActionPill(
                            CupertinoIcons.phone_fill,
                            'Call',
                            tone: 'ok',
                            wide: true,
                            onTap: () => Utils.launchURL('tel:${phone.replaceAll(' ', '')}'),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (v.strings('photos').isNotEmpty) ...[
          const Heading('Photos'),
          ParcCard(child: PhotoGrid(v.strings('photos'))),
        ],
        for (final o in v.l('orders')) ...[
          Heading(o.b('productive') ? 'Order' : 'Visit result', note: when(o.s('at'))),
          ParcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (o.b('productive') && o.l('items').isNotEmpty)
                  OrderLines(o.l('items'), total: o.n('amount'), open: true)
                else if (!o.b('productive'))
                  const ToneTag('Not productive', tone: 'bad'),
                if (o.s('remarks') != null) ...[SizedBox(height: 1.18.h), RemarkBox(o.s('remarks')!)],
                if (o.has('stay')) ...[
                  SizedBox(height: 1.18.h),
                  InfoChip(CupertinoIcons.hourglass, '${stayText(o.n('stay'))} at the shop'),
                ],
                if (o.strings('photos').isNotEmpty) ...[SizedBox(height: 1.48.h), PhotoStrip(o.strings('photos'))],
              ],
            ),
          ),
        ],
      ];
    },
  );
}
