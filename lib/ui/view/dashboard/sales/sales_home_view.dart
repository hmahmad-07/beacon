import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/project_model.dart';
import '../../../../core/resources/app_colors.dart';
import '../../../../core/utils/json_x.dart';
import '../../../components/custom_appbar.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart' show SalesDayBadge;
import 'sales_frame.dart';
import 'sales_hub_view.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// The colour of Sales for all businesses together.
const salesBlue = Color(0xFF1D4ED8);

/// Sales, opened from Home: all businesses together, or one of them, chosen
/// on the page as in the other modules.
class SalesHomeView extends StatefulWidget {
  const SalesHomeView({super.key});

  @override
  State<SalesHomeView> createState() => _SalesHomeViewState();
}

class _SalesHomeViewState extends State<SalesHomeView> {
  static final _projects = [AppProject.corporateCanteen, AppProject.paani];

  /// Both are loaded at once, so a change of business shows at once.
  late final Map<SalesBusiness, SalesController> _all;
  AppProject? _one;

  @override
  void initState() {
    super.initState();
    final period = context.read<SalesPeriodController>();
    _all = {
      for (final p in _projects)
        SalesHubView.salesBusinessFor(p): SalesController(
          business: SalesHubView.salesBusinessFor(p),
          initialFilters: period.filters,
        )..bindPeriod(period, SalesHubView.load),
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() => Future.wait(_all.values.map(SalesHubView.load));

  @override
  void dispose() {
    for (final c in _all.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _chips() => SizedBox(
    height: 12.82.r,
    child: ListView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      children: [
        ParcChip(
          'All',
          on: _one == null,
          onTap: () => setState(() => _one = null),
        ),
        for (final p in _projects)
          ParcChip(
            p.shortName,
            logo: siteAssetForShop(p.id),
            on: _one?.id == p.id,
            onTap: () => setState(() => _one = p),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final one = _one;
    return Scaffold(
      backgroundColor: AppColor.transparent,
      appBar: const CustomAppBar(title: 'Sales'),
      body: one != null
          ? SalesHubView(
              key: ValueKey(one.id),
              business: one,
              controller: _all[SalesHubView.salesBusinessFor(one)],
              top: [_chips()],
            )
          : ListenableBuilder(
              listenable: Listenable.merge(_all.values),
              builder: (context, _) => _together(context),
            ),
    );
  }

  Widget _together(BuildContext context) {
    final period = context.read<SalesPeriodController>();
    final all = _all.values;
    return SiteScope.wrap(
      accent: salesBlue,
      child: SalesPageBody(
        loading: all.any((c) => c.dashboardLoading || c.activityLoading),
        ready: all.every((c) => c.dashboard != null && c.activity != null),
        error: [
          for (final c in all) c.dashboardError ?? c.activityError,
        ].nonNulls.firstOrNull,
        onRefresh: _load,
        filters: period.filters,
        onPeriod: period.setPeriod,
        top: [_chips()],
        children: _children,
      ),
    );
  }

  List<Widget> _children() {
    double sum(double Function(SalesController c) of) =>
        _all.values.fold(0, (s, c) => s + of(c));
    final sales = sum((c) => c.dashboard!.kpis.salesAmount);
    final bills = _all.values.fold(
      0,
      (s, c) => s + c.dashboard!.kpis.orderCount,
    );
    // Sales of each day, newest first: the day's total and each business's.
    final days = <String, Map<SalesBusiness, double>>{};
    for (final MapEntry(key: b, value: c) in _all.entries) {
      for (final d in c.activity!.days) {
        (days[d.date] ??= {})[b] = d.totals.salesAmount;
      }
    }
    final dates = days.keys.toList()..sort((a, b) => b.compareTo(a));
    double ofDay(String date) => days[date]!.values.fold(0, (s, v) => s + v);
    final sold = dates.where((d) => ofDay(d) != 0).length;
    final today = isoDay(pkToday());
    final ranked = [..._projects]
      ..sort((a, b) => _salesOf(b).compareTo(_salesOf(a)));
    return [
      SalesFigure.of(
        salesBlue,
        label: 'Net sales',
        value: salesPkr(sales),
        note: '${salesCount(bills, 'bill')} · Corporate Canteen and Paani',
        comparison: _comparison(),
      ),
      SalesBoxes.of(salesBlue, [
        (
          CupertinoIcons.calendar,
          'Average a day',
          salesMoney(sold == 0 ? 0 : sales / sold),
        ),
        (
          CupertinoIcons.arrow_uturn_left,
          'Returns',
          salesMoney(sum((c) => c.dashboard!.kpis.returnAmount.abs())),
        ),
      ]),
      const Heading('Businesses'),
      SalesList([
        for (final (i, p) in ranked.indexed)
          SalesShareTile.of(
            salesAccentFor(SalesHubView.salesBusinessFor(p)),
            place: i + 1,
            name: p.shortName,
            note: salesCount(
              _all[SalesHubView.salesBusinessFor(p)]!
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
            onTap: () => setState(() => _one = p),
          ),
      ], empty: ''),
      if (dates.length > 1) ...[
        const Heading('Day by day'),
        SalesChartCard.of(salesBlue, [
          for (final d in dates.reversed)
            SalesBar(
              label: salesDayKeyLabel(d),
              value: ofDay(d),
              highlight: d == today,
            ),
        ]),
      ],
      const Heading('Every day'),
      SalesList([
        for (final d in dates)
          AppTile(
            leading: SalesDayBadge(d, salesBlue),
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

  double _salesOf(AppProject p) =>
      _all[SalesHubView.salesBusinessFor(p)]!.dashboard!.kpis.salesAmount;

  /// Both together against the same days before.
  SalesComparison _comparison() {
    final each = [for (final c in _all.values) c.dashboard!.comparison];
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
