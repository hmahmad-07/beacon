import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/hr_scope.dart';
import '../../../core/controllers/sales_period_controller.dart';
import '../../../core/models/Sales/sales_common.dart';
import '../../../core/resources/app_colors.dart';
import '../../../core/utils/json_x.dart';
import '../../components/site_design.dart';
import '../dashboard/WMS/inventory_dashboard_view.dart';
import '../dashboard/WMS/inventory_item_detail_view.dart';
import '../dashboard/hr_module/hr_attendance_view.dart';
import '../dashboard/hr_module/hr_person_view.dart';
import '../dashboard/sales/sales_activity_view.dart';

/// The last screen a Sales, Inventory or HR notification is about, without
/// asking for a site first. Its "target" says which one (the server's
/// scripts/erp_notices.py). Null when an old notification does not say it.
Widget? officePage(BuildContext context, J notice) {
  final target = notice.j('target');
  final day = DateTime.tryParse(target.s('date') ?? '');
  return switch (notice.s('link')) {
    'sales' => _sales(context, notice, target, day),
    'inventory' => _stock(target),
    'hr' => _attendance(target, day),
    _ => null,
  };
}

/// One bill opens that bill; more bills of a day open the day, only the
/// client's or the outlet's when they are all of one. Bills of several days
/// open the daily sales of the period.
Widget _sales(BuildContext context, J notice, J target, DateTime? day) {
  // Before targets, only the title said it: "Paani: New sales bill".
  final paani = target.has('business')
      ? target.s('business') == 'paani'
      : (notice.s('title') ?? '').startsWith('Paani');
  final business = paani ? SalesBusiness.paani : SalesBusiness.cc;
  if (day == null) {
    return SalesActivityScreen(business: business, filters: context.read<SalesPeriodController>().filters);
  }
  return SalesDayScreen(
    business: business,
    day: day,
    billNo: target.s('bill_no'),
    shopId: target.s('shop_id'),
    clientId: target.s('client_id'),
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

/// One person opens the person; more open the day of their site, or of all
/// sites when it does not say one.
Widget _attendance(J target, DateTime? day) {
  final scope = HrScope(month: day, site: target.s('shop_id'));
  final code = target.s('employee');
  if (code != null) return hrPersonPage(scope, code);
  return day == null ? hrAttendancePage(scope) : hrDayPage(scope, day);
}
