import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/Sales/sales_ledger_directory.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart';
import 'sales_frame.dart';
import 'sales_reports.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// One client: what he bought in the period, his days, products and months,
/// and the way to his account.
class SalesClientDetailScreen extends StatelessWidget {
  const SalesClientDetailScreen({
    super.key,
    required this.business,
    required this.filters,
    required this.clientId,
    required this.clientName,
    required this.subtitle,
  });

  final SalesBusiness business;
  final SalesFilters filters;
  final String clientId;
  final String clientName;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final period = context.read<SalesPeriodController>();
    final accent = salesAccentFor(business);
    return ChangeNotifierProvider(
      create: (_) =>
          SalesController(business: business, initialFilters: filters)
            ..bindPeriod(period, (c) => c.loadClientDetail(clientId: clientId))
            ..loadClientDetail(clientId: clientId),
      child: Consumer<SalesController>(
        builder: (context, c, _) {
          final d = c.clientDashboard;
          return SalesFrame(
            title: clientName,
            business: business,
            loading: c.clientLoading,
            ready: d != null,
            error: c.clientError,
            onRefresh: () => c.loadClientDetail(clientId: clientId),
            filters: c.filters,
            onPeriod: period.setPeriod,
            actions: [
              salesPdfButton(
                clientName,
                '$clientName ${salesPeriodLabel(c.filters)}',
                () => salesReportPdf(
                  business,
                  c.filters.copyWith(clientId: clientId),
                  of: clientName,
                ),
              ),
            ],
            children: () {
              final total = d!.kpis.salesAmount;
              return [
                SalesFigure(
                  business: business,
                  label: 'Net sales',
                  value: salesPkr(total),
                  note:
                      '${salesCount(d.kpis.orderCount, 'bill')} · ${salesQty(d.kpis.salesQuantity)} pieces',
                  comparison: d.comparison,
                ),
                SalesList([
                  AppTile(
                    leading: TileIcon(
                      CupertinoIcons.money_dollar_circle_fill,
                      color: accent,
                    ),
                    title: 'Account',
                    note: 'Billed, received and still to pay',
                    onTap: () => pushInSite(
                      accent,
                      salesLedgerPage(business, clientId, clientName),
                    ),
                  ),
                  if (d.clientRates > 0)
                    AppTile(
                      leading: TileIcon(CupertinoIcons.tag_fill, color: accent),
                      title: 'Rates',
                      note: 'The rate of each product, and what changed',
                      onTap: () => pushInSite(
                        accent,
                        salesClientRatesPage(business, clientId, clientName),
                      ),
                    ),
                ], empty: ''),
                const Heading('What was bought'),
                SalesList([
                  for (final (i, p) in c.clientProducts.indexed)
                    SalesShareTile(
                      business: business,
                      place: i + 1,
                      name: p.productName,
                      note: '${salesQty(p.totals.salesQuantity)} pieces',
                      amount: p.totals.salesAmount,
                      share: total <= 0 ? 0 : p.totals.salesAmount / total,
                      shareText: total <= 0
                          ? null
                          : '${(100 * p.totals.salesAmount / total).toStringAsFixed(1)}%',
                    ),
                ], empty: 'Nothing in this period.'),
                const Heading('Days with bills'),
                SalesList([
                  for (final day in d.dailyTrend.reversed)
                    AppTile(
                      leading: SalesDayBadge(day.label, accent),
                      title: salesWeekday(day.label),
                      titleLines: 1,
                      note: '${salesQty(day.salesQuantity)} pieces',
                      value: salesMoney(day.salesAmount),
                      onTap: () => pushInSite(
                        accent,
                        SalesDayScreen(
                          business: business,
                          day: DateTime.parse(day.label),
                          clientId: clientId,
                        ),
                      ),
                    ),
                ], empty: 'No bills in this period.'),
                const Heading('Month by month'),
                SalesList(
                  [
                    for (final row
                        in (c.clientLedger?.rows ?? const <LedgerRow>[])
                            .reversed)
                      AppTile(
                        leading: TileIcon(
                          CupertinoIcons.calendar,
                          color: accent,
                        ),
                        title: salesMonthKeyFull(row.period),
                        titleLines: 1,
                        note: salesCount(row.orderCount, 'bill'),
                        value: salesMoney(row.salesAmount),
                      ),
                  ],
                  empty:
                      c.clientLedgerError ?? 'No sales in the last 12 months.',
                ),
              ];
            },
          );
        },
      ),
    );
  }
}
