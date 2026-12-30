import 'package:flutter/cupertino.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/services/push_service.dart';
import 'package:beacon/core/utils/json_x.dart';
import 'package:beacon/ui/view/corpguard/device_view.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/fieldflo/visit_view.dart';
import 'package:beacon/ui/view/notices/notice_links.dart';
import 'package:beacon/ui/view/notices/notifications_view.dart';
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

  testWidgets('a swipe shows Delete, a tap on it deletes, and clear all', (tester) async {
    final servers = await open(tester, const NotificationsView());
    expect(find.text('Delete'), findsNothing);
    await tester.drag(find.text('RTH office phone'), const Offset(-360, 0));
    await settle(tester);
    // The swipe alone deletes nothing, and a tap on the row closes it again.
    expect(find.text('RTH office phone'), findsOneWidget);
    expect(servers.changes, isEmpty);
    await tester.tapAt(tester.getCenter(find.text('RTH office phone')) + const Offset(60, 0));
    await settle(tester);
    expect(find.text('Delete'), findsNothing);
    expect(servers.changes, isEmpty);
    for (final title in ['RTH office phone', 'Hamza Tariq booked an order']) {
      await tester.drag(find.text(title), const Offset(-360, 0));
      await settle(tester);
      await tester.tap(find.text('Delete'));
      await settle(tester);
      expect(find.text(title), findsNothing);
    }
    expect(servers.changes, ['DELETE /notifications/8 null', 'DELETE /notifications/9 null']);
    servers.changes.clear();
    await tester.tap(find.text('Clear all'));
    await settle(tester);
    await tester.tap(find.text('Clear all').last);
    await settle(tester);
    expect(servers.changes, ['DELETE /notifications null']);
    await close(tester);
  });

  testWidgets('while the app is open a banner shows, and a tap opens the list', (tester) async {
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
    // The list first; from there the phone itself.
    expect(find.byType(NotificationsView), findsOneWidget);
    openNotices();
    await settle(tester);
    expect(find.byType(NotificationsView), findsOneWidget);
    await tester.tap(find.text('RTH office phone'));
    await settle(tester);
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
    expect(find.byType(CupertinoSwitch), findsOneWidget);
    expect(find.text('Allow'), findsNothing);
    await tester.tap(find.byType(CupertinoSwitch));
    await settle(tester);
    expect(PushService.testState, PushState.off);
    expect(find.textContaining('are off for this phone'), findsOneWidget);
    expect(find.text('Hamza Tariq booked an order'), findsOneWidget);
    await tester.tap(find.byType(CupertinoSwitch));
    await settle(tester);
    expect(PushService.testState, PushState.on);
    await close(tester);
  });

  testWidgets('not allowed by the phone: "Allow" asks, then the switch is there', (tester) async {
    await open(tester);
    PushService.testState = PushState.notAllowed;
    await tester.tap(find.byType(NoticeBell));
    await settle(tester);
    expect(find.byType(CupertinoSwitch), findsNothing);
    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(PushService.testState, PushState.on);
    expect(find.byType(CupertinoSwitch), findsOneWidget);
    await close(tester);
  });
}
