import 'package:flutter/cupertino.dart';
import '../../notices/day_activity.dart';
import 'package:provider/provider.dart';

import '../../../../core/controllers/sales_controller.dart';
import '../../../../core/controllers/sales_period_controller.dart';
import '../../../../core/extensions/sizer.dart';
import '../../../../core/models/Sales/sales_common.dart';
import '../../../../core/models/project_model.dart';
import '../../../../core/resources/app_colors.dart';
import 'sales_clients_view.dart';
import 'sales_dashboard_view.dart';
import 'sales_salespersons_view.dart';
import '../../../components/site_design.dart';
import 'sales_ui.dart';
import 'sales_widgets.dart';
import '../../../parc/motion.dart';
import '../../../parc/widgets.dart';

/// Sales overview for one business (Corporate Canteen or Paani). It shows the
/// headline numbers for the period and opens each report on its own screen.
class SalesHubView extends StatelessWidget {
  const SalesHubView({super.key, required this.business});

  final AppProject business;

  static SalesBusiness salesBusinessFor(AppProject project) {
    return project.id == AppProject.corporateCanteen.id
        ? SalesBusiness.cc
        : SalesBusiness.paani;
  }

  @override
  Widget build(BuildContext context) {
    final api = salesBusinessFor(business);
    final period = context.read<SalesPeriodController>();

    return SiteScope.wrap(
      accent: business.accent,
      child: ChangeNotifierProvider(
        create: (_) =>
            SalesController(business: api, initialFilters: period.filters)
              ..bindPeriod(period, (c) => c.loadDashboard())
              ..loadDashboard(),
        child: Consumer<SalesController>(
          builder: (context, controller, _) {
            final accent = business.accent;

            // Only the loader until the overview is ready.
            if (controller.dashboardLoading && controller.dashboard == null) {
              return const SalesLoadingState(label: 'Loading sales…');
            }

            return LoadingLine(
              on: controller.dashboardLoading,
              child: PullRefresh(
                onRefresh: controller.loadDashboard,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
                  children: entering([
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Overview",
                                style: TextStyle(
                                  fontSize: 4.8.sp,
                                  fontWeight: FontWeight.bold,
                                  color: AppColor.appDarkColor,
                                ),
                              ),
                              if (controller.lastUpdated != null) ...[
                                0.3.height,
                                Text(
                                  salesUpdatedLabel(controller.lastUpdated),
                                  style: TextStyle(
                                    fontSize: 2.6.sp,
                                    color: AppColor.grey,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SalesPillButton(
                          icon: CupertinoIcons.calendar,
                          label: salesPeriodLabel(controller.filters),
                          accent: accent,
                          onTap: () => _changePeriod(context),
                        ),
                      ],
                    ),
                    2.height,
                    _overview(controller, accent),
                    DayActivity.office(
                      'sales',
                      business: api.code,
                      tick: controller.dashboard,
                    ),
                    const Heading('Menu'),
                    MenuGrid(accent: accent, [
                      MenuTile(
                        CupertinoIcons.chart_bar_fill,
                        'Dashboard',
                        'Totals, trends and top lists',
                        () => SiteScope.wrap(
                          accent: accent,
                          child: SalesDashboardScreen(
                            business: api,
                            filters: controller.filters,
                          ),
                        ),
                      ),
                      MenuTile(
                        CupertinoIcons.person_3_fill,
                        'Clients',
                        'Internal, and external by order booker',
                        () => SiteScope.wrap(
                          accent: accent,
                          child: SalesClientsScreen(
                            business: api,
                            filters: controller.filters,
                          ),
                        ),
                      ),
                      MenuTile(
                        CupertinoIcons.person_crop_rectangle_fill,
                        'Salespersons',
                        'Each person, month by month',
                        () => SiteScope.wrap(
                          accent: accent,
                          child: SalesSalespersonsScreen(
                            business: api,
                            filters: controller.filters,
                          ),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Picks a period. The choice goes to the shared period, which refreshes
  /// this overview and every Sales screen that is open.
  Future<void> _changePeriod(BuildContext context) async {
    final controller = context.read<SalesController>();
    final next = await showSalesPeriodSheet(context, controller.filters);
    if (next == null || !context.mounted) return;
    context.read<SalesPeriodController>().setPeriod(next);
  }

  Widget _overview(SalesController controller, Color accent) {
    if (controller.dashboardError != null && controller.dashboard == null) {
      return SalesErrorState(
        message: controller.dashboardError!,
        onRetry: controller.loadDashboard,
      );
    }
    final d = controller.dashboard;
    if (d == null) {
      return const SalesEmptyState(message: "No sales data for this period.");
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.dashboardError != null) ...[
          SalesErrorBanner(
            message: controller.dashboardError!,
            onRetry: controller.loadDashboard,
          ),
          2.height,
        ],
        SalesHero(
          accent: accent,
          title: "Net sales",
          value: salesMoney(d.kpis.salesAmount),
          subtitle:
              "${d.kpis.orderCount} orders · ${salesQty(d.kpis.salesQuantity)} qty",
          comparison: d.comparison,
        ),
        2.height,
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SalesKpi(
                  label: "Active clients",
                  value: "${d.activeTotal}",
                  caption: "${d.noSalesTotal} with no sales",
                  accent: accent,
                  icon: CupertinoIcons.person_3_fill,
                ),
              ),
              2.width,
              Expanded(
                child: SalesKpi(
                  label: "Returns",
                  value: salesMoney(d.kpis.returnAmount),
                  accent: accent,
                  icon: CupertinoIcons.arrow_uturn_left,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
