import 'package:flutter/cupertino.dart';
import 'package:beacon/core/constants/constants.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/core/network/parc_api.dart';
import 'package:beacon/ui/view/dashboard/hr_module/hr_hub_view.dart';
import 'package:beacon/ui/view/dashboard/sales/sales_home_view.dart';
import 'package:beacon/ui/view/auth/login_view.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/fieldflo/fieldflo_views.dart';
import 'package:beacon/ui/view/people/people_view.dart';
import 'package:beacon/ui/view/privacy/privacy_policy_view.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// One login, of the unified backend, for the whole app: it says who gets in and
/// which modules they see, and the admin server gets the same token.
void main() {
  setUpAll(loadFonts);

  Future<void> signIn(WidgetTester tester, String code) async {
    await tester.enterText(find.byType(EditableText).at(0), code);
    await tester.enterText(find.byType(EditableText).at(1), 'secret-1');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await settle(tester);
  }

  Future<FakeServers> open(WidgetTester tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    await pumpApp(tester, const LoginView(), ParcSession());
    return servers;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  testWidgets('one login opens every module', (tester) async {
    final servers = await open(tester);
    await signIn(tester, '100');
    expect(find.byType(HomeView), findsOneWidget);
    expect(ParcApi.token, 'test-token');
    expect(Constants.name, 'Demo Admin');
    expect(find.text('Other modules'), findsOneWidget);
    expect(servers.asked.where((u) => u.path.contains('login')), hasLength(1));
    await tester.tap(find.text('HR'));
    await settle(tester);
    expect(find.byType(HrHubView), findsOneWidget);
    expect(servers.tokens, {'Bearer test-token'});
    AppRoutes.pop();
    await settle(tester);
    // Sales opens at once, without asking for a business.
    await tester.tap(find.text('Sales'));
    await settle(tester);
    expect(find.byType(SalesHomeView), findsOneWidget);
    await close(tester);
  });

  testWidgets('not allowed on the dashboard: the app stays closed', (tester) async {
    final servers = await open(tester);
    servers.parcAllowed = false;
    await signIn(tester, '100');
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
    expect(find.textContaining('not allowed to use the PARC app'), findsOneWidget);
    expect(Constants.token, isEmpty);
    expect(servers.asked, hasLength(1));
    await close(tester);
  });

  testWidgets('only the modules ticked on the dashboard show', (tester) async {
    final servers = await open(tester);
    servers.salesOnly = true;
    await signIn(tester, '100');
    expect(find.text('Sales'), findsOneWidget);
    expect(find.text('HR'), findsNothing);
    expect(find.text('Inventory'), findsNothing);
    expect(servers.asked.where((u) => u.path.endsWith('employees.php')), isEmpty);
    await close(tester);
  });

  testWidgets('the admin server refusing a good login does not sign out', (tester) async {
    final servers = await open(tester);
    servers.officeRefuses = true;
    await signIn(tester, '100');
    expect(find.byType(HomeView), findsOneWidget);
    await tester.tap(find.text('HR'));
    await settle(tester);
    expect(servers.asked.map((u) => u.path), contains('/api/v1/auth/check'));
    expect(find.text('Session expired'), findsNothing);
    expect(find.byType(HrHubView), findsOneWidget);
    await close(tester);
  });

  testWidgets('wrong password: stays on the form and says why', (tester) async {
    final servers = await open(tester)
      ..parcAccepts = false;
    await signIn(tester, '100');
    expect(find.byType(LoginView), findsOneWidget);
    expect(find.text('Code or password is incorrect.'), findsOneWidget);
    expect(servers.asked, hasLength(1));
    await close(tester);
  });

  testWidgets('access turned off: the app says the login ended', (tester) async {
    final servers = await open(tester);
    await signIn(tester, '100');
    servers.parcEnded = true;
    await tester.tap(find.text('CorpGuard').last);
    await settle(tester);
    expect(find.text('Session expired'), findsOneWidget);
    await close(tester);
  });

  testWidgets('every page starts below the status bar', (tester) async {
    await open(tester);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    await signIn(tester, '100');
    for (final page in [const VisitsView(), const PeopleView(), const PrivacyPolicyView()]) {
      AppRoutes.push(page);
      await settle(tester);
      final back = find.byTooltip('Back').last;
      expect(tester.getTopLeft(back).dy, greaterThanOrEqualTo(47), reason: '$page');
      AppRoutes.pop();
      await settle(tester);
    }
    await close(tester);
  });

  testWidgets('allowed in the app but without any section', (tester) async {
    final servers = await open(tester);
    servers.noSections = true;
    await signIn(tester, '100');
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.textContaining('Super Admin gives you access'), findsOneWidget);
    expect(find.text('FieldFlo'), findsNothing);
    expect(find.text('Inventory'), findsNothing);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('filters reach the server', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await pumpApp(tester, const VisitsView(), session);
    await tester.tap(find.text('Yesterday'));
    await settle(tester);
    await tester.tap(find.byIcon(CupertinoIcons.slider_horizontal_3));
    await settle(tester);
    await tester.tap(find.text('Paani'));
    await settle(tester);
    await tester.tap(find.text('Show results'));
    await settle(tester);
    await tester.enterText(find.byType(EditableText), 'madina');
    await settle(tester);
    expect(servers.asked.last.queryParameters, {'range': 'yesterday', 'site': '2', 'q': 'madina'});
    await close(tester);
  });
}
