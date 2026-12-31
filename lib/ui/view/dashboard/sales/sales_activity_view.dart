import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_activity.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/Sales/sales_models.dart';
import '../../../../core/utils/json_x.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/theme.dart';
import '../../../parc/widgets.dart';
import 'sales_client_detail_view.dart';
import 'sales_frame.dart';
import 'sales_reports.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// Bills asked for at once on a day's page.
const _billsPerPage = 50;

/// Every day of a month (or another period) with its sales. A tap opens the
/// day's bills.
class SalesActivityScreen extends StatelessWidget {
  const SalesActivityScreen({
    super.key,
    required this.business,
    required this.filters,
    this.title,
  });

  final SalesBusiness business;
  final SalesFilters filters;

  /// The outlet or person the filters are for.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final period = context.read<SalesPeriodController>();
    return ChangeNotifierProvider(
      create: (_) =>
          SalesController(business: business, initialFilters: filters)
            ..bindPeriod(period, (c) => c.loadActivity())
            ..loadActivity(),
      child: Consumer<SalesController>(
        builder: (context, c, _) {
          final a = c.activity;
          return SalesFrame(
            title: title ?? 'Daily sales',
            business: business,
            loading: c.activityLoading,
            ready: a != null,
            error: c.activityError,
            onRefresh: c.loadActivity,
            filters: c.filters,
            onPeriod: period.setPeriod,
            actions: [
              salesPdfButton(
                'Sales report',
                '${title ?? salesTitle(business)} ${salesPeriodLabel(c.filters)}',
                () => salesReportPdf(business, c.filters, of: title),
              ),
            ],
            children: () {
              final best = a!.days.fold<SalesDay?>(
                null,
                (m, d) =>
                    m == null || d.totals.salesAmount > m.totals.salesAmount
                    ? d
                    : m,
              );
              return [
                _figure(business, a),
                SalesUntypedNote(a.totals),
                SalesBoxes(business, [
                  (
                    CupertinoIcons.calendar,
                    'Average a day',
                    salesMoney(a.averagePerDay),
                  ),
                  (
                    CupertinoIcons.star_fill,
                    best == null
                        ? 'Best day'
                        : 'Best day, ${salesDayKeyShort(best.date)}',
                    salesMoney(best?.totals.salesAmount ?? 0),
                  ),
                ]),
                if (a.days.length > 1) ...[
                  const Heading('The days side by side'),
                  SalesChartCard(business, [
                    for (final d in a.days.reversed)
                      SalesBar(
                        label: salesDayKeyLabel(d.date),
                        value: d.totals.salesAmount,
                        highlight: d == best,
                      ),
                  ]),
                ],
                const Heading('Every day'),
                SalesDaysCard(
                  business: business,
                  filters: c.filters,
                  days: a.days,
                ),
              ];
            },
          );
        },
      ),
    );
  }
}

/// Where the sales were made: each outlet with its share. A tap opens the
/// outlet's own days.
class SalesOutletsScreen extends StatelessWidget {
  const SalesOutletsScreen({
    super.key,
    required this.business,
    required this.filters,
  });

  final SalesBusiness business;
  final SalesFilters filters;

  @override
  Widget build(BuildContext context) {
    final period = context.read<SalesPeriodController>();
    return ChangeNotifierProvider(
      create: (_) =>
          SalesController(business: business, initialFilters: filters)
            ..bindPeriod(period, (c) => c.loadActivity())
            ..loadActivity(),
      child: Consumer<SalesController>(
        builder: (context, c, _) {
          final a = c.activity;
          final total = a?.totals.salesAmount ?? 0;
          return SalesFrame(
            title: 'Outlets',
            business: business,
            loading: c.activityLoading,
            ready: a != null,
            error: c.activityError,
            onRefresh: c.loadActivity,
            filters: c.filters,
            onPeriod: period.setPeriod,
            actions: [
              salesPdfButton(
                'Sales report',
                '${salesTitle(business)} ${salesPeriodLabel(c.filters)}',
                () => salesReportPdf(business, c.filters),
              ),
            ],
            children: () => [
              _figure(business, a!),
              const Heading('Where it was sold'),
              SalesList([
                for (final (i, o) in a.outlets.indexed)
                  SalesShareTile(
                    business: business,
                    place: i + 1,
                    name: o.name,
                    note:
                        '${salesCount(o.orderCount, 'bill')} · ${salesCount(o.clientCount, 'client')}',
                    amount: o.amount,
                    share: total <= 0 ? 0 : o.amount / total,
                    shareText: total <= 0
                        ? null
                        : '${(100 * o.amount / total).toStringAsFixed(1)}%',
                    onTap: () => pushInSite(
                      salesAccentFor(business),
                      SalesActivityScreen(
                        business: business,
                        filters: c.filters.copyWith(shopId: o.id),
                        title: o.name,
                      ),
                    ),
                  ),
              ], empty: 'No sales in this period.'),
            ],
          );
        },
      ),
    );
  }
}

