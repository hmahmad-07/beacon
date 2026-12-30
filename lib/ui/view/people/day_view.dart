import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../fieldflo/order_lines.dart';
import '../fieldflo/visit_view.dart';
import 'month_view.dart';
import 'person_widgets.dart';

/// One person's FieldFlo day: attendance, map, and every visit with its order.
class DayView extends StatelessWidget {
  const DayView({super.key, required this.userId, required this.date});

  final int userId;
  final String date;

  @override
  Widget build(BuildContext context) => ApiPage(
    path: '/people/$userId/day',
    params: {'date': date},
    title: "Person's day",
    eyebrow: 'FieldFlo',
    actions: (context, q) => [
      RoundIcon(
        Icons.calendar_view_month_rounded,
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
            Expanded(child: Text(dayText(d.s('date'), 'EEEE, d MMMM yyyy'), style: P.small)),
          ],
        ),
        SizedBox(height: 1.48.h),
        StatGrid([
          Stat(duration(d.n('on_duty')), 'Time on duty', icon: Icons.timelapse_rounded),
          Stat('${d.i('visits')}', sales ? 'Visits' : 'Visits and activities', icon: Icons.storefront_rounded),
          if (sales) ...[
            Stat('${d.i('productive')}', 'Productive', small: ' / ${d.i('visits')}', icon: Icons.task_alt_rounded),
            Stat('PKR ${money(d.n('value'))}', 'Booked value', icon: Icons.payments_rounded),
          ] else
            Stat(duration(d.n('stay')), 'Time at places', icon: Icons.hourglass_bottom_rounded),
        ]),
        const Heading('Attendance'),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _Mark('Check-in', d.j('in'))),
              SizedBox(width: 3.21.w),
              Expanded(
                child: _Mark(
                  'Check-out',
                  d.j('out'),
                  missing: d.b('is_today') && d.has('in') ? 'Still on duty' : 'Not recorded',
                ),
              ),
            ],
          ),
        ),
        if (points.isNotEmpty) ...[const Heading('Map', note: 'In the order of the day'), DayMap(points)],
        Heading(sales ? 'Visits and orders' : 'Visits and activities', note: '${visits.length} on this day'),
        if (visits.isEmpty) ParcCard(child: Text('No visits on this day.', style: P.body)),
        for (final (i, v) in visits.indexed) _VisitCard(v, number: i + 1, last: i == visits.length - 1),
        if (d.strings('notes').isNotEmpty) ...[
          const Heading('Day summary'),
          ParcCard(child: Notes(d.strings('notes'))),
        ],
      ];
    },
  );
}

class _Mark extends StatelessWidget {
  const _Mark(this.label, this.mark, {this.missing = 'Not recorded'});

  final String label, missing;
  final J mark;

  @override
  Widget build(BuildContext context) {
    final photo = mark.s('photo');
    final lat = mark.n('lat'), lng = mark.n('lng');
    return ParcCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(3.85.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (photo != null)
                PhotoStrip([photo], size: 14.74.r)
              else
                Container(
                  width: 14.74.r,
                  height: 14.74.r,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDEAE2),
                    borderRadius: BorderRadius.circular(3.85.r),
                  ),
                  child: Icon(Icons.schedule_rounded, color: P.muted, size: 6.41.r),
                ),
              SizedBox(width: 3.21.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: P.small.copyWith(fontSize: 3.03.sp)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(mark.isEmpty ? '–' : mark.s('time') ?? '–', style: P.title),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 1.18.h),
          Text(
            mark.isEmpty ? missing : mark.s('address') ?? 'No address',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: P.small.copyWith(fontSize: 3.03.sp),
          ),
          if (mark.s('reason') != null)
            Text(
              'Reason: ${mark.s('reason')}',
              style: P.small.copyWith(color: P.warn, fontSize: 3.03.sp),
            ),
          if (lat != null && lng != null) MapLink(lat, lng),
        ],
      ),
    );
  }
}

/// "Open in Maps" for one place.
class MapLink extends StatelessWidget {
  const MapLink(this.lat, this.lng, {super.key});

  final num lat, lng;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => Utils.launchURL('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 1.18.h),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.place_rounded, size: 4.81.r, color: P.info),
          SizedBox(width: 1.28.w),
          Text(
            'Open in Maps',
            style: TextStyle(fontSize: 3.32.sp, fontWeight: FontWeight.w700, color: P.info),
          ),
        ],
      ),
    ),
  );
}

class _VisitCard extends StatelessWidget {
  const _VisitCard(this.v, {required this.number, required this.last});

  final J v;
  final int number;
  final bool last;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 10.9.r,
          child: Column(
            children: [
              Container(
                width: 8.97.r,
                height: 8.97.r,
                margin: EdgeInsets.only(top: 2.07.h),
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: P.goldFill),
                child: Text(
                  '$number',
                  style: TextStyle(fontSize: 3.32.sp, fontWeight: FontWeight.w800, color: const Color(0xFF1A1205)),
                ),
              ),
              if (!last) Expanded(child: Container(width: 2, color: P.goldLight.withValues(alpha: .5))),
            ],
          ),
        ),
        SizedBox(width: 2.56.w),
        Expanded(
          child: ParcCard(
            onTap: () => AppRoutes.push(VisitView(id: v.i('id'))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(v.s('place') ?? '', style: P.title)),
                    SizedBox(width: 2.56.w),
                    ToneTag.of(v.j('status')),
                  ],
                ),
                SizedBox(height: 0.3.h),
                Text(
                  [
                    v.s('time'),
                    v.s('channel'),
                    if (v.has('stay')) 'stayed ${stayText(v.n('stay'))}',
                  ].whereType<String>().join(' · '),
                  style: P.small,
                ),
                if (v.s('detail') != null)
                  Text(v.s('detail')!, maxLines: 2, overflow: TextOverflow.ellipsis, style: P.small),
                if (v.l('items').isNotEmpty) ...[
                  SizedBox(height: 1.48.h),
                  OrderLines(v.l('items'), total: v.n('value')),
                ],
                if (v.s('remark') != null) ...[
                  SizedBox(height: 1.18.h),
                  Text('“${v.s('remark')}”', style: P.body.copyWith(fontSize: 3.61.sp)),
                ],
                if (v.strings('photos').isNotEmpty) ...[
                  SizedBox(height: 1.48.h),
                  PhotoStrip(v.strings('photos'), size: 17.31.r),
                ],
              ],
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
    if (!enabled) return Container(height: 83.33.r, color: P.line);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6.41.r),
      child: SizedBox(
        height: 89.74.r,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: places.first, zoom: 13),
          onMapCreated: (controller) => Future<void>.delayed(const Duration(milliseconds: 350), () {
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
          polylines: {Polyline(polylineId: const PolylineId('day'), points: places, color: P.info, width: 3)},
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
