import 'package:flutter/cupertino.dart';

import '../../../../core/controllers/hr_scope.dart';
import '../../../../core/utils/json_x.dart';
import '../../../../core/utils/sales_pdf.dart';
import '../../../parc/widgets.dart';
import '../hr_module/hr_page.dart';
import '../hr_module/hr_parts.dart';
import '../sales/sales_activity_view.dart' show SalesDayBadge;
import '../sales/sales_frame.dart';
import '../sales/sales_ui.dart';
import '../stock_module/stock_parts.dart' show StockRows;
import '../../../../core/network/api_paths.dart';

/// First page of Vehicles: the month's trips, kilometres, fuel, toll and
/// bottles, then each vehicle, driver and day.
class VehiclesHubView extends StatefulWidget {
  const VehiclesHubView({super.key});

  @override
  State<VehiclesHubView> createState() => _VehiclesHubViewState();
}

class _VehiclesHubViewState extends State<VehiclesHubView> {
  final _scope = VehicleScope();

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HrPage(
    scope: _scope,
    report: Report.overview,
    title: 'Vehicles',
    onBody: (body) => _scope.sites = [for (final s in body.j('data').l('sites')) (s.s('id') ?? '', s.s('name') ?? '')],
    children: (v) {
      final d = v.body.j('data'), s = v.summary;
      final vehicles = d.l('vehicles'), drivers = d.l('drivers'), days = d.l('days');
      return [
        SalesFigure.of(
          v.accent,
          label: 'Trips in ${dayText('${_scope.monthKey}-01', 'MMMM')}',
          value: hrMoney(s.n('trips')),
          note: s.i('trips') == 0
              ? 'No trip yet'
              : '${salesCount(s.i('vehicles'), 'vehicle')} · ${salesCount(s.i('days'), 'day')}',
        ),
        ..._totals(v, s),
        Heading('Latest trips', onMore: s.i('trips') == 0 ? null : () => pushHr(vehicleTripsPage(_scope))),
        SalesList([
          for (final t in d.l('latest').take(3)) _tripTile(_scope, v, t),
        ], empty: 'No trips in this month or the one before.'),
        if (vehicles.isNotEmpty) ...[
          const Heading('Vehicles'),
          SalesList([
            for (final x in vehicles)
              _groupTile(
                v,
                x,
                CupertinoIcons.bus,
                plainName(x.s('vehicle_name')),
                () => _groupPage(_scope, plainName(x.s('vehicle_name')), {'vehicle': x.s('vehicle') ?? ''}),
              ),
          ], empty: ''),
        ],
        if (drivers.isNotEmpty) ...[
          const Heading('Drivers'),
          StockRows(
            drivers,
            (x) => _groupTile(
              v,
              x,
              CupertinoIcons.person_fill,
              hrName(x.s('driver')),
              () => _groupPage(_scope, hrName(x.s('driver')), {'driver': x.s('driver') ?? ''}),
            ),
            empty: '',
            first: 5,
            inset: true,
          ),
        ],
        if (days.isNotEmpty) ...[
          const Heading('Every day'),
          StockRows(days, (x) => _dayTile(_scope, v, x), empty: '', first: 7, inset: true),
        ],
      ];
    },
    pdf: (v) => (
      facts: _facts(v.summary),
      tables: [
        for (final (title, key, name) in const [
          ('Vehicles', 'vehicles', 'vehicle_name'),
          ('Drivers', 'drivers', 'driver'),
          ('Every day', 'days', 'date'),
        ])
          _groupsTable(
            title,
            v.body.j('data').l(key),
            (x) => key == 'days' ? dayText(x.s(name)) : plainName(x.s(name)),
          ),
      ],
      note: _kmNote(v.summary),
    ),
  );
}

/// "45.5 L"
String _litres(num? v) => '${rate(v)} L';

String _km(num? v) => '${hrMoney(v)} km';

/// Said only when some trips have no end reading: the sum is then not all.
String? _kmNote(J s) => s.i('km_trips') >= s.i('trips')
    ? null
    : s.i('km_trips') == 0
    ? 'No kilometres were written for these trips.'
    : 'Kilometres were written for ${hrMoney(s.i('km_trips'))} of ${hrMoney(s.i('trips'))} trips.';

