import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/extensions/sizer.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/controllers/employes_controller.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/models/module_model.dart';
import '../../../core/models/site_entry.dart';
import '../../../core/resources/app_colors.dart';
import '../../components/custom_appbar.dart';
import '../../components/site_widgets.dart';
import '../../parc/filters.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../admin/admin_views.dart';
import '../alazeem/alazeem_views.dart';
import '../corpguard/corpguard_views.dart';
import '../costing/costing_views.dart';
import '../dashboard/hr_module/hr_hub_view.dart';
import '../dashboard/WMS/inventory_hub_view.dart';
import '../dashboard/site_home_view.dart';
import '../fieldflo/fieldflo_views.dart';
import 'finance_view.dart';

/// One module of the app, as a tile on Home.
typedef HomeModule = ({
  String title,
  String note,
  IconData icon,
  Color light,
  Color dark,
  bool soon,

  /// Answered by the ERP: these stand first on Home.
  bool erp,
  VoidCallback open,
});

/// Everything this person may open, the ERP's modules first. The Super Admin decides it per person on
/// the dashboard; Finance comes later and only says so.
List<HomeModule> modulesFor(BuildContext context, ParcSession session) {
  HomeModule section(Section s, String note, Widget page) => (
    title: s.label,
    note: note,
    icon: s.icon,
    light: s.light,
    dark: s.dark,
    soon: false,
    erp: false,
    open: () => AppRoutes.push(page),
  );
  HomeModule business(AppModule m, String note, Color light, Color dark) => (
    title: m.title,
    note: m.comingSoon ? 'Coming soon' : note,
    icon: m.icon,
    light: light,
    dark: dark,
    soon: m.comingSoon,
    erp: true,
    open: () => openBusinessModule(context, m),
  );
  return [
    if (session.canOpen('sales'))
      business(AppModule.sales, 'Paani and CC', const Color(0xFF38BDF8), const Color(0xFF1D4ED8)),
    if (session.canOpen('hr'))
      business(AppModule.hr, 'Staff and salary', const Color(0xFF34D399), const Color(0xFF047857)),
    if (session.canOpen('inventory'))
      business(AppModule.inventory, 'Store stock', const Color(0xFFE5B952), const Color(0xFFA5741D)),
    if (session.hasModules) business(AppModule.finance, '', const Color(0xFFFB7185), const Color(0xFFBE123C)),
    if (session.canOpen('fieldflo')) section(Section.fieldflo, 'Visits and orders', const FieldFloView()),
    if (session.canOpen('alazeem')) section(Section.alazeem, 'Checklists', const AlAzeemView()),
    if (session.canOpen('corpguard')) section(Section.corpguard, 'Phones', const CorpGuardView()),
    if (session.canOpen('costing')) section(Section.costing, 'Quotations', const CostingView()),
    if (session.isAdmin) section(Section.admin, 'Users and lists', const AdminView()),
  ];
}

/// The ERP's modules on Home, two in a row (four on wide screens). With an odd
/// number the last one has the whole width.
class ErpGrid extends StatelessWidget {
  const ErpGrid(this.modules, {super.key});

  final List<HomeModule> modules;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 5.77.w),
    child: LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth > 560 ? modules.length.clamp(1, 4) : 2;
        final width = (box.maxWidth - 3.21.r * (columns - 1)) / columns - .1;
        return Wrap(
          spacing: 3.21.r,
          runSpacing: 3.21.r,
          children: [
            for (final (i, m) in modules.indexed)
              SizedBox(
                width: i == modules.length - 1 && i % columns == 0 ? box.maxWidth : width,
                child: Enter(index: i + 1, scale: .94, child: _tile(m)),
              ),
          ],
        );
      },
    ),
  );

  Widget _tile(HomeModule m) => Semantics(
    button: true,
    child: ParcCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(4.17.r),
      onTap: m.open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ModuleIcon(m, size: 13.46.r),
              const Spacer(),
              m.soon
                  ? const ToneTag('Soon', tone: 'gold')
                  : Icon(CupertinoIcons.arrow_up_right, size: 5.13.r, color: P.goldDeep),
            ],
          ),
          SizedBox(height: 1.48.h),
          Text(
            m.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: P.title.copyWith(fontSize: 4.6.sp),
          ),
          SizedBox(height: .15.h),
          Text(
            m.soon ? 'Accounts and cash' : m.note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: P.small.copyWith(fontSize: 3.2.sp),
          ),
        ],
      ),
    ),
  );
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