/// The bills of one day, each with its client, time and products. The day is
/// this page's own and does not change the period of the other Sales pages.
/// With [billNo] it is only that bill, open; a notification comes here.
class SalesDayScreen extends StatelessWidget {
  const SalesDayScreen({
    super.key,
    required this.business,
    required this.day,
    this.shopId,
    this.salespersonId,
    this.clientId,
    this.billNo,
  });

  final SalesBusiness business;
  final DateTime day;

  /// Only this outlet's, this person's or this client's bills.
  final String? shopId;
  final String? salespersonId;
  final String? clientId;
  final String? billNo;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => SalesController(
      business: business,
      initialFilters: SalesFilters(
        date: day,
        shopId: shopId,
        salespersonId: salespersonId,
        clientId: clientId,
        billNo: billNo,
      ),
    )..loadActivity(perPage: _billsPerPage),
    child: Consumer<SalesController>(
      builder: (context, c, _) {
        final a = c.activity;
        final one = billNo != null;
        void wholeDay() => pushInSite(
          salesAccentFor(business),
          SalesDayScreen(business: business, day: day),
        );
        return SalesFrame(
          title: one ? 'Bill $billNo' : salesDayTitle(c.filters.date ?? day),
          business: business,
          loading: c.activityLoading,
          ready: a != null,
          error: c.activityError,
          onRefresh: () => c.loadActivity(perPage: _billsPerPage),
          filters: one ? null : c.filters,
          onPeriod: (next) {
            c.setFilters(c.filters.withPeriodFrom(next));
            c.loadActivity(perPage: _billsPerPage);
          },
          dayOnly: true,
          actions: [
            salesPdfButton(
              one ? 'Bill $billNo' : 'Bills of the day',
              '${salesTitle(business)} bills ${salesPeriodLabel(c.filters)}',
              () => salesBillsPdf(business, c.filters),
            ),
          ],
          children: () => [
            if (!one) ...[
              _figure(business, a!),
              SalesUntypedNote(a.totals),
              Heading(salesCount(a.meta.total, 'bill')),
            ],
            if (a!.bills.isEmpty)
              SalesList(
                const [],
                empty: one
                    ? 'This bill is no longer in the ERP.'
                    : 'No bills on this day.',
              ),
            for (final b in a.bills) _BillCard(b, business, open: one),
            if (one)
              SalesList([
                AppTile(
                  leading: SalesDayBadge(isoDay(day), salesAccentFor(business)),
                  title: 'All bills of this day',
                  onTap: wholeDay,
                ),
              ], empty: ''),
            SalesPaginationBar(
              meta: a.meta,
              onPage: (page) =>
                  c.loadActivity(page: page, perPage: _billsPerPage),
            ),
          ],
        );
      },
    ),
  );
}

Widget _figure(SalesBusiness business, SalesActivity a) => SalesFigure(
  business: business,
  label: 'Net sales',
  value: salesPkr(a.totals.salesAmount),
  note:
      '${salesCount(a.totals.orderCount, 'bill')} · ${salesCount(a.clientCount, 'client')}',
);

/// Says it when something is left out of the net sales because its type in the
/// ERP is neither a sale nor a return, so that it is not missed.
class SalesUntypedNote extends StatelessWidget {
  const SalesUntypedNote(this.totals, {super.key});

  final SalesTotals totals;

  @override
  Widget build(BuildContext context) => totals.unclassifiedAmount == 0
      ? const SizedBox.shrink()
      : Padding(
          padding: EdgeInsets.only(bottom: 1.78.h),
          child: RemarkBox(
            '${salesPkr(totals.unclassifiedAmount)} is on bills that are not marked as sales in the ERP. '
            'It is not counted in the net sales.',
          ),
        );
}

/// Days as tiles, newest first. While the period is still running, today is
/// always the first one, also without a bill.
class SalesDaysCard extends StatelessWidget {
  const SalesDaysCard({
    super.key,
    required this.business,
    required this.filters,
    required this.days,
    this.most,
  });

  final SalesBusiness business;
  final SalesFilters filters;
  final List<SalesDay> days;
  final int? most;

