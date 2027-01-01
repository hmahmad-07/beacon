import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/models/module_model.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../admin/admin_views.dart';
import '../alazeem/alazeem_views.dart';
import '../costing/costing_views.dart';
import '../dashboard/finance_module/finance_hub_view.dart';
import '../dashboard/hr_module/hr_hub_view.dart';
import '../dashboard/purchase_module/purchase_hub_view.dart';
import '../dashboard/stock_module/stock_hub_view.dart';
import '../dashboard/sales/sales_home_view.dart';
import '../dashboard/vehicle_module/vehicles_view.dart';
import '../fieldflo/fieldflo_views.dart';
import '../whatsapp/whatsapp_view.dart';

/// One module of the app, as a tile on Home.
typedef HomeModule = ({
  String title,
  String note,
  IconData icon,
  Color light,
  Color dark,

  /// Answered by the ERP: these stand first on Home.
  bool erp,
  VoidCallback open,
});

/// Everything this person may open, the ERP's modules first. The Super Admin decides it per person on
/// the dashboard.
List<HomeModule> modulesFor(BuildContext context, ParcSession session) {
  HomeModule section(Section s, String note, Widget page) => (
    title: s.label,
    note: note,
    icon: s.icon,
    light: s.light,
    dark: s.dark,
    erp: false,
    open: () => AppRoutes.push(page),
  );
  HomeModule business(AppModule m, String note, Color light, Color dark) => (
    title: m.title,
    note: note,
    icon: m.icon,
    light: light,
    dark: dark,
    erp: true,
    open: () => openBusinessModule(context, m),
  );
  return [
    if (session.canOpen('sales')) business(AppModule.sales, 'Paani and CC', P.goldLight, P.goldDeep),
    if (session.canOpen('hr'))
      business(AppModule.hr, 'Staff and salary', const Color(0xFF34D399), const Color(0xFF047857)),
    if (session.canOpen('inventory'))
      business(AppModule.inventory, 'Store stock', const Color(0xFFE5B952), const Color(0xFFA5741D)),
    if (session.canOpen('finance'))
      business(AppModule.finance, 'Cash and profit', const Color(0xFFA78BFA), const Color(0xFF5B21B6)),
    if (session.canOpen(AppModule.purchasing.access))
      business(AppModule.purchasing, 'Suppliers and prices', const Color(0xFFF472B6), const Color(0xFF9D174D)),
    if (session.canOpen('fieldflo')) section(Section.fieldflo, 'Visits and orders', const FieldFloView()),
    if (session.canOpen('alazeem')) section(Section.alazeem, 'Checklists', const AlAzeemView()),
    if (session.canOpen('whatsapp')) section(Section.whatsapp, 'Company numbers and chats', const WhatsAppView()),
    if (session.canOpen('costing')) section(Section.costing, 'Quotations', const CostingView()),
    if (session.isAdmin) section(Section.admin, 'Users and lists', const AdminView()),
  ];
}

/// The ERP's modules on Home: two in a row, and with an odd number the first
/// one large on top, so that no row is left half empty. Four in a row on wide
/// screens.
class ErpGrid extends StatelessWidget {
  const ErpGrid(this.modules, {super.key});