/// The other modules on Home, three in a row (two when there are only a few, five
/// on wide screens).
class ModuleGrid extends StatelessWidget {
  const ModuleGrid(this.modules, {super.key});

  final List<HomeModule> modules;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: 5.77.w),
    child: LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth > 560 ? 5 : (modules.length <= 4 ? 2 : 3);
        final width = (box.maxWidth - 3.21.r * (columns - 1)) / columns - .1;
        return Wrap(
          // A row that is not full stands in the middle.
          alignment: WrapAlignment.center,
          spacing: 3.21.r,
          runSpacing: 3.21.r,
          children: [
            for (final (i, m) in modules.indexed)
              SizedBox(
                width: width,
                child: Enter(index: i + 4, scale: .9, child: _tile(m)),
              ),
          ],
        );
      },
    ),
  );

  Widget _tile(HomeModule m) => Semantics(
    button: true,
    child: ParcCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.symmetric(horizontal: 1.92.w, vertical: 1.93.h),
      onTap: m.open,
      child: Column(
        children: [
          ModuleIcon(m, size: 16.03.r),
          SizedBox(height: 1.33.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(m.title, style: P.title.copyWith(fontSize: 4.2.sp)),
          ),
          SizedBox(height: 0.15.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              m.note,
              style: P.small.copyWith(
                fontSize: 3.03.sp,
                color: m.soon ? P.goldText : P.muted,
                fontWeight: m.soon ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

void openBusinessModule(BuildContext context, AppModule module) {
  if (module.comingSoon) {
    AppRoutes.push(const FinanceView());
    return;
  }
  if (module.id == AppModule.inventory.id) {
    AppRoutes.push(
      Scaffold(
        backgroundColor: AppColor.transparent,
        appBar: const CustomAppBar(title: 'Inventory'),
        body: InventoryHubView(siteName: 'All sites', accentColor: AppColor.inventory),
      ),
    );
    return;
  }
  // HR shows all sites together and has the sites on its page.
  if (module.id == AppModule.hr.id) {
    AppRoutes.push(const HrHubView());
    return;
  }
  showParcSheet(
    context,
    title: '${module.title}: choose a site',
    child: _SitePicker(module: module, page: context),
  );
}

class _SitePicker extends StatelessWidget {
  const _SitePicker({required this.module, required this.page});

  final AppModule module;

  /// The screen under the sheet, which opens the module.
  final BuildContext page;

  @override
  Widget build(BuildContext context) => Consumer<EmployesController>(
    builder: (context, emp, _) {
      final all = SiteEntry.fromShops(emp.shops);
      final sites = [
        for (final s in all)
          if (s.hasSales) s,
      ];
      final waiting = all.isEmpty && !emp.sitesLoadFailed && (emp.isLoading || emp.sitesDetailModel == null);
      return ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(6.41.w, 0.59.h, 6.41.w, 2.67.h),
        children: [
          if (waiting)
            const AppLoadingView(label: 'Loading your sites…')
          else if (all.isEmpty)
            Message(
              emp.sitesLoadFailed
                  ? 'Your sites could not be loaded. Check your internet and try again.'
                  : 'No sites are assigned to this account.',
              icon: CupertinoIcons.wifi_slash,
              action: 'Try again',
              onAction: () => emp.getSites(context),
            )
          else if (sites.isEmpty)
            Message('No sites are set up for ${module.title} yet.'),
          for (final site in sites)
            ParcCard(
              edge: site.accent,
              onTap: () {
                AppRoutes.pop();
                openSiteModule(page, site, module);
              },
              child: Row(
                children: [
                  SiteLogo(asset: site.asset, accent: site.accent, size: 14.74.r),
                  SizedBox(width: 4.49.w),
                  Expanded(
                    child: Text(site.name, style: P.title.copyWith(fontSize: 4.81.sp)),
                  ),
                  const Icon(CupertinoIcons.chevron_right, color: P.muted),
                ],
              ),
            ),
        ],
      );
    },
  );
}
