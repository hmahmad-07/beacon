import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/core/controllers/hr_scope.dart';
import 'package:beacon/ui/view/dashboard/finance_module/finance_accounts_view.dart';
import 'package:beacon/ui/view/dashboard/finance_module/finance_aging_view.dart';
import 'package:beacon/ui/view/dashboard/finance_module/finance_hub_view.dart';
import 'package:beacon/ui/view/dashboard/finance_module/finance_profit_view.dart';
import 'package:beacon/ui/view/dashboard/finance_module/finance_vouchers_view.dart';
import 'package:beacon/ui/view/dashboard/hr_module/hr_attendance_view.dart';
import 'package:beacon/ui/view/dashboard/hr_module/hr_hub_view.dart';
import 'package:beacon/ui/view/dashboard/hr_module/hr_lists.dart';
import 'package:beacon/ui/view/dashboard/hr_module/hr_person_view.dart';
import 'package:beacon/ui/view/dashboard/hr_module/hr_salary_view.dart';
import 'package:beacon/ui/view/dashboard/stock_module/stock_hub_view.dart';
import 'package:beacon/ui/view/dashboard/stock_module/stock_item_view.dart';
import 'package:beacon/ui/view/dashboard/stock_module/stock_lists.dart';
import 'package:beacon/ui/view/dashboard/stock_module/stock_moves_view.dart';
import 'package:beacon/ui/view/dashboard/purchase_module/purchase_hub_view.dart';
import 'package:beacon/ui/view/dashboard/purchase_module/purchase_lists.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_reports.dart';
import 'package:beacon/ui/view/dashboard/vehicle_module/vehicles_view.dart';
import 'package:beacon/core/controllers/sales_controller.dart';
import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_ui.dart';
import 'package:beacon/core/utils/json_x.dart';
import 'package:beacon/core/network/parc_api.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/models/Sales/sales_common.dart';
import 'package:beacon/core/models/project_model.dart';
import 'package:beacon/core/resources/resources.dart';
import 'package:beacon/ui/components/site_design.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_activity_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_client_detail_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_clients_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_dashboard_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_home_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_hub_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_salespersons_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// HR, Sales, Inventory and Finance in the shared design, with sample answers
/// of the admin server: data on screen and nothing out of its place.
void main() {
  setUpAll(loadFonts);

  const id = 'POS-0003';
  final hr = HrScope(month: DateTime(2026, 12));
  const filters = SalesFilters(month: 12, year: 2026);
  Widget wrap(Widget child, [Color? accent]) => SiteScope.wrap(accent: accent ?? AppColor.paani, child: child);
  final books = FinanceScope(month: DateTime(2026, 12));
  final november = FinanceScope(month: DateTime(2026, 11));
  final stock = StoreScope(month: DateTime(2026, 12));

  final screens = <String, (Widget, String)>{
    'hr': (const HrHubView(), 'Salary of November 2026'),
    'hr of a site': (const HrHubView(site: id), 'People at work'),
    'hr attendance': (hrAttendancePage(hr), 'Most absent'),
    'hr day': (hrDayPage(hr, DateTime(2026, 12, 31)), 'Hamza Tariq'),
    'hr place of a day': (
      hrPlacePage(hr, const J({'site': 'POS-0010', 'name': 'RABIA TRUST HOSPITAL'}), day: DateTime(2026, 12, 31)),
      'Who was here',
    ),
    'hr place of a month': (hrPlacePage(hr, const J({'site': 'POS-0002', 'name': 'CC'})), 'Most days first'),
    'hr salary': (hrSalaryPage(HrScope(month: DateTime(2026, 11))), 'How it adds up'),
    'hr person days': (hrPersonDaysPage(hr, '138'), 'Every day'),
    'hr person': (hrPersonPage(hr, '138'), 'Date of birth'),
    'hr people': (hrPeoplePage(hr), 'Departments'),
    'hr moves': (hrMovesPage(hr), '+5'),
    'hr leaves': (hrLeavesPage(hr), 'Who was on leave'),
    for (final kind in ['advances', 'increments', 'settlements', 'chargesheets', 'encashments'])
      'hr $kind': (hrRecordsPage(hr, kind), 'Newest first'),
    'sales of all': (const SalesHomeView(), 'Every day'),
    'sales': (Scaffold(body: wrap(SalesHubView(business: AppProject.paani))), 'Money and orders'),
    'inventory': (const StockHubView(), 'Latest movements'),
    'sales dashboard': (
      wrap(const SalesDashboardScreen(business: SalesBusiness.paani, filters: filters)),
      'Best clients',
    ),
    'sales activity': (wrap(const SalesActivityScreen(business: SalesBusiness.paani, filters: filters)), 'Every day'),
    'sales day': (
      wrap(SalesDayScreen(business: SalesBusiness.cc, day: DateTime(2026, 12, 31))),
      'Rabia Trust Hospital',
    ),
    'sales outlets': (wrap(const SalesOutletsScreen(business: SalesBusiness.cc, filters: filters)), 'CC TUCK SHOP'),
    'sales bill': (
      SalesDayScreen(business: SalesBusiness.cc, day: DateTime(2026, 12, 31), billNo: '10452'),
      'All bills of this day',
    ),
    'sales products': (salesProductsPage(SalesBusiness.paani), 'WATER BOTTLE'),
    'sales invoices': (salesInvoicesPage(SalesBusiness.paani), 'Invoice 1418'),
    'sales ledger, before': (salesLedgerPage(SalesBusiness.cc, 'CUS-0240', 'Carrefour'), 'Earlier entries'),
    'sales balances': (salesBalancesPage(SalesBusiness.cc), 'Serena Hotel'),
    'sales ledger': (salesLedgerPage(SalesBusiness.cc, 'CUS-0240', 'Carrefour'), 'Bank receipt voucher 88'),
    'sales orders': (salesOrdersPage(SalesBusiness.paani), 'Order 60'),
    'sales rates': (salesRatesPage(SalesBusiness.cc), 'Latest changes'),
    'sales rates waiting': (salesWaitingRatesPage(SalesBusiness.cc), 'Newest first'),
    'sales rate changes': (salesRateChangesPage(SalesBusiness.cc), 'Went down'),
    'sales rates of a client': (
      salesClientRatesPage(SalesBusiness.cc, 'CUS-2', 'Rabia Trust Hospital'),
      'What changed',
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
    'stock balance': (stockBalancePage(stock), 'What it is'),
    'stock of a type': (stockBalancePage(stock, type: 'RAW MATERIAL'), 'Items, highest value first'),
    'stock check': (stockCheckPage(stock), 'Items below zero'.toUpperCase()),
    'stock expiry': (stockExpiryPage(stock), 'Expired'),
    'stock days': (stockDaysPage(stock), 'Every day'),
    'stock day': (stockDayPage(stock, DateTime(2026, 12, 28)), 'Moved between stores'),
    'stock document': (stockDocumentPage(stock, const J({'doc': 'P|181|2026-12-30|2', 'no': '181'})), '4 lines'),
    'stock bought': (stockFlowPage(stock, 'bought'), 'Suppliers'),
    'stock used': (stockFlowPage(stock, 'used'), 'How it went out'),
    'stock item': (stockItemPage(stock, const J({'id': '3', 'name': 'PET BOTTLE 500ML'})), 'Where it is'),
    for (final kind in [
      'purchase_orders',
      'demands',
      'requests',
      'production',
      'transfers',
      'supplier_returns',
      'counts',
    ])
      'stock $kind': (stockRecordsPage(stock, kind), 'Newest first'),
    'finance': (const FinanceHubView(), 'Latest vouchers'),
    'finance money': (financeMoneyPage(books), 'Paid for'),
    'finance profit': (financeProfitPage(november), 'Profit, month by month'),
    'finance year': (financeProfitPage(november, year: true), 'Other'),
    'finance profit, too old': (financeProfitPage(FinanceScope(month: DateTime(2026, 3))), 'Profit and loss'),
    'finance head': (financeHeadPage(november, const J({'code': '08010000000', 'name': 'SALARIES'})), 'Accounts'),
    'finance account': (
      financeAccountPage(november, const J({'code': '08010020001', 'name': 'SALARIES'})),
      'Newest first',
    ),
    for (final kind in ['clients', 'suppliers', 'advances'])
      'finance $kind': (financePartiesPage(books, kind), 'Search a name'),
    for (final kind in ['clients', 'suppliers'])
      'finance age $kind': (financeAgingPage(books, kind), 'Older than 90 days'),
    'finance age of one group': (
      financeAgingPage(books, 'clients', group: ('d60', '31 to 60 days')),
      'Highest amount first',
    ),
    'finance ledger': (
      financeLedgerPage(books, const J({'code': '01010030001', 'name': 'PLANT AND MACHINERY'})),
      'Month by month',
    ),
    'finance position': (financePositionPage(books), 'Where it comes from'),
    'finance trial': (financeTrialPage(books), 'Search an account or code'),
    'finance ledgers': (financeLedgersPage(books), 'Of an account'),
    'finance vouchers': (financeVouchersPage(books), 'Kinds of voucher'),
    'finance day': (financeDayPage(books, DateTime(2026, 12, 24)), 'Vouchers of a day'),
    'purchasing': (const PurchaseHubView(), 'What became dearer'),
    'purchasing suppliers': (purchaseSuppliersPage(PurchaseScope()), 'Highest first'),
    'purchasing supplier': (
      purchaseSupplierPage(PurchaseScope(), const J({'id': 'SUP-2', 'name': 'MADINA POULTRY'})),
      'Others were cheaper',
    ),
    'purchasing prices': (purchasePricesPage(PurchaseScope()), 'Cheaper, highest saving first'),
    'purchasing item': (
      purchaseItemPage(PurchaseScope(), const J({'id': '2', 'name': 'CHICKEN BONELESS'})),
      'Last purchases',
    ),
    'purchasing orders': (purchaseOrdersPage(PurchaseScope()), 'Asked for, not ordered'),
    'purchasing quotes': (purchaseQuotesPage(PurchaseScope()), 'One price only, highest first'),
    'vehicles': (const VehiclesHubView(), 'Drivers'),
    'vehicle trips': (vehicleTripsPage(VehicleScope()), 'Newest first'),
    'vehicle day': (vehicleDayPage(VehicleScope(), DateTime(2026, 12, 30)), 'Trips of a day'),
    'vehicle trip': (vehicleTripPage(VehicleScope(), '152'), 'Went to'),
    'finance voucher': (financeVoucherPage(books, '7'), 'To (debit)'),
  };

  testWidgets('every time in and out of a day, with its site', (tester) async {
    setSize(tester, const Size(390, 2400));
    useFakeServers();
    ParcApi.token = 'test-token';
    final day = pkToday();
    // The newest day of the sample is today, whenever this runs.
    final newest = officeFixtures['hr_person.php']['data']['attendance']['days'][0] as Map;
    final sampleDay = newest['date'];
    newest['date'] = isoDay(day);
    addTearDown(() => newest['date'] = sampleDay);
    await pumpApp(tester, hrDayPage(HrScope(), day), ParcSession());
    // In at CC, over to the hospital, and back at CC.
    expect(find.text('In 9:04 AM · 4 h 36 min'), findsOneWidget);
    expect(find.text('9:04 AM – 11:30 AM'), findsOneWidget);
    expect(find.text('11:50 AM – 2:00 PM'), findsOneWidget);
    expect(find.text('In 2:20 PM'), findsOneWidget);
    // Sent to two sites without a machine: where, and no missing check-out.
    expect(find.text('Beacon Pride and Amtex'), findsOneWidget);
    expect(find.text('Outdoor duty · 1 from other sites'), findsNWidgets(2));
    // The hospital is a place of the day, and written at his time there.
    expect(find.text('Rabia Trust Hospital'), findsNWidgets(2));
    await tester.tap(find.text('Rabia Trust Hospital').first);
    await settle(tester);
    expect(find.text('1 from other sites'), findsNothing);
    expect(find.text('From Corporate Canteen · 2 h 10 min'), findsOneWidget);
    expect(find.text('9:04 AM – 11:30 AM'), findsNothing); // that was at CC
    AppRoutes.back();
    await settle(tester);
    await tester.tap(find.text('Hamza Tariq').first);
    await settle(tester);
    expect(find.text('Daily attendance'), findsOneWidget);
    await tester.tap(find.text('See all').first);
    await settle(tester);
    expect(find.text('9:04 AM – 4:50 PM · 7 h 6 min'), findsOneWidget);
    expect(find.text('2:20 PM – 4:50 PM'), findsOneWidget);
    expect(find.text('Market Visit'), findsNWidgets(2)); // under "Where", and on its day
    expect(find.text('Came in'), findsOneWidget); // today is not worked out yet
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('how old the money of a client is, down to the voucher', (tester) async {
    setSize(tester, const Size(390, 2400));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> last(String file) =>
        servers.asked.lastWhere((u) => u.path.endsWith('finance_$file.php')).queryParameters;
    await pumpApp(tester, financeAgingPage(FinanceScope(), 'clients'), ParcSession());
    await tester.tap(find.text('Older than 90 days'));
    await settle(tester);
    // Only who has something that old.
    expect(find.text('Sitara Chemicals'), findsOneWidget);
    expect(find.text('Serena Hotel'), findsNothing);
    await tester.tap(find.text('Sitara Chemicals'));
    await settle(tester);
    expect(last('aging')['party'], 'CUS-91');
    expect(find.text('Last payment'), findsOneWidget);
    expect(find.textContaining('left of'), findsOneWidget);
    await tester.tap(find.text('Full ledger'));
    await settle(tester);
    expect(last('lines')['party'], 'CUS-91');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Purchasing: a dearer item, its supplier, a delivery and an order', (tester) async {
    setSize(tester, const Size(390, 3000));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> last(String file) =>
        servers.asked.lastWhere((u) => u.path.endsWith('$file.php')).queryParameters;
    Future<void> tap(Finder what) async {
      await Scrollable.ensureVisible(tester.element(what), alignment: .4);
      await settle(tester);
      await tester.tap(what);
      await settle(tester);
    }

    await pumpApp(tester, const PurchaseHubView(), ParcSession());
    expect(find.text('7.7% more than in November'), findsOneWidget);
    await tap(find.text('Corporate Canteen').first);
    expect(last('purchasing_overview')['business'], 'POS-0002');
    await tap(find.textContaining('was ').first);
    expect(last('purchasing_prices'), containsPair('business', 'POS-0002'));
    expect(last('purchasing_prices')['id'], isNotNull);
    await tap(find.text('Fresh Mandi Supply').first);
    expect(last('purchasing_suppliers')['party'], 'SUP-5');
    await tap(find.text('CC Store').first);
    // A delivery is Inventory's document, whatever business was chosen here.
    expect(last('inventory_document')['doc'], startsWith('P|'));
    AppRoutes.pop();
    AppRoutes.pop();
    AppRoutes.pop();
    await settle(tester);
    await tap(find.text('Orders'));
    await tap(find.text('City Packages').first);
    expect(last('inventory_document'), {'kind': 'purchase_orders', 'no': 'PO/182'});
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Vehicles: a site, a vehicle, another month and a trip', (tester) async {
    setSize(tester, const Size(390, 3000));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> last(String file) =>
        servers.asked.lastWhere((u) => u.path.endsWith('vehicles_$file.php')).queryParameters;
    await pumpApp(tester, const VehiclesHubView(), ParcSession());
    expect(find.text('Kilometres were written for 42 of 67 trips.'), findsOneWidget);
    await tester.tap(find.text('Paani.').first);
    await settle(tester);
    expect(last('overview')['site'], 'POS-0003');
    await tester.tap(find.text('27 trips · 4,529 bottles').first);
    await settle(tester);
    expect(last('trips')['vehicle'], 'VEH-0003');
    await tester.tap(find.text('November 2026'));
    await settle(tester);
    expect(last('trips')['month'], '2026-11');
    await tester.tap(find.textContaining('Muhammad Akram').first);
    await settle(tester);
    expect(last('trip')['id'], isNotNull);
    expect(find.text('Serena Hotel'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('cash without a business opens on its own, not all together', (tester) async {
    setSize(tester, const Size(390, 2400));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    await pumpApp(tester, financeMoneyPage(FinanceScope()), ParcSession());
    await tester.tap(find.textContaining('Other · in').first);
    await settle(tester);
    expect(servers.asked.lastWhere((u) => u.path.endsWith('finance_lines.php')).queryParameters['business'], '-');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('HR: a month, a site and a person', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> last(String file) =>
        servers.asked.lastWhere((u) => u.path.endsWith('hr_$file.php')).queryParameters;
    Future<void> tap(Finder what) async {
      await tester.scrollUntilVisible(what, 200, scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(tester.element(what), alignment: .4);
      await settle(tester);
      await tester.tap(what);
      await settle(tester);
    }

    await pumpApp(tester, const HrHubView(), ParcSession());
    expect(last('overview').containsKey('site'), isFalse);
    await tester.tap(find.text('Paani.'));
    await settle(tester);
    expect(last('overview')['site'], id);
    final month = last('overview')['month'];
    await tester.tap(find.byIcon(CupertinoIcons.chevron_left));
    await settle(tester);
    expect(last('overview')['month'], isNot(month));
    // The salary opens in the month that has one, for the site chosen.
    await tap(find.text('Total to pay'));
    expect(last('salary'), {'month': '2026-11', 'site': id});
    expect(find.textContaining('on two salary sheets of 15 November'), findsOneWidget);
    final apart = find.textContaining('mobile allowance PKR 12,500, maintenance allowance PKR 5,000');
    await tester.scrollUntilVisible(apart, 200, scrollable: find.byType(Scrollable).first);
    AppRoutes.pop();
    await settle(tester);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await settle(tester);
    await tap(find.text('Not in yet')); // on the card of today
    expect(last('attendance')['date'], isNotNull);
    await tester.enterText(find.byType(EditableText).last, 'sana');
    await settle(tester);
    expect(find.text('Ali Raza'), findsNothing);
    await tester.tap(find.text('Sana Iqbal'));
    await settle(tester);
    expect(last('person')['code'], '140');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Inventory: a store, an item, a day and an order', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> last(String file) =>
        servers.asked.lastWhere((u) => u.path.endsWith('inventory_$file.php')).queryParameters;
    Future<void> tap(Finder what) async {
      await tester.scrollUntilVisible(what, 200, scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(tester.element(what), alignment: .4);
      await settle(tester);
      await tester.tap(what);
      await settle(tester);
    }

    Future<void> back() async {
      AppRoutes.pop();
      await settle(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
      await settle(tester);
    }

    await pumpApp(tester, const StockHubView(), ParcSession());
    expect(last('overview').containsKey('store'), isFalse);
    await tester.tap(find.text('CC Store').first);
    await settle(tester);
    expect(last('overview')['store'], '2');
    await tap(find.text('Every item and its value'));
    expect(last('balance')['store'], '2');
    final show = find.text('Show more');
    await tester.scrollUntilVisible(show, 400, scrollable: find.byType(Scrollable).first, maxScrolls: 100);
    await back();
    await tap(find.text('In and out, every day'));
    expect(last('days')['month'], isNotNull);
    await tap(find.text('Every day'));
    await tap(find.textContaining('document').first);
    expect(last('days').containsKey('date'), isTrue);
    await back();
    await back();
    await tap(find.text('Purchase orders'));
    expect(last('records')['kind'], 'purchase_orders');
    await tap(find.textContaining('4 items').first);
    expect(last('document')['no'], startsWith('PO/'));
    expect(find.textContaining('received'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('Finance: a business, its last complete month, a client and a voucher', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    Map<String, String> last(String file) =>
        servers.asked.lastWhere((u) => u.path.endsWith('finance_$file.php')).queryParameters;
    Future<void> tap(Finder what) async {
      await tester.scrollUntilVisible(what, 200, scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(tester.element(what), alignment: .4);
      await settle(tester);
      await tester.tap(what);
      await settle(tester);
    }

    await pumpApp(tester, const FinanceHubView(), ParcSession());
    expect(last('overview').containsKey('business'), isFalse);
    await tester.tap(find.text('Corporate Canteen').first);
    await settle(tester);
    expect(last('overview')['business'], 'POS-0002');
    // The month still open has no profit; the last complete one opens.
    expect(find.textContaining('is not closed yet'), findsNothing); // further down
    await tap(find.text('Income and costs of a month'));
    expect(last('profit'), {'month': '2026-11', 'business': 'POS-0002'});
    expect(find.text('Gross profit'), findsOneWidget);
    expect(find.text('Other income and donations'), findsOneWidget);
    await tap(find.text('The year so far'));
    expect(last('profit')['span'], 'year');
    AppRoutes.pop();
    await settle(tester);
    AppRoutes.pop();
    await settle(tester);
    await tap(find.textContaining('is not closed yet'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
    await settle(tester);
    await tap(find.text('Debit and credit'));
    await tester.enterText(find.byType(EditableText).last, 'debtors');
    await settle(tester);
    expect(find.text('Cash In Hand'), findsNothing);
    await tap(find.text('Clients (debtors)'));
    // The whole ledger, not the month alone: a month may have no entry.
    expect(last('lines'), {'month': isA<String>(), 'business': 'POS-0002', 'code': '02030010001', 'span': 'ledger'});
    expect(find.text('Debit, 12 months'), findsOneWidget);
    await tap(find.text('November 2026'));
    expect(last('lines'), {'month': '2026-11', 'business': 'POS-0002', 'code': '02030010001'});
    AppRoutes.pop();
    await settle(tester);
    for (var i = 0; i < 2; i++) {
      AppRoutes.pop();
      await settle(tester);
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
    await settle(tester);
    await tap(find.text('Clients'));
    expect(last('parties')['kind'], 'clients');
    await tap(find.text('Sitara Chemicals'));
    expect(last('lines'), containsPair('party', 'CUS-91'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1100));
    await settle(tester);
    await tap(find.textContaining('Sale Of The Month').first);
    expect(last('vouchers').containsKey('id'), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  test('names of the ERP as people write them', () {
    for (final (erp, name) in [
      ('CC TUCK SHOP STORE', 'CC Tuck Shop Store'),
      ('RICE BASMATI 25KG', 'Rice Basmati 25KG'),
      ('CORPORATE OFFICE 24-D', 'Corporate Office 24-D'),
      ('PAANI STORE (PROD)', 'Paani Store (Prod)'),
      ('RTH EXECUTIVE OPD', 'RTH Executive OPD'),
      ('SALARIES, WAGES AND BENEFITS (ADMIN)', 'Salaries, Wages And Benefits (Admin)'),
      ('EOBI TO ADMIN STAFF', 'EOBI To Admin Staff'),
      ('RAW MATERIAL S&S', 'Raw Material S&S'),
      ('Al Fatah', 'Al Fatah'),
    ]) {
      expect(plainName(erp), name);
    }
  });

  testWidgets('Sales opens with all businesses, and one is chosen on the page', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    ParcApi.token = 'test-token';
    double net(String business) =>
        ((officeFixtures['sales_${business}_dashboard.php'] as Map)['data']['kpis']['sales_amount'] as num).toDouble();
    await pumpApp(tester, const SalesHomeView(), ParcSession());
    expect(find.text(salesPkr(net('cc') + net('paani'))), findsOneWidget);
    await tester.tap(find.text('Paani.').first);
    await settle(tester);
    expect(find.text(salesPkr(net('paani'))), findsOneWidget);
    final asked = servers.asked.length;
    await tester.tap(find.byIcon(CupertinoIcons.chevron_left));
    await settle(tester);
    // The month is one for all of them.
    final files = servers.asked.skip(asked).map((u) => u.path.split('/').last).toSet();
    expect(files, containsAll(['sales_cc_dashboard.php', 'sales_paani_dashboard.php']));
    await tester.tap(find.text('Corporate Canteen').first);
    await settle(tester);
    expect(find.text(salesPkr(net('cc'))), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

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
    await tester.scrollUntilVisible(find.text('Tuesday'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Tuesday').first);
    await settle(tester);
    await tester.tap(find.text('Tuesday').first);
    await settle(tester);
    expect(find.byType(SalesDayScreen), findsOneWidget);
    expect(last('sales_cc_activity.php').queryParameters['date'], '2026-12-29');
    expect(find.textContaining('PKR 1,200 of other bills'), findsOneWidget);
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
          salesRatesPage(p),
          salesRateChangesPage(p),
          salesWaitingRatesPage(p),
          salesClientRatesPage(p, 'CUS-2', 'Rabia Trust Hospital'),
        ].cast<SalesReportPage>())
          page.title: page.pdf(
            page.report == 'balances'
                ? J.of(all)
                : J.of(await SalesController(business: p).fetchAll(page.report, {...page.query, ...page.pdfQuery})),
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
    ('large tablet', Size(1032, 1376), 1.0),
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
        // Written for the CEO: nothing about where the data comes from.
        final erp = find.textContaining(RegExp(r'\bERP\b'));
        expect(erp, findsNothing);
        for (var i = 0; i < 20; i++) {
          await tester.dragFrom(Offset(size.width / 2, size.height * .7), const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 60));
          expect(erp, findsNothing);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    });
  }
}
