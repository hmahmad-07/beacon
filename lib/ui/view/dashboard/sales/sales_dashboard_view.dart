import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/Sales/sales_models.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart';
import 'sales_client_detail_view.dart';
import 'sales_clients_view.dart';
import 'sales_frame.dart';
import 'sales_reports.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// "Trends": this period against the months before, and what made it.
class SalesDashboardScreen extends StatelessWidget {
  const SalesDashboardScreen({
    super.key,
    required this.business,
    required this.filters,
  });

  final SalesBusiness business;
  final SalesFilters filters;

  @override
  Widget build(BuildContext context) {
    final period = context.read<SalesPeriodController>();
    final accent = salesAccentFor(business);
    return ChangeNotifierProvider(
      create: (_) =>
          SalesController(business: business, initialFilters: filters)
            ..bindPeriod(period, (c) => c.loadDashboard())
            ..loadDashboard(),
      child: Consumer<SalesController>(
        builder: (context, c, _) {
          final d = c.dashboard;
          return SalesFrame(
            title: 'Trends',
            business: business,
            loading: c.dashboardLoading,
            ready: d != null,
            error: c.dashboardError,
            onRefresh: c.loadDashboard,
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
              SalesFigure(
                business: business,
                label: 'Net sales',
                value: salesPkr(d!.kpis.salesAmount),
                note:
                    '${salesCount(d.kpis.orderCount, 'bill')} · ${salesQty(d.kpis.salesQuantity)} pieces',
                comparison: d.comparison,
              ),
              SalesUntypedNote(d.kpis),
              SalesBoxes(business, [
                (
                  CupertinoIcons.person_2_fill,
                  'Internal clients',
                  salesMoney(d.internalAmount),
                ),
                (
                  CupertinoIcons.person_3_fill,
                  'External clients',
                  salesMoney(d.externalAmount),
                ),
              ]),
              const Heading('Last 12 months'),
              SalesChartCard(
                business,
                salesBarsFrom(d.monthlyTrend, salesMonthKeyLabel),
              ),
              SalesList([
                for (final (i, m) in d.monthlyTrend.indexed.toList().reversed)
                  AppTile(
                    leading: TileIcon(CupertinoIcons.calendar, color: accent),
                    title: salesMonthKeyFull(m.label),
                    titleLines: 1,
                    note: _against(
                      m,
                      i == 0 ? null : d.monthlyTrend[i - 1],
                      i == d.monthlyTrend.length - 1 && _running(m.label),
                    ),
                    value: salesMoney(m.salesAmount),
                    onTap: () {
                      final first = DateTime.tryParse('${m.label}-01');
                      if (first == null) return;
                      period.setPeriod(
                        SalesFilters(month: first.month, year: first.year),
                      );
                    },
                  ),
              ], empty: 'No sales yet.'),
              Heading(
                'Best products',
                onMore: () => pushInSite(accent, salesProductsPage(business)),
              ),
              _top(d.topSkus, d.kpis.salesAmount, null),
              Heading(
                'Best clients',
                onMore: () => pushInSite(
                  accent,
                  SalesClientsScreen(business: business, filters: c.filters),
                ),
              ),
              _top(
                d.topClients,
                d.kpis.salesAmount,
                (r) => pushInSite(
                  accent,
                  SalesClientDetailScreen(
                    business: business,
                    filters: c.filters,
                    clientId: r.id,
                    clientName: r.name,
                    subtitle: business.label,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// "7.5% more than October"; a month that is not over is not compared.
  static String _against(SalesDayPoint m, SalesDayPoint? before, bool running) {
    if (running) return 'This month so far';
    if (before == null || before.salesAmount <= 0) {
      return '${salesQty(m.salesQuantity)} pieces';
    }
    final p = 100 * (m.salesAmount - before.salesAmount) / before.salesAmount;
    return '${p.abs().toStringAsFixed(1)}% ${p < 0 ? 'less' : 'more'} than ${salesMonthKeyLabel(before.label)}';
  }

  static bool _running(String month) => salesIsRunningMonth(month);

  Widget _top(
    List<RankedSalesRow> rows,
    double total,
    void Function(RankedSalesRow)? open,
  ) => SalesList([
    for (final (i, r) in rows.take(5).indexed)
      SalesShareTile(
        business: business,
        place: i + 1,
        name: r.name,
        note: '${salesQty(r.salesQuantity)} pieces',
        amount: r.salesAmount,
        share: total <= 0 ? 0 : r.salesAmount / total,
        shareText: total <= 0
            ? null
            : '${(100 * r.salesAmount / total).toStringAsFixed(1)}%',
        onTap: open == null ? null : () => open(r),
      ),
  ], empty: 'No sales in this period.');
}
