import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/extensions/routes.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/project_model.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart';
import 'sales_clients_view.dart';
import 'sales_dashboard_view.dart';
import 'sales_frame.dart';
import 'sales_reports.dart';
import 'sales_salespersons_view.dart';
import 'sales_widgets.dart';

/// First page of Sales for one business: how much was sold, the last days,
/// and where to look further.
class SalesHubView extends StatelessWidget {
  const SalesHubView({super.key, required this.business});

  final AppProject business;

  static SalesBusiness salesBusinessFor(AppProject project) =>
      project.id == AppProject.corporateCanteen.id
      ? SalesBusiness.cc
      : SalesBusiness.paani;

  static Future<void> _load(SalesController c) =>
      Future.wait([c.loadDashboard(), c.loadActivity()]);

  @override
  Widget build(BuildContext context) {
    final b = salesBusinessFor(business);
    final accent = salesAccentFor(b);
    final period = context.read<SalesPeriodController>();
    return SiteScope.wrap(
      accent: accent,
      child: ChangeNotifierProvider(
        create: (_) =>
            SalesController(business: b, initialFilters: period.filters)
              ..bindPeriod(period, _load)
              ..loadDashboard()
              ..loadActivity(),
        child: Consumer<SalesController>(
          builder: (context, c, _) {
            final d = c.dashboard, a = c.activity;
            return SalesPageBody(
              loading: c.dashboardLoading || c.activityLoading,
              ready: d != null && a != null,
              error: c.dashboardError ?? c.activityError,
              onRefresh: () => _load(c),
              filters: c.filters,
              onPeriod: period.setPeriod,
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