/// The four sums of some trips, and what is missing in them.
List<Widget> _totals(HrView v, J s) {
  final note = _kmNote(s);
  return [
    if (s.i('trips') > 0)
      SalesBoxes.of(v.accent, [
        (CupertinoIcons.location_fill, 'Kilometres', hrMoney(s.n('km'))),
        (CupertinoIcons.drop_fill, 'Fuel, litres', rate(s.n('fuel'))),
        (CupertinoIcons.cube_box_fill, '19L bottles out', hrMoney(s.n('bottles_out'))),
        (CupertinoIcons.arrow_uturn_left, '19L bottles back', hrMoney(s.n('bottles_back'))),
      ]),
    if ((s.n('toll') ?? 0) > 0)
      SalesList([
        AppTile(
          leading: TileIcon(CupertinoIcons.money_dollar_circle_fill, color: v.accent),
          title: 'Toll',
          value: hrPkr(s.n('toll')),
        ),
      ], empty: ''),
    if (note != null) SalesBlock(RemarkBox(note)),
  ];
}

List<(String, String)> _facts(J s) => [
  ('Trips', hrMoney(s.n('trips'))),
  ('Kilometres', hrMoney(s.n('km'))),
  ('Fuel', _litres(s.n('fuel'))),
  ('Toll', hrPkr(s.n('toll'))),
  ('19L bottles out', hrMoney(s.n('bottles_out'))),
  ('19L bottles back', hrMoney(s.n('bottles_back'))),
];

SalesTable _groupsTable(String title, List<J> rows, String Function(J row) name) => SalesTable(
  title,
  const [
    SalesColumn('', flex: 4),
    SalesColumn('Trips', right: true, flex: 1.3),
    SalesColumn('Km', right: true, flex: 1.5),
    SalesColumn('Fuel, L', right: true, flex: 1.5),
    SalesColumn('Toll', right: true, flex: 1.6),
    SalesColumn('Out', right: true, flex: 1.5),
    SalesColumn('Back', right: true, flex: 1.5),
  ],
  [
    for (final x in rows)
      [
        name(x),
        hrMoney(x.n('trips')),
        hrMoney(x.n('km')),
        rate(x.n('fuel')),
        hrMoney(x.n('toll')),
        hrMoney(x.n('bottles_out')),
        hrMoney(x.n('bottles_back')),
      ],
  ],
);

SalesTable _tripsTable(List<J> trips) => SalesTable(
  'Trips',
  const [
    SalesColumn('Date', flex: 1.8),
    SalesColumn('Vehicle', flex: 3.2),
    SalesColumn('Driver', flex: 2.8),
    SalesColumn('Km', right: true, flex: 1.1),
    SalesColumn('Fuel, L', right: true, flex: 1.3),
    SalesColumn('Toll', right: true, flex: 1.2),
    SalesColumn('Out', right: true, flex: 1.1),
    SalesColumn('Back', right: true, flex: 1.1),
  ],
  [
    for (final t in trips)
      [
        dayText(t.s('date'), 'd MMM yyyy'),
        plainName(t.s('vehicle_name')),
        hrName(t.s('driver')),
        t.has('km') ? hrMoney(t.n('km')) : '',
        for (final k in ['fuel']) (t.n(k) ?? 0) > 0 ? rate(t.n(k)) : '',
        for (final k in ['toll', 'bottles_out', 'bottles_back']) (t.n(k) ?? 0) > 0 ? hrMoney(t.n(k)) : '',
      ],
  ],
);

Widget _tripTile(HrScope scope, HrView v, J t, {bool day = true, bool vehicle = true}) => AppTile(
  leading: day ? SalesDayBadge(t.s('date') ?? '', v.accent) : TileIcon(CupertinoIcons.bus, color: v.accent),
  title: vehicle ? plainName(t.s('vehicle_name')) : hrName(t.s('driver')),
  titleLines: 1,
  note: [
    if (vehicle && t.has('driver')) hrName(t.s('driver')),
    if (t.has('shift')) t.s('shift')!,
    if (!vehicle && (t.n('bottles_out') ?? 0) > 0) '${hrMoney(t.n('bottles_out'))} bottles',
    if (t.b('open')) 'not closed',
  ].join(' · '),
  noteLines: 1,
  value: t.has('km') ? _km(t.n('km')) : null,
  valueNote: vehicle && (t.n('bottles_out') ?? 0) > 0 ? '${hrMoney(t.n('bottles_out'))} bottles' : null,
  onTap: () => pushHr(vehicleTripPage(scope, t.s('id') ?? '')),
);

