import 'package:beacon/ui/view/whatsapp/chat_view.dart';
import 'package:flutter/cupertino.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/services/push_service.dart';
import 'package:beacon/core/utils/json_x.dart';
import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_activity_view.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/fieldflo/visit_view.dart';
import 'package:beacon/ui/view/notices/notice_links.dart';
import 'package:beacon/ui/view/notices/notifications_view.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// The bell, the list (read, delete), the banner and where a tap leads.
void main() {
  setUpAll(loadFonts);

  Future<FakeServers> open(WidgetTester tester, [Widget page = const HomeView()]) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await pumpApp(tester, page, session);
    return servers;
  }

  Future<void> close(WidgetTester tester) async {
    NoticeBanner.hide();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  testWidgets('the bell shows the unread number and opens the list', (tester) async {
    await open(tester);
    expect(find.descendant(of: find.byType(NoticeBell), matching: find.text('3')), findsOneWidget);
    await tester.tap(find.byType(NoticeBell));
    await settle(tester);
    expect(find.byType(NotificationsView), findsOneWidget);
    expect(find.text('New customer: Hina Raza'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a tap marks it as read and opens the visit', (tester) async {
    final servers = await open(tester, const NotificationsView());
    await tester.tap(find.text('Hamza Tariq booked an order'));
    await settle(tester);
    expect(servers.changes, ['POST /notifications/read {"id":9}']);
    expect(find.byType(VisitView), findsOneWidget);
    await close(tester);
  });

  testWidgets('a notification says where it is from and has every record', (tester) async {
    await open(tester, const NotificationsView());
    expect(find.text('Paani · FieldFlo'), findsOneWidget);
    expect(find.text('Rabia Trust Hospital · WhatsApp'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Show all 5'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Allied Hospital'), findsOneWidget);
    expect(find.text('5 new sales bills'), findsOneWidget);
    expect(find.text('Bill 1412 · Paani 76 · by Sajid Mehmood'), findsOneWidget);
    expect(find.text('PKR 184,500'), findsOneWidget);
    expect(find.text('Serena Hotel'), findsNothing);
    await tester.ensureVisible(find.text('Show all 5'));
    await settle(tester);
    await tester.tap(find.text('Show all 5'));
    await settle(tester);
    // It opens the list and not the page behind the notification.
    expect(find.text('Serena Hotel'), findsOneWidget);
    expect(find.byType(NotificationsView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('"Mark all read" reads all of them at once', (tester) async {
    final servers = await open(tester);
    await tester.tap(find.byType(NoticeBell));
    await settle(tester);
    expect(find.text('3 unread'), findsOneWidget);
    await tester.tap(find.text('Mark all read'));
    await settle(tester);
    expect(servers.changes, ['POST /notifications/read {}']);
    expect(find.text('Mark all read'), findsNothing);
    await close(tester);
  });

  testWidgets('a swipe shows Delete, a tap on it deletes', (tester) async {
    final servers = await open(tester, const NotificationsView());
    expect(find.text('Delete'), findsNothing);
    await tester.drag(find.text('New customer: Hina Raza'), const Offset(-360, 0));
    await settle(tester);
    // The swipe alone deletes nothing, and a tap on the row closes it again.
    expect(find.text('New customer: Hina Raza'), findsOneWidget);
    expect(servers.changes, isEmpty);
    await tester.tapAt(tester.getCenter(find.text('New customer: Hina Raza')) + const Offset(60, 0));
    await settle(tester);
    expect(find.text('Delete'), findsNothing);
    expect(servers.changes, isEmpty);
    for (final title in ['New customer: Hina Raza', 'Hamza Tariq booked an order']) {
      await tester.drag(find.text(title), const Offset(-360, 0));
      await settle(tester);
      await tester.tap(find.text('Delete'));
      await settle(tester);
      expect(find.text(title), findsNothing);
    }
    expect(servers.changes, ['DELETE /notifications/8 null', 'DELETE /notifications/9 null']);
    expect(find.text('Clear all'), findsNothing);
    await close(tester);
  });

  testWidgets('while the app is open a banner shows, and a tap opens the list', (tester) async {
    await open(tester);
    NoticeBanner.show(
      const J({'id': '8', 'kind': 'wa_chat', 'link': 'wa_chat', 'link_id': '7', 'link_date': ''}),
      'Phone alert',
      'USB debugging was turned on',
    );
    await settle(tester);
    expect(find.text('Phone alert'), findsOneWidget);
    await tester.tap(find.text('Phone alert'));
    await settle(tester);
    expect(find.text('Phone alert'), findsNothing);
    // The list first; from there the phone itself.
    expect(find.byType(NotificationsView), findsOneWidget);
    openNotices();
    await settle(tester);
    expect(find.byType(NotificationsView), findsOneWidget);
    await tester.tap(find.text('New customer: Hina Raza'));
    await settle(tester);
    expect(find.byType(ChatView), findsOneWidget);
    await close(tester);
  });

  testWidgets('office notifications open the last screen, without a sheet', (tester) async {
    await open(tester);
    Future<void> go(Map<String, Object?> notice, Finder page) async {
      openNotice(J(Map.of(notice)));
      await settle(tester);
      expect(page, findsOneWidget);
      AppRoutes.pop();
      await settle(tester);
    }

    final sales = find.byType(SalesActivityScreen);
    await go({'link': 'sales', 'title': 'Paani: 5 new sales bills'}, sales);
    await go({
      'link': 'sales',
      'target': {'business': 'paani', 'client_id': null, 'date': '2026-12-30'},
    }, find.byType(SalesDayScreen));
    await go({
      'link': 'sales',
      'target': {
        'business': 'cc',
        'client_id': 'CUS-0588',
        'client': 'Allied Hospital',
        'bill_no': '10452',
        'shop_id': 'POS-0002',
        'date': '2026-12-30',
      },
    }, find.text('Bill 10452'));
    await go({'link': 'inventory'}, find.text('Daily movement'));
    await go({
      'link': 'inventory',
      'target': {'item_id': '3', 'item': 'RICE'},
    }, find.text('Where it is'));
    await go({
      'link': 'inventory',
      'target': {'doc': 'P|181|2026-12-30|2', 'store_id': '2', 'item_id': '3', 'date': '2026-12-30'},
    }, find.text('Document 181'));
    await go({
      'link': 'inventory',
      'target': {'store_id': '2', 'store': 'CC STORE', 'date': '2026-12-28'},
    }, find.text('Movement of a day'));
    await go({'link': 'finance'}, find.text('Vouchers'));
    await go({
      'link': 'finance',
      'target': {'voucher': '1041', 'business': 'POS-0002', 'date': '2026-12-24'},
    }, find.text('From (credit)'));
    await go({
      'link': 'finance',
      'target': {'business': 'POS-0002', 'date': '2026-12-24'},
    }, find.text('Vouchers of a day'));
    await go({'link': 'purchasing'}, find.text('Still to come'));
    await go({
      'link': 'purchasing',
      'target': {'order': 'PO/182', 'supplier': 'CITY PACKAGES', 'amount': '32760', 'date': '2026-12-31'},
    }, find.text('PKR 32,760'));
    await go({'link': 'vehicles'}, find.text('Latest trips'));
    await go({
      'link': 'vehicles',
      'target': {'trip': '152', 'site': 'POS-0003', 'date': '2026-12-29'},
    }, find.text('Went to'));
    await go({
      'link': 'vehicles',
      'target': {'site': 'POS-0003', 'date': '2026-12-30'},
    }, find.text('Trips of a day'));
    const shop = {'shop_id': 'POS-0003', 'shop': 'Paani', 'date': '2026-12-30'};
    await go({'link': 'hr', 'target': shop}, find.text('Attendance of a day'));
    await go({
      'link': 'hr',
      'target': {...shop, 'dept_id': 4, 'dept': 'Plant', 'employee': '138', 'name': 'Ali Raza'},
    }, find.text('How the salary adds up'));
    await close(tester);
  });

  testWidgets('the banner goes away by itself', (tester) async {
    await open(tester);
    NoticeBanner.show(const J({}), 'Phone alert', '');
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.text('Phone alert'), findsNothing);
    await close(tester);
  });

  testWidgets('there is no switch: only the phone decides', (tester) async {
    await open(tester, const NotificationsView());
    expect(find.byType(CupertinoSwitch), findsNothing);
    expect(find.text('Allow'), findsNothing);
    await close(tester);
  });

  testWidgets('without the permission the page asks again as it opens', (tester) async {
    await open(tester);
    PushService.testState = PushState.notAllowed;
    PushService.testAnswer = PushState.on;
    await tester.tap(find.byType(NoticeBell));
    await settle(tester);
    expect(PushService.testState, PushState.on);
    expect(find.text('Allow'), findsNothing);
    await close(tester);
  });

  testWidgets('refused again: the page keeps "Allow"', (tester) async {
    await open(tester);
    PushService.testState = PushService.testAnswer = PushState.notAllowed;
    await tester.tap(find.byType(NoticeBell));
    await settle(tester);
    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(PushService.testState, PushState.on);
    expect(find.text('Allow'), findsNothing);
    await close(tester);
  });
}
