import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../components/site_design.dart' hide AppTile;
import '../../../parc/widgets.dart';
import 'sales_activity_view.dart';
import 'sales_frame.dart';
import 'sales_reports.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';

/// Who made the bills of one business in a period. A tap opens the person's
/// days and bills.
class SalesSalespersonsScreen extends StatelessWidget {
  const SalesSalespersonsScreen({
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
            ..bindPeriod(period, (c) => c.loadSalespersons(perPage: 100))
            ..loadSalespersons(perPage: 100),
      child: Consumer<SalesController>(
        builder: (context, c, _) {
          final people = [
            for (final p in c.salespersons?.items ?? const [])
              if (p.orderCount > 0) p,
          ];
          final total = people.fold<double>(0, (s, p) => s + p.salesAmount);
          final bills = people.fold<int>(0, (s, p) => s + p.orderCount as int);
          return SalesFrame(
            title: 'Billing staff',
            business: business,
            loading: c.salespersonLoading,
            ready: c.salespersons != null,
            error: c.salespersonError,
            onRefresh: () => c.loadSalespersons(perPage: 100),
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
                value: salesPkr(total),
                note:
                    '${salesCount(bills, 'bill')} by ${people.length == 1 ? '1 person' : '${people.length} people'}',
              ),
              const Heading('Who made the bills'),
              SalesList([
                for (final (i, p) in people.indexed)
                  SalesShareTile(
                    business: business,
                    place: i + 1,
                    name: p.name,
                    note:
                        '${salesCount(p.orderCount, 'bill')} · ${salesCount(p.clientCoverage, 'client')}',
                    amount: p.salesAmount,
                    share: total <= 0 ? 0 : p.salesAmount / total,
                    shareText: total <= 0
                        ? null
                        : '${(100 * p.salesAmount / total).toStringAsFixed(1)}%',
                    onTap: () => pushInSite(
                      salesAccentFor(business),
                      SalesActivityScreen(
                        business: business,
                        filters: c.filters.copyWith(
                          salespersonId: '${p.salespersonId}',
                        ),
                        title: p.name,
                      ),
                    ),
                  ),
              ], empty: 'Nobody made a bill in this period.'),
            ],
          );
        },
      ),
    );
  }
}