Widget _groupTile(HrView v, J x, IconData icon, String title, Widget Function() page) => AppTile(
  leading: TileIcon(icon, color: v.accent),
  title: title,
  titleLines: 1,
  note: [
    salesCount(x.i('trips'), 'trip'),
    if ((x.n('bottles_out') ?? 0) > 0) '${hrMoney(x.n('bottles_out'))} bottles',
  ].join(' · '),
  noteLines: 1,
  value: (x.n('km') ?? 0) > 0 ? _km(x.n('km')) : null,
  valueNote: (x.n('fuel') ?? 0) > 0 ? _litres(x.n('fuel')) : null,
  onTap: () => pushHr(page()),
);

Widget _dayTile(HrScope scope, HrView v, J x) => AppTile(
  leading: SalesDayBadge(x.s('date') ?? '', v.accent),
  title: x.s('date') == isoDay(pkToday()) ? 'Today' : salesWeekday(x.s('date') ?? ''),
  titleLines: 1,
  note: [
    salesCount(x.i('trips'), 'trip'),
    if ((x.n('bottles_out') ?? 0) > 0) '${hrMoney(x.n('bottles_out'))} bottles',
  ].join(' · '),
  noteLines: 1,
  value: (x.n('km') ?? 0) > 0 ? _km(x.n('km')) : null,
  onTap: () => pushHr(vehicleDayPage(scope, DateTime.parse(x.s('date')!))),
);

/// Every trip of the month.
Widget vehicleTripsPage(HrScope scope) => HrPage(
  scope: scope,
  report: Report.trips,
  title: 'Trips',
  search: 'Search a vehicle or driver',
  children: (v) => [
    SalesFigure.of(
      v.accent,
      label: 'Trips in ${dayText('${scope.monthKey}-01', 'MMMM')}',
      value: hrMoney(v.summary.n('trips')),
      note: salesCount(v.summary.i('vehicles'), 'vehicle'),
    ),
    ..._totals(v, v.summary),
    const HrSearchPlace(),
    const Heading('Newest first'),
    StockRows(
      [
        for (final t in v.body.l('data'))
          if (v.search.isEmpty ||
              '${t.s('vehicle_name')} ${t.s('driver')}'
                  .toLowerCase()
                  .replaceAll(RegExp(r'\s+'), ' ')
                  .contains(v.search))
            t,
      ],
      (t) => _tripTile(scope, v, t),
      empty: v.search.isEmpty ? 'No trips in this month.' : 'Nothing found.',
      inset: true,
    ),
  ],
  pdf: (v) => (facts: _facts(v.summary), tables: [_tripsTable(v.body.l('data'))], note: _kmNote(v.summary)),
);

/// The trips of one day.
Widget vehicleDayPage(HrScope scope, DateTime day) => HrPage(
  scope: scope,
  report: Report.trips,
  title: 'Trips of a day',
  day: day,
  children: (v) => [
    SalesFigure.of(
      v.accent,
      label: 'Trips',
      value: hrMoney(v.summary.n('trips')),
      note: salesCount(v.summary.i('vehicles'), 'vehicle'),
    ),
    ..._totals(v, v.summary),
    const Heading('Trips'),
    SalesList([for (final t in v.body.l('data')) _tripTile(scope, v, t, day: false)], empty: 'No trips on this day.'),
  ],
  pdf: (v) => (facts: _facts(v.summary), tables: [_tripsTable(v.body.l('data'))], note: _kmNote(v.summary)),
);

