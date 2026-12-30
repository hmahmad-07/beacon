import 'package:beacon/core/network/parc_api.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/models/HR/attendance_report_model.dart';
import 'package:beacon/core/models/HR/department_salary_cost_model.dart';
import 'package:beacon/core/models/Sales/sales_common.dart';
import 'package:beacon/core/models/project_model.dart';
import 'package:beacon/core/resources/app_colors.dart';
import 'package:beacon/ui/components/site_design.dart';
import 'package:beacon/ui/view/dashboard/HR/attendance_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/budget_headcount_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/emp_salary_type_view.dart';
import 'package:beacon/ui/view/dashboard/HR/employee_attendance_detail_view.dart';
import 'package:beacon/ui/view/dashboard/HR/employee_salary_detail_view.dart';
import 'package:beacon/ui/view/dashboard/HR/headcount_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/hr_view.dart';
import 'package:beacon/ui/view/dashboard/HR/monthly_hr_report_view.dart';
import 'package:beacon/ui/view/dashboard/HR/salary_cost_report_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_dashboard_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_expiry_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_hub_view.dart';
import 'package:beacon/ui/view/dashboard/department_picker_view.dart';
import 'package:beacon/core/models/Employees/employes_model.dart';
import 'package:beacon/core/models/module_model.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_item_detail_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_items_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_stock_report_view.dart';
import 'package:beacon/ui/view/dashboard/WMS/inventory_stores_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_client_detail_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_clients_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_dashboard_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_hub_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_salespersons_view.dart';
import 'package:beacon/ui/view/shell/finance_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// HR, Sales, Inventory and Finance in the shared design, with sample answers
/// of the admin server: data on screen and nothing out of its place.
void main() {
  setUpAll(loadFonts);

  const site = 'Paani.', id = 'POS-0003', dept = 'Management', logo = 'assets/paani.png';
  const filters = SalesFilters(month: 12, year: 2026);
  Widget wrap(Widget child, [Color? accent]) => SiteScope.wrap(accent: accent ?? AppColor.paani, child: child);
  Widget store(Widget child) => wrap(child, AppColor.inventory);

  final screens = <String, (Widget, String)>{
    'hr': (
      HumanResourceView(siteName: site, siteID: id, deptName: dept, deptID: 1, clr: AppColor.paani, siteImage: logo),
      'Attendance',
    ),
    'hr attendance': (
      wrap(const AttendanceReportView(siteName: site, siteID: id, deptName: dept, deptID: 1, siteImage: logo)),
      'Hamza Tariq',
    ),
    'hr cost': (
      wrap(const SalaryCostReportView(siteName: site, siteID: id, deptName: dept, deptID: 1, siteImage: logo)),
      'Hamza Tariq',
    ),
    'hr types': (
      wrap(const EmpSalaryTypeView(siteName: site, siteID: id, deptName: dept, deptID: 1, siteImage: logo)),
      'Hamza Tariq',
    ),
    'hr headcount': (
      wrap(const HeadcountReportView(siteName: site, siteID: id, deptName: dept, deptID: 1, siteImage: logo)),
      'Headcount',
    ),
    'hr budget': (
      wrap(const BudgetHeadcountReportView(siteName: site, siteID: id, deptName: dept, deptID: 1, siteImage: logo)),
      'Budget vs Actual',
    ),
    'hr month': (
      wrap(const MonthlyHRReportView(siteName: site, siteID: id, deptName: dept, deptID: 1, siteImage: logo)),
      'New Joiners',
    ),
    'hr attendance of one': (
      wrap(
        EmployeeAttendanceDetailView(
          siteName: site,
          siteID: id,
          deptName: dept,
          deptID: 1,
          employee: AttendanceReportModel.fromJson(officeFixtures['report_attendance.php']).departmentEmployees!.first,
          initialMonth: DateTime(2026, 12),
          siteImage: logo,
        ),
      ),
      'Hamza Tariq',
    ),
    'hr salary of one': (
      wrap(
        EmployeeSalaryDetailView(
          siteName: site,
          deptName: dept,
          employee: SalaryCostEmployee.fromJson(officeFixtures['report_dept_cost.php']['department_employees'][0]),
          reportMonth: DateTime(2026, 12),
        ),
      ),
      'Hamza Tariq',
    ),
    'sales': (Scaffold(body: wrap(SalesHubView(business: AppProject.paani))), 'Paani: New sales bill'),
    'inventory': (
      Scaffold(body: InventoryHubView(siteName: 'All sites', accentColor: AppColor.inventory)),
      "Today's activity",
    ),
    'hr departments': (
      Scaffold(
        body: DepartmentGrid(
          module: AppModule.hr,
          shop: Shop(shopId: id, shopName: site, departments: [Department(departmentId: 1, departmentName: dept)]),
          accentColor: AppColor.paani,
        ),
      ),
      dept,
    ),
    'sales dashboard': (
      wrap(const SalesDashboardScreen(business: SalesBusiness.paani, filters: filters)),
      'Hamza Tariq',
    ),
    'sales clients': (
      wrap(const SalesClientsScreen(business: SalesBusiness.paani, filters: filters)),
      'Allied Hospital',
    ),
    'sales people': (
      wrap(const SalesSalespersonsScreen(business: SalesBusiness.paani, filters: filters)),
      'Hamza Tariq',
    ),
    'sales client': (
      wrap(
        const SalesClientDetailScreen(
          business: SalesBusiness.paani,
          filters: filters,
          clientId: '1',
          clientName: 'Allied Hospital',
          subtitle: 'External client',
        ),
      ),
      '19L BOTTLE',
    ),
    'stock dashboard': (store(InventoryDashboardView(accentColor: AppColor.inventory)), 'Rice Basmati'),
    'stock expiry': (store(InventoryExpiryView(accentColor: AppColor.inventory)), 'Rice Basmati'),
    'stock items': (store(InventoryItemsView(accentColor: AppColor.inventory)), 'Rice Basmati'),
    'stock report': (store(InventoryStockReportView(accentColor: AppColor.inventory)), 'Rice Basmati'),
    'stock stores': (store(InventoryStoresView(accentColor: AppColor.inventory)), 'Main Store'),
    'stock item': (
      store(InventoryItemDetailView(itemId: '1', itemName: 'Rice Basmati 25kg', accentColor: AppColor.inventory)),
      'Main Store',
    ),
    'finance': (const FinanceView(), 'Coming soon'),
  };

  for (final (name, size, scale) in const [
    ('small phone', Size(320, 640), 1.0),
    ('phone', Size(390, 844), 1.0),
    ('phone, larger text', Size(390, 844), 1.2),
    ('tablet', Size(800, 1200), 1.0),
  ]) {
    screens.forEach((title, screen) {
      testWidgets('$title on $name', (tester) async {
        setSize(tester, size);
        useFakeServers();
        ParcApi.token = 'test-token';
        await pumpApp(tester, screen.$1, ParcSession(), textScale: scale);
        for (var i = 0; i < 40 && find.textContaining(screen.$2).evaluate().isEmpty; i++) {
          await tester.dragFrom(Offset(size.width / 2, size.height * .7), const Offset(0, -260));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.textContaining(screen.$2), findsWidgets);
        for (var i = 0; i < 20; i++) {
          await tester.dragFrom(Offset(size.width / 2, size.height * .7), const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    });
  }
}
