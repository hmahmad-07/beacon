import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../parc/filters.dart';
import '../../parc/motion.dart';
import '../../parc/page.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../fieldflo/order_lines.dart';
import '../fieldflo/visit_view.dart';
import 'month_view.dart';
import 'person_widgets.dart';
import '../../../core/network/api_paths.dart';

/// One person's FieldFlo day: attendance, map, and every visit with its order.
class DayView extends StatelessWidget {
  const DayView({super.key, required this.userId, required this.date});

  final int userId;
  final String date;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: ApiPath.personDay(userId),
    params: {'date': date},
    title: "Person's day",
    loading: 'Loading the day…',
    actions: (context, q) => [
      RoundIcon(
        CupertinoIcons.calendar,
        tooltip: 'Open the month',
        onTap: () => AppRoutes.push(MonthView(userId: userId, app: 'fieldflo', month: q.param('date').substring(0, 7))),
      ),
    ],
    blocks: (context, q, d) {
      final sales = d.b('sales');
      final visits = d.l('rows');
      final points = d.l('points');
      return [
        PersonHero(person: d.j('person'), pill: d.s('role') ?? '', child: DaySwitch(q, light: true)),
        SizedBox(height: 2.07.h),
        Row(
          children: [
            ToneTag.of(d.j('status')),
            SizedBox(width: 2.56.w),
            Expanded(child: Text(dayText(d.s('date'), 'EEEE, d MMMM yyyy'), style: AppText.small)),
          ],
        ),
        SizedBox(height: 1.48.h),
        StatGrid([
          Stat(duration(d.n('on_duty')), 'Time on duty', icon: CupertinoIcons.stopwatch_fill),
          Stat('${d.i('visits')}', sales ? 'Visits' : 'Visits and activities', icon: Icons.storefront_rounded),
          if (sales) ...[
            Stat(
              '${d.i('productive')}',
              'Productive',
              small: ' / ${d.i('visits')}',
              icon: CupertinoIcons.checkmark_circle,
            ),
            Stat('PKR ${money(d.n('value'))}', 'Booked value', icon: CupertinoIcons.money_dollar_circle_fill),
          ] else
            Stat(duration(d.n('stay')), 'Time at places', icon: CupertinoIcons.hourglass),
        ]),
        const Heading('Attendance'),
        ParcCard(
          padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 0.59.h),
          child: TileGroup([
            _Mark('Check-in', d.j('in')),
            _Mark('Check-out', d.j('out'), missing: d.b('is_today') && d.has('in') ? 'Still on duty' : 'Not recorded'),
          ]),
        ),
        if (points.isNotEmpty) ...[const Heading('Map', note: 'In the order of the day'), DayMap(points)],
        Heading(sales ? 'Visits and orders' : 'Visits and activities', note: '${visits.length} on this day'),
        if (visits.isEmpty) ParcCard(child: Text('No visits on this day.', style: AppText.body)),
        for (final (i, v) in visits.indexed) _VisitCard(v, number: i + 1),
        if (d.strings('notes').isNotEmpty) ...[
          const Heading('Day summary'),
          ParcCard(child: Notes(d.strings('notes'))),
        ],
      ];
    },
  );
}

/// One line of the attendance: photo or icon, place, and the time.
class _Mark extends StatelessWidget {
  const _Mark(this.label, this.mark, {this.missing = 'Not recorded'});

  final String label, missing;
  final J mark;

  @override
  Widget build(BuildContext context) {
    final photo = mark.s('photo');
    final lat = mark.n('lat'), lng = mark.n('lng');
    final isIn = label == 'Check-in';
    return AppTile(
      leading: photo != null
          ? PhotoStrip([photo], size: 11.2.r)
          : TileIcon(
              isIn ? CupertinoIcons.square_arrow_left : CupertinoIcons.square_arrow_right,
              tone: mark.isEmpty ? 'plain' : (isIn ? 'ok' : 'warn'),
            ),
      title: label,
      note: mark.isEmpty ? missing : mark.s('address') ?? 'No address',
      noteLines: 3,
      value: mark.isEmpty ? '–' : mark.s('time') ?? '–',
      below: mark.s('reason') == null && (lat == null || lng == null)
          ? null
          : Padding(
              padding: EdgeInsets.only(left: 11.2.r + 3.53.w, top: 0.89.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (mark.s('reason') != null) ...[
                    RemarkBox(mark.s('reason')!, label: 'Reason'),
                    SizedBox(height: 0.89.h),
                  ],
                  if (lat != null && lng != null) MapLink(lat, lng),
                ],
              ),
            ),
    );
  }
}

/// "Open in Maps" for one place.
class MapLink extends StatelessWidget {
  const MapLink(this.lat, this.lng, {super.key, this.wide = false});

  final num lat, lng;
  final bool wide;

