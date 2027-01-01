import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_home_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/project_model.dart';
import '../../../../core/resources/resources.dart';
import '../../../../core/utils/json_x.dart';
import '../../../components/custom_appbar.dart';
import '../../../components/site_design.dart';
import '../../../parc/charts.dart';
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart' show SalesDayBadge;
import 'sales_frame.dart';
import 'sales_hub_view.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// Sales, opened from Home: all businesses together, or one of them, chosen
/// on the page as in the other modules.
class SalesHomeView extends StatefulWidget {
  const SalesHomeView({super.key});

  @override
  State<SalesHomeView> createState() => _SalesHomeViewState();
}

class _SalesHomeViewState extends State<SalesHomeView> {
  late final _sales = SalesHomeController(
    context.read<SalesPeriodController>(),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sales.load();
    });
  }

  @override
  void dispose() {
    _sales.dispose();
    super.dispose();
  }

  Widget _chips() => SizedBox(
    height: 12.82.r,
    child: ListView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      children: [
        ParcChip('All', on: _sales.one == null, onTap: () => _sales.one = null),
        for (final p in SalesHomeController.projects)
          ParcChip(
            p.shortName,
            logo: siteAssetForShop(p.id),
            on: _sales.one?.id == p.id,
            onTap: () => _sales.one = p,
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _sales,
    builder: (context, _) => _page(context),
  );

  Widget _page(BuildContext context) {
    final one = _sales.one;
    return Scaffold(
      backgroundColor: AppColor.transparent,
      appBar: const CustomAppBar(title: 'Sales'),
      body: one != null
          ? SalesHubView(
              key: ValueKey(one.id),
              business: one,
              controller: _sales.all[SalesHomeController.businessOf(one)],
              top: [_chips()],
            )
          : _together(context),
    );
  }

  Widget _together(BuildContext context) {
    final period = context.read<SalesPeriodController>();
    return SiteScope.wrap(
      accent: AppColor.sales,
      child: SalesPageBody(
        loading: _sales.loading,
        ready: _sales.ready,
        error: _sales.error,
        onRefresh: _sales.load,
        filters: period.filters,
        onPeriod: period.setPeriod,
        top: [_chips()],
        children: _children,
      ),
    );
  }

  List<Widget> _children() {
    final sales = _sales.sum((c) => c.dashboard!.kpis.salesAmount);
    final bills = _sales.each.fold(
      0,
      (s, c) => s + c.dashboard!.kpis.orderCount,
    );
    // Sales of each day, newest first: the day's total and each business's.
    final days = <String, Map<SalesBusiness, double>>{};
    for (final MapEntry(key: b, value: c) in _sales.all.entries) {
      for (final d in c.activity!.days) {
        (days[d.date] ??= {})[b] = d.totals.salesAmount;
      }
    }
    final dates = days.keys.toList()..sort((a, b) => b.compareTo(a));
    double ofDay(String date) => days[date]!.values.fold(0, (s, v) => s + v);
    final sold = dates.where((d) => ofDay(d) != 0).length;
    final today = isoDay(pkToday());
    final ranked = [...SalesHomeController.projects]
      ..sort((a, b) => _salesOf(b).compareTo(_salesOf(a)));
    return [
      SalesFigure.of(
        AppColor.sales,
        label: 'Net sales',
        value: salesPkr(sales),
        note: '${salesCount(bills, 'bill')} · Corporate Canteen and Paani',
        comparison: _comparison(),
      ),
      SalesBoxes.of(AppColor.sales, [
        (
          CupertinoIcons.calendar,
          'Average a day',
          salesMoney(sold == 0 ? 0 : sales / sold),
        ),
        (
          CupertinoIcons.arrow_uturn_left,
          'Returns',
          salesMoney(_sales.sum((c) => c.dashboard!.kpis.returnAmount.abs())),
        ),
      ]),
      if (sales > 0) ...[
        const Heading('Who sold it'),
        ParcCard(
          child: RingChart(
            center: salesMoney(bills.toDouble()),
            note: bills == 1 ? 'bill' : 'bills',
            parts: [
              for (final p in ranked)
                if (_salesOf(p) > 0)
                  (
                    name: p.shortName,
                    value: _salesOf(p),
                    text: salesMoney(_salesOf(p)),
                    color: _colorOf(p),
                  ),
            ],
          ),
        ),
      ],
      const Heading('Last 12 months'),
      ParcCard(
        child: BarChart(
          color: _colorOf(SalesHomeController.projects[0]),
          secondColor: _colorOf(SalesHomeController.projects[1]),
          names: (
            SalesHomeController.projects[0].shortName,
            SalesHomeController.projects[1].shortName,
          ),
          text: salesMoney,
          bars: _months(),
        ),
      ),
      const Heading('Businesses'),
      SalesList([
        for (final (i, p) in ranked.indexed)
          SalesShareTile.of(
            salesAccentFor(SalesHomeController.businessOf(p)),
            place: i + 1,
            name: p.shortName,
            note: salesCount(
              _sales
                  .all[SalesHomeController.businessOf(p)]!
                  .dashboard!
                  .kpis
                  .orderCount,
              'bill',
            ),
            amount: _salesOf(p),
            share: sales <= 0 ? 0 : _salesOf(p) / sales,
            shareText: sales <= 0
                ? null
                : '${(100 * _salesOf(p) / sales).toStringAsFixed(1)}%',
            onTap: () => _sales.one = p,
          ),
      ], empty: ''),
      if (dates.length > 1) ...[
        const Heading('Day by day'),
        SalesChartCard.of(AppColor.sales, [
          for (final d in dates.reversed)
            SalesBar(
              label: dayText(d, 'd'),
              full: dayText(d, 'EEEE, d MMMM'),
              value: ofDay(d),
              highlight: d == today,
            ),
        ]),
      ],
      const Heading('Every day'),
      SalesList([
        for (final d in dates)
          AppTile(
            leading: SalesDayBadge(d, AppColor.sales),
            title: d == today ? 'Today' : salesWeekday(d),
            titleLines: 1,
            note:
                'CC ${salesMoney(days[d]![SalesBusiness.cc] ?? 0)} · '
                'Paani ${salesMoney(days[d]![SalesBusiness.paani] ?? 0)}',
            value: salesMoney(ofDay(d)),
          ),
      ], empty: 'No bills in this period.'),
    ];
  }

  static Color _colorOf(AppProject p) =>
      salesAccentFor(SalesHomeController.businessOf(p));

  /// Each month of both businesses, side by side.
  List<ChartBar> _months() {
    final each = [
      for (final p in SalesHomeController.projects)
        {
          for (final m
              in _sales
                  .all[SalesHomeController.businessOf(p)]!
                  .dashboard!
                  .monthlyTrend)
            m.label: m.salesAmount,
        },
    ];
    final period = context.read<SalesPeriodController>().filters;
    final shown = isoMonth(salesPeriodDays(period).$2);
    final months = {...each[0].keys, ...each[1].keys}.toList()..sort();
    return [
      for (final m in months)
        ChartBar(
          salesMonthKeyLabel(m),
          each[0][m] ?? 0,
          second: each[1][m] ?? 0,
          full: salesMonthKeyFull(m),
          note: 'Together ${salesMoney((each[0][m] ?? 0) + (each[1][m] ?? 0))}',
          highlight: m == shown,
        ),
    ];
  }

  double _salesOf(AppProject p) => _sales
      .all[SalesHomeController.businessOf(p)]!
      .dashboard!
      .kpis
      .salesAmount;

  /// Both together against the same days before.
  SalesComparison _comparison() {
    final each = [for (final c in _sales.each) c.dashboard!.comparison];
    final now = each.fold<double>(0, (s, c) => s + c.currentSalesAmount);
    final before = each.fold<double>(0, (s, c) => s + c.previousSalesAmount);
    return SalesComparison(
      currentSalesAmount: now,
      previousSalesAmount: before,
      growthAmount: now - before,
      growthPercent: before == 0 ? null : 100 * (now - before) / before,
      previousFrom: each.first.previousFrom,
      previousTo: each.first.previousTo,
    );
  }
}
