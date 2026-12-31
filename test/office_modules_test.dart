import 'package:beacon/ui/view/dashboard/sales/sales_reports.dart';
import 'package:beacon/core/controllers/sales_controller.dart';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_ui.dart';
import 'package:beacon/core/utils/json_x.dart';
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
import 'package:beacon/ui/view/dashboard/sales/sales_activity_view.dart';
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
    'sales': (Scaffold(body: wrap(SalesHubView(business: AppProject.paani))), 'Money and orders'),
    'inventory': (
      Scaffold(
        body: InventoryHubView(siteName: 'All sites', accentColor: AppColor.inventory),
      ),
      "Today's activity",
    ),
    'hr departments': (
      Scaffold(
        body: DepartmentGrid(
          module: AppModule.hr,
          shop: Shop(
            shopId: id,
            shopName: site,
            departments: [Department(departmentId: 1, departmentName: dept)],
          ),
          accentColor: AppColor.paani,
        ),
      ),
      dept,
    ),
    'sales dashboard': (
      wrap(const SalesDashboardScreen(business: SalesBusiness.paani, filters: filters)),
      'Best clients',
    ),
    'sales activity': (wrap(const SalesActivityScreen(business: SalesBusiness.paani, filters: filters)), 'Every day'),
    'sales day': (
      wrap(SalesDayScreen(business: SalesBusiness.cc, day: DateTime(2026, 12, 31))),
      'Rabia Trust Hospital',
    ),
    'sales outlets': (
      wrap(const SalesOutletsScreen(business: SalesBusiness.cc, filters: filters)),
      'CC TUCK SHOP',
    ),
    'sales bill': (
      SalesDayScreen(business: SalesBusiness.cc, day: DateTime(2026, 12, 31), billNo: '10452'),
      'All bills of this day',
    ),
    'sales products': (salesProductsPage(SalesBusiness.paani), 'WATER BOTTLE'),
    'sales invoices': (salesInvoicesPage(SalesBusiness.paani), 'Invoice 1418'),
    'sales balances': (salesBalancesPage(SalesBusiness.cc), 'Serena Hotel'),
    'sales ledger': (salesLedgerPage(SalesBusiness.cc, 'CUS-0240', 'Carrefour'), 'Bank receipt voucher 88'),
    'sales orders': (salesOrdersPage(SalesBusiness.paani), 'Order 60'),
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

  testWidgets('a month, its days and a day with its bills', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Uri last(String file) => servers.asked.lastWhere((u) => u.path.endsWith(file));
    await pumpApp(tester, Scaffold(body: wrap(SalesHubView(business: AppProject.corporateCanteen))), ParcSession());
    expect(last('sales_cc_activity.php').queryParameters['per_page'], '1');
    final month = last('sales_cc_dashboard.php').queryParameters['month'];
    await tester.tap(find.byIcon(CupertinoIcons.chevron_left));
    await settle(tester);
    for (final file in ['sales_cc_dashboard.php', 'sales_cc_activity.php']) {
      expect(last(file).queryParameters['month'], isNot(month));
    }
    expect(find.textContaining('not marked as sales'), findsNothing); // the dashboard sample has none
    await tester.scrollUntilVisible(find.text('Tuesday').first, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Tuesday').first);
    await settle(tester);
    expect(find.byType(SalesDayScreen), findsOneWidget);
    expect(last('sales_cc_activity.php').queryParameters['date'], '2026-12-29');
    expect(find.textContaining('PKR 1,200 is on bills that are not marked'), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.chevron_left).last);
    await settle(tester);
    expect(last('sales_cc_activity.php').queryParameters['date'], '2026-12-28');
    await tester.scrollUntilVisible(find.text('2 products'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('2 products'));
    await settle(tester);
    expect(find.text('LUNCH BOX STANDARD'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('an outlet and a person have their own days and bills', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> asked() =>
        servers.asked.lastWhere((u) => u.path.endsWith('sales_cc_activity.php')).queryParameters;
    await pumpApp(tester, Scaffold(body: wrap(SalesHubView(business: AppProject.corporateCanteen))), ParcSession());
    await tester.scrollUntilVisible(find.text('Outlets'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Outlets'));
    await settle(tester);
    await tester.tap(find.text('Outlets'));
    await settle(tester);
    final outlet = find.text('CC TUCK SHOP');
    await tester.scrollUntilVisible(outlet, 200, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(outlet);
    await settle(tester);
    await tester.tap(outlet);
    await settle(tester);
    expect(asked()['shop_id'], 'POS-0008');
    final day = find.text('29').last;
    await tester.scrollUntilVisible(day, 200, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(day);
    await settle(tester);
    await tester.tap(day);
    await settle(tester);
    expect((asked()['shop_id'], asked()['date']), ('POS-0008', '2026-12-29'));
    await tester.tap(find.byIcon(CupertinoIcons.chevron_left).last);
    await settle(tester);
    expect((asked()['shop_id'], asked()['date']), ('POS-0008', '2026-12-28'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('an invoice, a search and every PDF', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> asked(String f) => servers.asked.lastWhere((u) => u.path.endsWith(f)).queryParameters;
    await pumpApp(tester, salesInvoicesPage(SalesBusiness.paani), ParcSession());
    await tester.scrollUntilVisible(find.text('Serena Hotel'), 100, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Serena Hotel'));
    await settle(tester);
    await tester.tap(find.text('Serena Hotel'));
    await settle(tester);
    expect(asked('sales_paani_invoices.php')['invoice_no'], '1417');
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    await pumpApp(tester, salesBalancesPage(SalesBusiness.cc), ParcSession());
    await tester.enterText(find.byType(CupertinoSearchTextField), 'serena');
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(asked('sales_cc_balances.php')['q'], 'serena');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));

    await tester.runAsync(() async {
      const p = SalesBusiness.paani;
      final all = await SalesController(business: p).fetchAll('balances', filters.toQuery());
      final reports = {
        'report': await salesReportPdf(p, filters),
        'bills': await salesBillsPdf(p, SalesFilters(date: DateTime(2026, 12, 31))),
        'clients': await salesClientsPdf(p, filters, 'internal_clients', 'Internal clients'),
        for (final page in [
          salesProductsPage(p),
          salesInvoicesPage(p),
          salesBalancesPage(p),
          salesLedgerPage(p, 'CUS-0240', 'Carrefour'),
          salesOrdersPage(p),
        ].cast<SalesReportPage>())
          page.title: page.pdf(
            page.report == 'balances'
                ? J.of(all)
                : J.of(await SalesController(business: p).fetchAll(page.report, const {})),
            'December 2026',
          ),
      };
      final out = Platform.environment['PDF_OUT'];
      for (final MapEntry(:key, :value) in reports.entries) {
        final file = await value.build();
        expect(String.fromCharCodes(file.take(5)), '%PDF-');
        if (out != null) File('$out/$key.pdf').writeAsBytesSync(file);
      }
    });
    expect(asked('sales_paani_products.php')['per_page'], '100');
  });

  test('what a period is compared with', () {
    String before(String from, String to) =>
        salesBeforeLabel(SalesComparison.fromJson({'previous_from': from, 'previous_to': to}));
    expect(before('2026-11-01', '2026-11-30'), 'November');
    expect(before('2026-11-01', '2026-11-15'), '1–15 Nov');
    expect(before('2026-12-30', '2026-12-30'), '30 Dec 2026');
    expect(salesBeforeLabel(const SalesComparison()), 'the period before');
  });

  test('the period before and after', () {
    String? label(SalesFilters f, int by) {
      final next = salesPeriodStep(f, by);
      return next == null ? null : salesPeriodLabel(next);
    }

    expect(label(const SalesFilters(month: 1, year: 2026), -1), 'December 2025');
    expect(label(SalesFilters(date: DateTime(2026, 3)), -1), '28 Feb 2026');
    final week = SalesFilters(dateFrom: DateTime(2026, 3, 8), dateTo: DateTime(2026, 3, 14));
    expect(label(week, -1), '01 Mar – 07 Mar 2026');
    expect(label(week, 1), '15 Mar – 21 Mar 2026');
    expect(salesPeriodStep(SalesFilters(date: pkToday()), 1), isNull);
  });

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