  @override
  Widget build(BuildContext context) {
    final accent = salesAccentFor(business);
    final today = isoDay(pkToday());
    final (from, to) = salesPeriodDays(filters);
    final running = !pkToday().isBefore(from) && !pkToday().isAfter(to);
    final all = [
      if (running && days.every((d) => d.date != today))
        SalesDay(date: today, totals: const SalesTotals(), clientCount: 0),
      ...days,
    ];
    return ParcCard(
      padding: EdgeInsets.symmetric(horizontal: 4.17.w, vertical: .59.h),
      child: all.isEmpty
          ? const SalesEmptyState(message: 'No bills in this period.')
          : TileGroup([
              for (final d in all.take(most ?? all.length))
                AppTile(
                  leading: SalesDayBadge(d.date, accent),
                  title: d.date == today ? 'Today' : salesWeekday(d.date),
                  titleLines: 1,
                  note: d.totals.orderCount == 0
                      ? (d.totals.unclassifiedAmount == 0
                            ? (d.date == today ? 'No sales yet' : 'No sales')
                            : 'Bills not marked as sales')
                      : '${salesCount(d.totals.orderCount, 'bill')} · ${salesCount(d.clientCount, 'client')}',
                  value: salesMoney(d.totals.salesAmount),
                  onTap: () => pushInSite(
                    accent,
                    SalesDayScreen(
                      business: business,
                      day: DateTime.parse(d.date),
                      shopId: filters.shopId,
                      salespersonId: filters.salespersonId,
                    ),
                  ),
                ),
            ]),
    );
  }
}

/// "31 / DEC" on a soft square, in the place of an icon.
class SalesDayBadge extends StatelessWidget {
  const SalesDayBadge(this.date, this.accent, {super.key});

  final String date;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    width: 11.2.r,
    height: 11.2.r,
    padding: EdgeInsets.all(1.28.r),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(3.58.r),
    ),
    child: FittedBox(
      child: Column(
        children: [
          Text(
            salesDayKeyLabel(date),
            style: P.title.copyWith(
              fontSize: 4.2.sp,
              height: 1.1,
              color: accent,
            ),
          ),
          Text(
            salesMonthKeyLabel(date.substring(0, 7)).toUpperCase(),
            style: P.small.copyWith(
              fontSize: 2.4.sp,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    ),
  );
}

class _BillCard extends StatelessWidget {
  const _BillCard(this.bill, this.business, {this.open = false});

  final SalesBill bill;
  final SalesBusiness business;

  /// Whether its products show at once.
  final bool open;

  @override
  Widget build(BuildContext context) {
    final accent = salesAccentFor(business);
    final (icon, label, tone) = switch (bill.type) {
      'SALE' => (CupertinoIcons.doc_text_fill, 'Sale', 'ok'),
      'RETURN' => (CupertinoIcons.arrow_uturn_left, 'Return', 'bad'),
      'SECURITY' => (CupertinoIcons.lock_fill, 'Security deposit', 'info'),
      _ => (
        CupertinoIcons.doc_on_clipboard_fill,
        bill.erpType == null ? 'No type in the ERP' : 'Not a sale',
        'warn',
      ),
    };
    final time = salesClock(bill.time);
    final id = bill.clientId;
    return ParcCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTile(
            leading: TileIcon(
              icon,
              color: bill.type == 'SALE' ? accent : null,
              tone: tone,
            ),
            title: bill.clientName,
            note: [
              'Bill ${bill.billNo}',
              if (bill.createdBy != null) 'by ${bill.createdBy}',
            ].join(' · '),
            noteLines: 1,
            value: salesMoney(bill.amount),
            valueNote: '${salesQty(bill.quantity)} pieces',
            onTap: id == null
                ? null
                : () => pushInSite(
                    accent,
                    SalesClientDetailScreen(
                      business: business,
                      filters: context.read<SalesPeriodController>().filters,
                      clientId: id,
                      clientName: bill.clientName,
                      subtitle: business.label,
                    ),
                  ),
          ),
          SizedBox(height: .59.h),
          ChipWrap([
            InfoChip(icon, label, tone: tone),
            if (time != null) InfoChip(CupertinoIcons.clock, time),
            if (bill.shopName != null)
              InfoChip(CupertinoIcons.building_2_fill, bill.shopName!),
            if (bill.clientType != null)
              InfoChip(
                CupertinoIcons.person_2_fill,
                bill.clientType == 'INTERNAL' ? 'Internal' : 'External',
              ),
            if (!bill.counted)
              const InfoChip(CupertinoIcons.minus_circle, 'Not in net sales'),
          ]),
          SizedBox(height: 1.18.h),
          FoldTile(
            open: open,
            icon: CupertinoIcons.cube_box,
            title: bill.items.length == 1
                ? '1 product'
                : '${bill.items.length} products',
            child: TileGroup(inset: false, [
              for (final i in bill.items)
                AppTile(
                  title: i.name,
                  note:
                      '${salesQty(i.quantity)} × ${salesRateFormat.format(i.rate)}',
                  value: salesMoney(i.amount),
                ),
            ]),
          ),
        ],
      ),
    );
  }
}
