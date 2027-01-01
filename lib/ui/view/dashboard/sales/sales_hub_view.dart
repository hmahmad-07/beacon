import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/extensions/routes.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/project_model.dart';
import '../../../../core/utils/json_x.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/charts.dart';
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart';
import 'sales_client_detail_view.dart';
import 'sales_clients_view.dart';
import 'sales_dashboard_view.dart';
import 'sales_frame.dart';
import 'sales_reports.dart';
import 'sales_salespersons_view.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// First page of Sales for one business: how much was sold, day by day and in
/// 12 months, what and to whom; below it, where to look further.
class SalesHubView extends StatelessWidget {
  const SalesHubView({
    super.key,
    required this.business,
    this.controller,
    this.top = const [],
  });

  final AppProject business;

  /// One that is loaded already, by the page this one is part of.
  final SalesController? controller;

  /// Under the period, e.g. the choice of the business.
  final List<Widget> top;

  static SalesBusiness salesBusinessFor(AppProject project) =>
      project.id == AppProject.corporateCanteen.id
      ? SalesBusiness.cc
      : SalesBusiness.paani;

  static Future<void> load(SalesController c) =>
      Future.wait([c.loadDashboard(), c.loadActivity()]);

  @override
  Widget build(BuildContext context) {
    final b = salesBusinessFor(business);
    final accent = salesAccentFor(b);
    final period = context.read<SalesPeriodController>();
    return SiteScope.wrap(
      accent: accent,
      child: _Provided(
        controller: controller,
        create: () =>
            SalesController(business: b, initialFilters: period.filters)
              ..bindPeriod(period, load)
              ..loadDashboard()
              ..loadActivity(),
        child: Consumer<SalesController>(
          builder: (context, c, _) {
            final d = c.dashboard, a = c.activity;
            return SalesPageBody(
              loading: c.dashboardLoading || c.activityLoading,
              ready: d != null && a != null,
              error: c.dashboardError ?? c.activityError,
              onRefresh: () => load(c),
              filters: c.filters,
              onPeriod: period.setPeriod,
              top: top,
              children: () => [
                SalesFigure(
                  business: b,
                  label: 'Net sales',
                  value: salesPkr(d!.kpis.salesAmount),
                  note:
                      '${salesCount(d.kpis.orderCount, 'bill')} · ${salesCount(a!.clientCount, 'client')}',
                  comparison: d.comparison,
                ),
                SalesUntypedNote(d.kpis),
                SalesBoxes(b, [
                  (
                    CupertinoIcons.calendar,
                    'Average a day',
                    salesMoney(a.averagePerDay),
                  ),
                  (
                    CupertinoIcons.arrow_uturn_left,
                    'Returns',
                    salesMoney(d.kpis.returnAmount.abs()),
                  ),
                ]),
                if (a.days.length > 1) ...[
                  const Heading('Day by day'),
                  SalesChartCard.of(accent, [
                    for (final day in a.days.reversed)
                      SalesBar(
                        label: dayText(day.date, 'd'),
                        value: day.totals.salesAmount,
                        full: dayText(day.date, 'EEEE, d MMMM'),
                        note:
                            '${salesCount(day.totals.orderCount, 'bill')} · ${salesCount(day.clientCount, 'client')}',
                        highlight: day.date == isoDay(pkToday()),
                      ),
                  ]),
                ],
                Heading(
                  'Last 12 months',
                  onMore: () => pushInSite(
                    accent,
                    SalesDashboardScreen(business: b, filters: c.filters),
                  ),
                ),
                SalesChartCard.of(accent, [
                  for (final m in d.monthlyTrend)
                    SalesBar(
                      label: salesMonthKeyLabel(m.label),
                      value: m.salesAmount,
                      full: salesMonthKeyFull(m.label),
                      highlight:
                          m.label == isoMonth(salesPeriodDays(c.filters).$2),
                    ),
                ]),
                if (d.kpis.salesAmount > 0 && d.topSkus.length > 1) ...[
                  Heading(
                    'What was sold',
                    onMore: () => pushInSite(accent, salesProductsPage(b)),
                  ),
                  ParcCard(
                    child: RingChart(
                      center: salesCount(d.kpis.orderCount, 'bill'),
                      note: 'in this period',
                      parts: ringParts(
                        [for (final x in d.topSkus) (x.name, x.salesAmount)],
                        salesMoney,
                        total: d.kpis.salesAmount,
                      ),
                    ),
                  ),
                ],
                if (d.topClients.isNotEmpty) ...[
                  Heading(
                    'Best clients',
                    onMore: () => pushInSite(
                      accent,
                      SalesClientsScreen(business: b, filters: c.filters),
                    ),
                  ),
                  SalesList([
                    for (final (i, x) in d.topClients.take(5).indexed)
                      SalesShareTile(
                        business: b,
                        place: i + 1,
                        name: x.name,
                        amount: x.salesAmount,
                        share: d.kpis.salesAmount <= 0
                            ? 0
                            : x.salesAmount / d.kpis.salesAmount,
                        shareText: d.kpis.salesAmount <= 0
                            ? null
                            : '${(100 * x.salesAmount / d.kpis.salesAmount).toStringAsFixed(1)}%',
                        onTap: () => pushInSite(
                          accent,
                          SalesClientDetailScreen(
                            business: b,
                            filters: c.filters,
                            clientId: x.id,
                            clientName: x.name,
                            subtitle: b.label,
                          ),
                        ),
                      ),
                  ], empty: ''),
                ],
                Heading(
                  'Daily sales',
                  onMore: () => pushInSite(
                    accent,
                    SalesActivityScreen(business: b, filters: c.filters),
                  ),
                ),
                SalesDaysCard(
                  business: b,
                  filters: c.filters,
                  days: a.days,
                  most: 3,
                ),
                const Heading('Sales'),
                SalesBlock(
                  MenuGrid(accent: accent, [
                    MenuTile(
                      CupertinoIcons.calendar,
                      'Daily sales',
                      'Every day and its bills',
                      () =>
                          SalesActivityScreen(business: b, filters: c.filters),
                    ),
                    MenuTile(
                      CupertinoIcons.chart_bar_fill,
                      'Trends',
                      'Month against month',
                      () =>
                          SalesDashboardScreen(business: b, filters: c.filters),
                    ),
                    MenuTile(
                      CupertinoIcons.cube_box_fill,
                      'Products',
                      'What was sold',
                      () => salesProductsPage(b),
                    ),
                    MenuTile(
                      CupertinoIcons.person_3_fill,
                      'Clients',
                      'Who bought',
                      () => SalesClientsScreen(business: b, filters: c.filters),
                    ),
                    MenuTile(
                      CupertinoIcons.building_2_fill,
                      'Outlets',
                      'Where it was sold',
                      () => SalesOutletsScreen(business: b, filters: c.filters),
                    ),
                    MenuTile(
                      CupertinoIcons.person_crop_rectangle_fill,
                      'Billing staff',
                      'Who made the bills',
                      () => SalesSalespersonsScreen(
                        business: b,
                        filters: c.filters,
                      ),
                    ),
                  ]),
                ),
                if (_money(b, a.sections) case final tiles
                    when tiles.isNotEmpty) ...[
                  const Heading('Money and orders'),
                  SalesList(tiles, empty: ''),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  /// Only what the ERP is used for in this business: no page that is empty.
  static List<Widget> _money(SalesBusiness b, Set<String> sections) {
    final accent = salesAccentFor(b);
    Widget row(
      IconData icon,
      String title,
      String note,
      Widget Function(SalesBusiness) page,
    ) => AppTile(
      leading: TileIcon(icon, color: accent),
      title: title,
      note: note,
      onTap: () => AppRoutes.push(page(b)),
    );
    return [
      if (sections.contains('balances'))
        row(
          CupertinoIcons.money_dollar_circle_fill,
          'Client balances',
          'Who still has to pay, and how much',
          salesBalancesPage,
        ),
      if (sections.contains('rates'))
        row(
          CupertinoIcons.tag_fill,
          'Client rates',
          'The rate of each client, and what changed',
          salesRatesPage,
        ),
      if (sections.contains('invoices'))
        row(
          CupertinoIcons.doc_text_fill,
          'Invoices',
          'Invoices sent to clients',
          salesInvoicesPage,
        ),
      if (sections.contains('orders'))
        row(
          CupertinoIcons.cart_fill,
          'Sale orders',
          'Ordered, delivered and still open',
          salesOrdersPage,
        ),
    ];
  }
}

/// A controller of another page, or one of its own.
class _Provided extends StatelessWidget {
  const _Provided({
    required this.controller,
    required this.create,
    required this.child,
  });

  final SalesController? controller;
  final SalesController Function() create;
  final Widget child;

  @override
  Widget build(BuildContext context) => switch (controller) {
    final c? => ChangeNotifierProvider.value(value: c, child: child),
    null => ChangeNotifierProvider(create: (_) => create(), child: child),
  };
}
