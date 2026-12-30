import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/hr_controller.dart';
import '../../../core/controllers/sales_period_controller.dart';
import '../../../core/models/HR/attendance_report_model.dart';
import '../../../core/models/Sales/sales_common.dart';
import '../../../core/models/project_model.dart';
import '../../../core/resources/app_colors.dart';
import '../../../core/utils/json_x.dart';
import '../../components/site_design.dart';
import '../dashboard/HR/attendance_report_view.dart';
import '../dashboard/HR/employee_attendance_detail_view.dart';
import '../dashboard/WMS/inventory_dashboard_view.dart';
import '../dashboard/WMS/inventory_item_detail_view.dart';
import '../dashboard/sales/sales_client_detail_view.dart';
import '../dashboard/sales/sales_dashboard_view.dart';

/// The last screen a Sales, Inventory or HR notification is about, without
/// asking for a site first. Its "target" says which one (the server's
/// scripts/erp_notices.py). Null when an old notification does not say it.
Widget? officePage(BuildContext context, J notice) {
  final target = notice.j('target');
  final day = DateTime.tryParse(target.s('date') ?? '');
  return switch (notice.s('link')) {
    'sales' => _sales(context, notice, target, day),
    'inventory' => _stock(target),
    'hr' => _attendance(context, target, day),
    _ => null,
  };
}

/// One client's bills open the client; more open the figures of the business.
Widget _sales(BuildContext context, J notice, J target, DateTime? day) {
  // Before targets, only the title said it: "Paani: New sales bill".
  final paani = target.has('business')
      ? target.s('business') == 'paani'
      : (notice.s('title') ?? '').startsWith('Paani');
  final business = paani ? SalesBusiness.paani : SalesBusiness.cc;
  final filters = day == null ? context.read<SalesPeriodController>().filters : SalesFilters(date: day);
  final client = target.s('client_id');
  if (client == null) return SalesDashboardScreen(business: business, filters: filters);
  return SalesClientDetailScreen(
    business: business,
    filters: filters,
    clientId: client,
    clientName: target.s('client') ?? 'Client',
    subtitle: business.label,
  );
}

/// One item opens the item; more open the latest movements.
Widget _stock(J target) {
  final item = target.s('item_id');
  return SiteScope.wrap(
    accent: AppColor.inventory,
    child: item == null
        ? InventoryDashboardView(accentColor: AppColor.inventory)
        : InventoryItemDetailView(itemId: item, itemName: target.s('item') ?? 'Item', accentColor: AppColor.inventory),
  );
}

/// One person opens the person, one department its list, else the whole site.
Widget? _attendance(BuildContext context, J target, DateTime? day) {
  final shop = target.s('shop_id');
  if (shop == null) return null;
  final site = AppProject.all.where((p) => p.id == shop).firstOrNull;
  final siteName = site?.shortName ?? target.s('shop') ?? shop;
  final month = day ?? DateTime.now();
  final code = target.s('employee');
  final dept = target.i('dept_id');
  final deptName = target.s('dept') ?? 'All departments';
  context.read<HRController>().setAttendanceSelectedDate(month);
  return SiteScope.wrap(
    accent: site?.accent ?? AppColor.appColor1,
    child: code == null
        ? AttendanceReportView(
            siteName: siteName,
            siteID: shop,
            deptName: deptName,
            deptID: dept,
            siteImage: site?.asset,
          )
        : EmployeeAttendanceDetailView(
            siteName: siteName,
            siteID: shop,
            deptName: deptName,
            deptID: dept,
            siteImage: site?.asset,
            employee: AttendanceEmployee(employeeCode: code, name: target.s('name'), department: target.s('dept')),
            initialMonth: month,
          ),
  );
}