  final List<HomeModule> modules;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 5.77.w),
    child: LayoutBuilder(
      builder: (context, box) {
        final gap = 3.21.r, wide = box.maxWidth > 560;
        final lead = modules.length.isOdd;
        final small = lead ? modules.sublist(1) : modules;
        final columns = wide ? small.length.clamp(1, 4) : 2;
        final width = (box.maxWidth - gap * (columns - 1)) / columns - .1;
        return Column(
          children: [
            if (lead) Enter(index: 1, scale: .96, child: _LeadTile(modules.first)),
            if (lead && small.isNotEmpty) SizedBox(height: gap),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (i, m) in small.indexed)
                  SizedBox(
                    width: width,
                    child: Enter(index: i + 2, scale: .94, child: _ErpTile(m)),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

/// The round arrow at the corner of a tile.
class _Go extends StatelessWidget {
  const _Go({required this.color, required this.fill});

  final Color color, fill;

  @override
  Widget build(BuildContext context) => Container(
    width: 7.69.r,
    height: 7.69.r,
    decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
    child: Icon(CupertinoIcons.arrow_up_right, size: 3.53.r, color: color),
  );
}

/// The first module over the whole width, in the gold of the app's buttons.
class _LeadTile extends StatelessWidget {
  const _LeadTile(this.module);

  final HomeModule module;

  @override
  Widget build(BuildContext context) {
    final m = module, radius = BorderRadius.circular(6.41.r);
    return Semantics(
      button: true,
      child: PressScale(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(color: P.goldDeep.withValues(alpha: .3), blurRadius: 22, offset: const Offset(0, 10)),
            ],
          ),
          child: Material(
            color: P.gold,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: BoxDecoration(gradient: P.goldFill),
              child: InkWell(
                onTap: m.open,
                child: Stack(
                  children: [
                    Positioned(
                      right: 11.r,
                      bottom: -9.r,
                      child: Icon(m.icon, size: 39.r, color: Colors.white.withValues(alpha: .2)),
                    ),
                    Padding(
                      padding: EdgeInsets.all(4.49.r),
                      child: Row(
                        children: [
                          Container(
                            width: 13.46.r,
                            height: 13.46.r,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4.31.r),
                              gradient: Section.parc.fill,
                            ),
                            child: Icon(m.icon, color: P.goldLight, size: 7.r),
                          ),
                          SizedBox(width: 3.85.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: P.h2.copyWith(color: P.night),
                                ),
                                SizedBox(height: .15.h),
                                Text(
                                  m.note,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: P.small.copyWith(
                                    color: P.night.withValues(alpha: .78),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 2.w),
                          _Go(color: P.night, fill: Colors.white.withValues(alpha: .38)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A white tile with a breath of the module's colour in its corner.
class _ErpTile extends StatelessWidget {
  const _ErpTile(this.module);

  final HomeModule module;

  @override
  Widget build(BuildContext context) {
    final m = module;
    return Semantics(
      button: true,
      child: ParcCard(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        onTap: m.open,
        child: Stack(
          children: [
            Positioned(
              right: -12.r,
              top: -12.r,
              child: Container(
                width: 38.r,
                height: 38.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [m.light.withValues(alpha: .2), m.light.withValues(alpha: 0)]),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(4.17.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ModuleIcon(m, size: 12.18.r),
                      const Spacer(),
                      _Go(color: m.dark, fill: m.dark.withValues(alpha: .08)),
                    ],
                  ),
                  SizedBox(height: 1.78.h),
                  Text(
                    m.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: P.title.copyWith(fontSize: 4.6.sp, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: .15.h),
                  Text(
                    m.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: P.small.copyWith(fontSize: 3.2.sp),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A module's icon in its colours.
class ModuleIcon extends StatelessWidget {
  const ModuleIcon(this.module, {super.key, required this.size});

  final HomeModule module;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .32),
      gradient: LinearGradient(
        colors: [module.light, module.dark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      boxShadow: [BoxShadow(color: module.dark.withValues(alpha: .28), blurRadius: 14, offset: const Offset(0, 7))],
    ),
    child: Icon(module.icon, color: Colors.white, size: size * .52),
  );
}

/// The other modules on Home: one card with a row for each, so that it is
/// whole with any number of them. Two cards side by side on wide screens.
class ModuleList extends StatelessWidget {
  const ModuleList(this.modules, {super.key, this.start = 0});

  final List<HomeModule> modules;

  /// How many things on Home come in before it.
  final int start;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 5.77.w),
    child: LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth <= 560 || modules.length < 2) return Enter(index: start, child: _card(modules));
        final half = (modules.length / 2).ceil();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Enter(index: start, child: _card(modules.sublist(0, half))),
            ),
            SizedBox(width: 3.21.r),
            Expanded(
              child: Enter(index: start + 1, child: _card(modules.sublist(half))),
            ),
          ],
        );
      },
    ),
  );

  Widget _card(List<HomeModule> rows) => ParcCard(
    margin: EdgeInsets.zero,
    padding: EdgeInsets.symmetric(vertical: .6.h),
    child: Column(
      children: [
        for (final (i, m) in rows.indexed) ...[
          if (i > 0)
            Padding(
              padding: EdgeInsets.only(left: 18.6.r, right: 4.17.r),
              child: const SizedBox(
                height: 1,
                width: double.infinity,
                child: ColoredBox(color: P.line),
              ),
            ),
          _row(m),
        ],
      ],
    ),
  );

  Widget _row(HomeModule m) => Semantics(
    button: true,
    child: InkWell(
      onTap: m.open,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.17.r, vertical: 1.25.h),
        child: Row(
          children: [
            ModuleIcon(m, size: 11.22.r),
            SizedBox(width: 3.21.r),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: P.title.copyWith(fontSize: 4.3.sp),
                  ),
                  Text(
                    m.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: P.small.copyWith(fontSize: 3.2.sp),
                  ),
                ],
              ),
            ),
            SizedBox(width: 2.w),
            Icon(CupertinoIcons.chevron_forward, size: 4.17.r, color: P.muted.withValues(alpha: .7)),
          ],
        ),
      ),
    ),
  );
}

void openBusinessModule(BuildContext context, AppModule module) {
  if (module.id == AppModule.finance.id) {
    AppRoutes.push(const FinanceHubView());
    return;
  }
  if (module.id == AppModule.purchasing.id) {
    AppRoutes.push(const PurchaseHubView());
    return;
  }
  if (module.id == AppModule.vehicles.id) {
    AppRoutes.push(const VehiclesHubView());
    return;
  }
  if (module.id == AppModule.inventory.id) {
    AppRoutes.push(const StockHubView());
    return;
  }
  // HR shows all sites together and has the sites on its page.
  if (module.id == AppModule.hr.id) {
    AppRoutes.push(const HrHubView());
    return;
  }
  // Sales too: all businesses together, or one chosen on the page.
  AppRoutes.push(const SalesHomeView());
}