/// One vehicle or one driver: the month, its trips, and 12 months.
Widget _groupPage(HrScope scope, String title, Map<String, String> query) {
  final ofVehicle = query.containsKey('vehicle');
  return HrPage(
    scope: scope,
    report: Report.trips,
    query: query,
    title: title,
    children: (v) {
      final months = v.body.l('months');
      return [
        SalesFigure.of(
          v.accent,
          label: 'Trips in ${dayText('${scope.monthKey}-01', 'MMMM')}',
          value: hrMoney(v.summary.n('trips')),
          note: 'On ${salesCount(v.summary.i('days'), 'day')}',
        ),
        ..._totals(v, v.summary),
        const Heading('Trips'),
        StockRows(
          v.body.l('data'),
          (t) => _tripTile(scope, v, t, vehicle: !ofVehicle),
          empty: 'No trips in this month.',
          first: 10,
          inset: true,
        ),
        if (months.isNotEmpty) ...[
          const Heading('Month by month'),
          SalesList(
            [
              for (final m in months)
                AppTile(
                  title: dayText('${m.s('month')}-01', 'MMMM yyyy'),
                  note: [
                    salesCount(m.i('trips'), 'trip'),
                    if ((m.n('fuel') ?? 0) > 0) _litres(m.n('fuel')),
                  ].join(' · '),
                  value: (m.n('km') ?? 0) > 0 ? _km(m.n('km')) : null,
                  onTap: m.s('month') == scope.monthKey
                      ? null
                      : () => scope.month = DateTime.parse('${m.s('month')}-01'),
                ),
            ],
            empty: '',
            inset: false,
          ),
        ],
      ];
    },
    pdf: (v) => (
      facts: _facts(v.summary),
      tables: [
        _tripsTable(v.body.l('data')),
        if (v.body.l('months').isNotEmpty)
          _groupsTable('Month by month', v.body.l('months'), (m) => dayText('${m.s('month')}-01', 'MMMM yyyy')),
      ],
      note: _kmNote(v.summary),
    ),
  );
}

/// One trip and the clients it went to.
Widget vehicleTripPage(HrScope scope, String id) => HrPage(
  scope: scope,
  report: Report.trip,
  query: {'id': id},
  title: 'Trip',
  byMonth: false,
  bySite: false,
  children: (v) {
    final t = v.body.j('data'), clients = v.body.l('clients');
    Widget row(IconData icon, String title, String value, [String? note]) => AppTile(
      leading: TileIcon(icon, color: v.accent),
      title: title,
      note: note ?? '',
      value: value,
    );
    return [
      SalesFigure.of(
        v.accent,
        label: [dayText(t.s('date'), 'EEE, d MMM yyyy'), if (t.has('shift')) t.s('shift')!].join(' · '),
        value: plainName(t.s('vehicle_name')),
        note: [
          if (t.has('driver')) hrName(t.s('driver')),
          scope.nameOf(t.s('site') ?? '', t.s('site_name')),
          if (t.b('open')) 'not closed',
        ].join(' · '),
      ),
      SalesList([
        if (t.has('km'))
          row(
            CupertinoIcons.location_fill,
            'Kilometres',
            _km(t.n('km')),
            t.has('start_km') && t.has('end_km')
                ? 'From ${hrMoney(t.n('start_km'))} to ${hrMoney(t.n('end_km'))}'
                : null,
          )
        else if (t.has('start_km'))
          row(CupertinoIcons.location_fill, 'Meter at the start', _km(t.n('start_km'))),
        if ((t.n('fuel') ?? 0) > 0) row(CupertinoIcons.drop_fill, 'Fuel', _litres(t.n('fuel'))),
        if ((t.n('toll') ?? 0) > 0) row(CupertinoIcons.money_dollar_circle_fill, 'Toll', hrPkr(t.n('toll'))),
        if (t.has('bottles_out')) row(CupertinoIcons.cube_box_fill, '19L bottles out', hrMoney(t.n('bottles_out'))),
        if (t.has('bottles_back'))
          row(CupertinoIcons.arrow_uturn_left, '19L bottles back', hrMoney(t.n('bottles_back'))),
      ], empty: 'Nothing more was written for this trip.'),
      if (t.has('note')) SalesBlock(RemarkBox(plainName(t.s('note')))),
      if (clients.isNotEmpty) ...[
        const Heading('Went to'),
        SalesList([
          for (final c in clients)
            AppTile(
              leading: TileIcon(CupertinoIcons.person_fill, color: v.accent),
              title: plainName(c.s('client')),
              note: [if (c.has('item')) plainName(c.s('item')), if (c.has('note')) plainName(c.s('note'))].join(' · '),
              value: c.has('out') ? hrMoney(c.n('out')) : null,
              valueNote: c.has('back') ? '${hrMoney(c.n('back'))} back' : null,
            ),
        ], empty: ''),
      ],
    ];
  },
);
