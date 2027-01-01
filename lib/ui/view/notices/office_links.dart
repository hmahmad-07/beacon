import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/hr_scope.dart';
import '../../../core/controllers/sales_period_controller.dart';
import '../../../core/models/Sales/sales_common.dart';
import '../../../core/utils/json_x.dart';
import '../dashboard/finance_module/finance_vouchers_view.dart';
import '../dashboard/hr_module/hr_attendance_view.dart';
import '../dashboard/hr_module/hr_person_view.dart';
import '../dashboard/sales/sales_activity_view.dart';
import '../dashboard/purchase_module/purchase_lists.dart';
import '../dashboard/stock_module/stock_item_view.dart';
import '../dashboard/stock_module/stock_moves_view.dart';
import '../dashboard/vehicle_module/vehicles_view.dart';

/// The last screen a Sales, Inventory, HR or Finance notification is about, without
/// asking for a site first. Its "target" says which one (the server's
/// scripts/erp_notices.py). Null when an old notification does not say it.
Widget? officePage(BuildContext context, J notice) {
  final target = notice.j('target');
  final day = DateTime.tryParse(target.s('date') ?? '');
  return switch (notice.s('link')) {
    'sales' => _sales(context, notice, target, day),
    'inventory' => _stock(target, day),
    'hr' => _attendance(target, day),
    'finance' => _books(target, day),
    'vehicles' => _trips(target, day),
    'purchasing' => _orders(target, day),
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

/// One document opens that document; more open the day, only of the store
/// when they are all of one. An old notification may name only an item.
Widget _stock(J target, DateTime? day) {
  final scope = StoreScope(month: day);
  if (target.has('doc')) {
    return stockDocumentPage(scope, J({'doc': target.s('doc'), 'no': target.s('doc')!.split('|').elementAtOrNull(1)}));
  }
  if (target.has('item_id')) {
    return stockItemPage(scope, J({'id': target.s('item_id'), 'name': target.s('item')}));
  }
  final store = target.s('store_id');
  if (store != null) {
    scope
      ..sites = [(store, target.s('store') ?? '')]
      ..site = store;
  }
  return day == null ? stockDaysPage(scope) : stockDayPage(scope, day);
}

/// One voucher opens that voucher; more open their day, of the business when
/// they are all of one.
Widget _books(J target, DateTime? day) {
  final scope = FinanceScope(month: day, site: target.s('business'));
  final voucher = target.s('voucher');
  if (voucher != null) return financeVoucherPage(scope, voucher);
  return day == null ? financeVouchersPage(scope) : financeDayPage(scope, day);
}

/// One order opens that order; more open the orders of the month.
Widget _orders(J target, DateTime? day) {
  final no = target.s('order');
  if (no == null) return purchaseOrdersPage(PurchaseScope(month: day, site: target.s('business')));
  return stockRecordPage(
    StoreScope(month: day),
    'purchase_orders',
    J({'no': no, 'date': target.s('date'), 'amount': target.n('amount')}),
    title: plainName(target.s('supplier') ?? 'Purchase order'),
    note: 'ordered',
  );
}

/// One trip opens that trip; more open the day of their site.
Widget? _trips(J target, DateTime? day) {
  final scope = VehicleScope(month: day, site: target.s('site'));
  final trip = target.s('trip');
  if (trip != null) return vehicleTripPage(scope, trip);
  return day == null ? null : vehicleDayPage(scope, day);
}

/// One person opens the person; more open the day of their site, or of all
/// sites when it does not say one.
Widget _attendance(J target, DateTime? day) {
  final scope = HrScope(month: day, site: target.s('shop_id'));
  final code = target.s('employee');
  if (code != null) return hrPersonPage(scope, code);
  return day == null ? hrAttendancePage(scope) : hrDayPage(scope, day);
}
