import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/services/push_service.dart';
import 'package:beacon/core/utils/json_x.dart';
import 'package:beacon/ui/view/corpguard/device_view.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/fieldflo/visit_view.dart';
import 'package:beacon/ui/view/notices/notice_links.dart';
import 'package:beacon/ui/view/notices/notifications_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// The bell, the list (read, delete, clear), the banner and where a tap leads.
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
    expect(find.text('RTH office phone'), findsOneWidget);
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

  testWidgets('delete by swipe and by button, and clear all', (tester) async {
    final servers = await open(tester, const NotificationsView());
    await tester.drag(find.text('RTH office phone'), const Offset(-360, 0));
    await settle(tester);
    expect(find.text('RTH office phone'), findsNothing);
    await tester.tap(find.byTooltip('Delete').first);
    await settle(tester);
    expect(find.text('Hamza Tariq booked an order'), findsNothing);
    expect(servers.changes, ['DELETE /notifications/8 null', 'DELETE /notifications/9 null']);
    servers.changes.clear();
    await tester.tap(find.text('Clear all'));
    await settle(tester);
    await tester.tap(find.text('Clear all').last);
    await settle(tester);
    expect(servers.changes, ['DELETE /notifications null']);
    await close(tester);
  });

  testWidgets('while the app is open a banner shows, and a tap opens it', (tester) async {
    await open(tester);
    NoticeBanner.show(
      const J({'id': '8', 'kind': 'cg_alert', 'link': 'device', 'link_id': '5', 'link_date': ''}),
      'Phone alert',
      'USB debugging was turned on',
    );
    await settle(tester);
    expect(find.text('Phone alert'), findsOneWidget);
    await tester.tap(find.text('Phone alert'));
    await settle(tester);
    expect(find.text('Phone alert'), findsNothing);
    expect(find.byType(DeviceView), findsOneWidget);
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

  testWidgets('one switch turns this phone off and on', (tester) async {
    await open(tester, const NotificationsView());
    expect(find.byType(Switch), findsOneWidget);
    expect(find.text('Allow'), findsNothing);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(PushService.testState, PushState.off);
    expect(find.text('Off. You still see them here'), findsOneWidget);
    expect(find.text('Hamza Tariq booked an order'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await settle(tester);
    expect(PushService.testState, PushState.on);
    await close(tester);
  });

  testWidgets('not allowed by the phone: "Allow" asks, then the switch is there', (tester) async {
    await open(tester);
    PushService.testState = PushState.notAllowed;
    await tester.tap(find.byType(NoticeBell));
    await settle(tester);
    expect(find.byType(Switch), findsNothing);
    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(PushService.testState, PushState.on);
    expect(find.byType(Switch), findsOneWidget);
    await close(tester);
  });
}