  @override
  Widget build(BuildContext context) => ActionPill(
    CupertinoIcons.map_fill,
    'Open in Maps',
    wide: wide,
    onTap: () => Utils.launchURL('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
  );
}

/// One visit of the day: where, when, how long, what was ordered. A tap opens
/// the whole visit.
class _VisitCard extends StatelessWidget {
  const _VisitCard(this.v, {required this.number});

  final J v;
  final int number;

  @override
  Widget build(BuildContext context) => ParcCard(
    onTap: () => AppRoutes.push(VisitView(id: v.i('id'))),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _Numbered(number),
            SizedBox(width: 3.85.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(v.s('place') ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.title),
                  SizedBox(height: 0.59.h),
                  ToneTag.of(v.j('status')),
                ],
              ),
            ),
            SizedBox(width: 1.92.w),
            Icon(CupertinoIcons.chevron_right, size: 4.81.r, color: AppColor.muted),
          ],
        ),
        SizedBox(height: 1.48.h),
        ChipWrap([
          if (v.s('time') != null) InfoChip(CupertinoIcons.clock, v.s('time')!),
          if (v.s('channel') != null) InfoChip(CupertinoIcons.tag, v.s('channel')!),
          if (v.has('stay')) InfoChip(CupertinoIcons.hourglass, 'Stayed ${stayText(v.n('stay'))}'),
        ]),
        if (v.s('detail') != null) ...[
          SizedBox(height: 1.33.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 0.2.h),
                child: Icon(CupertinoIcons.location_solid, size: 4.17.r, color: AppColor.info),
              ),
              SizedBox(width: 1.92.w),
              Expanded(
                child: Text(v.s('detail')!, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.small),
              ),
            ],
          ),
        ],
        if (v.l('items').isNotEmpty) ...[SizedBox(height: 1.48.h), OrderLines(v.l('items'), total: v.n('value'))],
        if (v.s('remark') != null) ...[SizedBox(height: 1.18.h), RemarkBox(v.s('remark')!)],
        if (v.strings('photos').isNotEmpty) ...[
          SizedBox(height: 1.48.h),
          PhotoStrip(v.strings('photos'), size: 15.38.r),
        ],
      ],
    ),
  );
}

/// The shop's icon with the visit's place in the day.
class _Numbered extends StatelessWidget {
  const _Numbered(this.number);

  final int number;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 14.1.r,
    height: 14.1.r,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        GradientIcon(Icons.storefront_rounded, section: Section.fieldflo, size: 13.46.r),
        Positioned(
          right: -0.96.r,
          top: -0.96.r,
          child: Container(
            constraints: BoxConstraints(minWidth: 5.77.r),
            height: 5.77.r,
            padding: EdgeInsets.symmetric(horizontal: 1.28.r),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: AppGradient.gold,
              borderRadius: BorderRadius.circular(AppSize.pill),
              border: Border.all(color: AppColor.white, width: AppSize.stroke),
            ),
            child: Text(
              '$number',
              textScaler: TextScaler.noScaling,
              style: TextStyle(fontSize: 2.4.sp, height: 1, fontWeight: FontWeight.w800, color: AppColor.onGold),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The day's places on Google Maps, joined in time order.
class DayMap extends StatelessWidget {
  const DayMap(this.points, {super.key});

  final List<J> points;

  /// Switched off in tests, where there is no Google Maps.
  static bool enabled = true;

  @override
  Widget build(BuildContext context) {
    final places = [for (final p in points) LatLng(p.n('lat')!.toDouble(), p.n('lng')!.toDouble())];
    if (!enabled) return Container(height: 83.33.r, color: AppColor.line);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6.41.r),
      child: SizedBox(
        height: 89.74.r,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: places.first, zoom: 13),
          onMapCreated: (controller) => Future<void>.delayed(Motion.page, () {
            if (places.length > 1) {
              controller.animateCamera(CameraUpdate.newLatLngBounds(_bounds(places), 44));
            }
          }),
          gestureRecognizers: const {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
          markers: {
            for (final (i, p) in points.indexed)
              Marker(
                markerId: MarkerId('$i'),
                position: places[i],
                infoWindow: InfoWindow(title: p.s('label')),
                icon: BitmapDescriptor.defaultMarkerWithHue(switch (p.s('kind')) {
                  'in' => BitmapDescriptor.hueGreen,
                  'out' => BitmapDescriptor.hueRose,
                  _ => BitmapDescriptor.hueOrange,
                }),
              ),
          },
          polylines: {
            Polyline(polylineId: const PolylineId('day'), points: places, color: AppColor.info, width: AppSize.mapLine),
          },
        ),
      ),
    );
  }

  static LatLngBounds _bounds(List<LatLng> places) {
    var (s, w, n, e) = (90.0, 180.0, -90.0, -180.0);
    for (final p in places) {
      if (p.latitude < s) s = p.latitude;
      if (p.latitude > n) n = p.latitude;
      if (p.longitude < w) w = p.longitude;
      if (p.longitude > e) e = p.longitude;
    }
    return LatLngBounds(southwest: LatLng(s, w), northeast: LatLng(n, e));
  }
}
