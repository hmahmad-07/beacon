import 'package:flutter/cupertino.dart';
import 'package:beacon/ui/view/notices/day_activity.dart';
import 'package:beacon/core/controllers/wms_controller.dart';
import 'package:beacon/core/extensions/sizer.dart';
import 'package:beacon/core/models/WMS/inventory_dashboard_model.dart';
import 'package:beacon/core/resources/app_colors.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_dashboard_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_expiry_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_items_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_stock_report_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_stores_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/widgets/inventory_ui.dart';
import 'package:beacon/ui/components/site_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:iconsx_plus/iconsx_plus.dart';
import 'package:provider/provider.dart';

/// Inventory home: a live overview of every store, what needs attention,
/// and the inventory reports.
class InventoryHubView extends StatefulWidget {
  const InventoryHubView({
    super.key,
    required this.siteName,
    required this.accentColor,
    this.siteImage,
  });

  final String siteName;
  final Color accentColor;
  final String? siteImage;

  @override
  State<InventoryHubView> createState() => _InventoryHubViewState();
}

class _InventoryHubViewState extends State<InventoryHubView> {
  Color get _accent => widget.accentColor;

  @override
  void initState() {
    super.initState();
    // Ready flag (first load done; until then the screen shows one loader
    // instead of half-filled cards) lives in WMSController.
    context.read<WMSController>().resetScreenReady('hub');
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// Loads the overview. It always covers every store, so a store picked
  /// earlier on the dashboard is cleared here.
  Future<void> _load() async {
    final c = context.read<WMSController>();
    c.ensureStoresLoaded(context);
    await Future.wait([
      c.dashboardStoreId != null
          ? c.setDashboardStore(context, null)
          : c.getDashboard(context),
      c.getExpiryReport(context),
    ]);
    if (mounted) c.markScreenReady('hub');
  }

  /// Opens [page]; when the dashboard was switched to one store meanwhile,
  /// the overview is loaded again for every store.
  Future<void> _open(Widget page) async {
    await pushInSite(_accent, page);
    if (!mounted) return;
    final c = context.read<WMSController>();
    if (c.dashboardStoreId != null || c.dashboardModel == null) _load();
  }

  @override
  Widget build(BuildContext context) {
    return SiteScope.wrap(
      accent: _accent,
      child: Builder(
        builder: (context) => Consumer<WMSController>(
          builder: (context, c, _) {
            final loading = !c.isScreenReady('hub');

            return LoadingLine(
              on: !loading && (c.isDashboardLoading || c.isExpiryLoading),
              child: PullRefresh(
                onRefresh: _load,
                child: loading
                    ? const InventoryLoadingView(
                        key: ValueKey('hub-loading'),
                        label: "Loading inventory…",
                      )
                    : AnimationLimiter(
                        key: const ValueKey('hub-content'),
                        child: _content(c),
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _content(WMSController c) {
    final data = c.dashboardModel?.data;
    final kpis = data?.kpis;
    final stores = c.activeStores.length;
    final expiryFiltered = c.expiryStoreId != null || c.expiryDateRange != null;
    final expiry = expiryFiltered ? null : c.expiryModel?.summary;
    final zeroStock = kpis?.negativeStockItems ?? 0;
    final expired = expiry?.expired ?? 0;
    final soon = expiry?.expiringSoon ?? 0;

    var i = 0;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(5.77.w, 1.93.h, 5.77.w, 4.15.h),
      children: [
        invEnter(i++, _hero(data, stores)),
        invEnter(i++, DayActivity.office('inventory', tick: data)),
        1.6.height,
        invEnter(i++, const SiteSectionTitle("Menu")),
        _moduleGrid(
          startIndex: i,
          items: kpis?.totalItems,
          zeroStock: zeroStock,
          expiring: expiry == null ? null : expired + soon,
          stores: stores,
        ),
        1.6.height,
        invEnter(i++, const SiteSectionTitle("Needs attention")),
        if (zeroStock > 0)
          invEnter(
            i++,
            InventoryAlertTile(
              heroTag: 'inv-alert-zero',
              icon: BoxIcons.bxs_error,
              color: InventoryPalette.stockOut,
              title: "Zero or below stock",
              subtitle: "Issued more than received, restock or check",
              count: invWhole(zeroStock),
              onTap: () => _open(
                InventoryStockReportView(
                  accentColor: _accent,
                  initialLowStockOnly: true,
                  heroTag: 'inv-alert-zero',
                ),
              ),
            ),
          ),
        if (expired > 0)
          invEnter(
            i++,
            InventoryAlertTile(
              heroTag: 'inv-alert-expired',
              icon: BoxIcons.bxs_calendar_x,
              color: InventoryPalette.stockOut,
              title: "Expired batches",
              subtitle: "Past their expiry date, still in stock",
              count: invWhole(expired),
              onTap: () => _open(
                InventoryExpiryView(
                  accentColor: _accent,
                  heroTag: 'inv-alert-expired',
                ),
              ),
            ),
          ),
        if (soon > 0)
          invEnter(
            i++,
            InventoryAlertTile(
              heroTag: 'inv-alert-soon',
              icon: CupertinoIcons.hourglass,
              color: InventoryPalette.warning,
              title: "Expiring soon",
              subtitle: "Batches close to their expiry date",
              count: invWhole(soon),
              onTap: () => _open(
                InventoryExpiryView(
                  accentColor: _accent,
                  heroTag: 'inv-alert-soon',
                ),
              ),
            ),
          ),
        if (zeroStock == 0 && expired == 0 && soon == 0)
          invEnter(
            i++,
            InventoryAlertTile(
              icon: BoxIcons.bxs_check_shield,
              color: InventoryPalette.stockIn,
              title: "All clear",
              subtitle: "No negative stock or expiring batches",
            ),
          ),
      ],
    );
  }

  // ─────────────────────────── Overview hero

  Widget _hero(InventoryDashboardData? data, int stores) {
    final kpis = data?.kpis;
    void openDashboard() => _open(InventoryDashboardView(accentColor: _accent));

    return InventoryHero(
      heroTag: kInventoryHeroTag,
      icon: BoxIcons.bx_package,
      eyebrow: "${widget.siteName} · $stores stores",
      title: "Inventory",
      subtitle: "Stock, movement and expiry across every store",
      onTap: openDashboard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InventoryHeroStats(
            stats: [
              ("Stock value", kpis == null ? "—" : invCompact(kpis.stockValue)),
              ("Items", kpis == null ? "—" : invWhole(kpis.totalItems)),
              (
                "Categories",
                data == null ? "—" : "${data.valueByCategory?.length ?? 0}",
              ),
            ],
          ),
          1.8.height,
          Row(
            children: [
              Expanded(
                child: Text(
                  "Charts for value, stores and stock",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 2.9.sp,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
              InventoryHeroButton(
                label: "Open dashboard",
                onTap: openDashboard,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────── Reports

  Widget _moduleGrid({
    required int startIndex,
    required int? items,
    required int zeroStock,
    required int? expiring,
    required int stores,
  }) {
    final tiles = [
      _ModuleTile(
        heroTag: 'inv-module-items',
        icon: BoxIcons.bxs_box,
        title: "Items",
        subtitle: "Catalogue and stock per item",
        metric: items == null ? null : "${invWhole(items)} items",
        onTap: () => _open(
          InventoryItemsView(accentColor: _accent, heroTag: 'inv-module-items'),
        ),
      ),
      _ModuleTile(
        heroTag: 'inv-module-stock',
        icon: BoxIcons.bxs_bar_chart_alt_2,
        title: "Stock report",
        subtitle: "In, out and balance by store",
        metric: zeroStock > 0 ? "$zeroStock at zero or below" : null,
        metricColor: InventoryPalette.stockOut,
        onTap: () => _open(
          InventoryStockReportView(
            accentColor: _accent,
            heroTag: 'inv-module-stock',
          ),
        ),
      ),
      _ModuleTile(
        heroTag: 'inv-module-expiry',
        icon: BoxIcons.bxs_calendar_x,
        title: "Expiry",
        subtitle: "Batches by expiry date",
        metric: expiring == null || expiring == 0
            ? null
            : "$expiring need a look",
        metricColor: InventoryPalette.warning,
        onTap: () => _open(
          InventoryExpiryView(
            accentColor: _accent,
            heroTag: 'inv-module-expiry',
          ),
        ),
      ),
      _ModuleTile(
        heroTag: 'inv-module-stores',
        icon: BoxIcons.bxs_store,
        title: "Stores",
        subtitle: "Every active store",
        metric: stores == 0 ? null : "$stores active",
        onTap: () => _open(
          InventoryStoresView(
            accentColor: _accent,
            heroTag: 'inv-module-stores',
          ),
        ),
      ),
    ];
    return SiteStatGrid(
      children: [
        for (final (i, t) in tiles.indexed) invEnter(startIndex + i, t),
      ],
    );
  }
}

/// Square report tile: gradient icon, title, note and a live figure.
class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.heroTag,
    this.metric,
    this.metricColor,
  });

  final Object heroTag;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? metric;
  final Color? metricColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.siteAccent;
    return SiteCard(
      onTap: onTap,
      padding: EdgeInsets.all(3.8.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              invHero(
                heroTag,
                SiteIconBadge(icon, size: 11.w, radius: 14, color: accent),
              ),
              const Spacer(),
              Icon(
                CupertinoIcons.arrow_up_right,
                size: 4.6.w,
                color: const Color(0xFFC8942A),
              ),
            ],
          ),
          1.6.height,
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 3.9.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.appDarkColor,
            ),
          ),
          0.3.height,
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 2.8.sp,
              height: 1.25,
              color: AppColor.grey,
            ),
          ),
          1.2.height,
          SitePill.tint(
            metric ?? "Open",
            metric == null ? accent : (metricColor ?? accent),
          ),
        ],
      ),
    );
  }
}
