import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/utils/json_x.dart';
import 'package:beacon/core/network/parc_api.dart';
import 'package:beacon/ui/parc/pdf_page.dart';
import 'package:beacon/ui/view/costing/costing_views.dart';
import 'package:beacon/ui/view/costing/costing_widgets.dart';
import 'package:beacon/ui/view/costing/dish_views.dart';
import 'package:beacon/ui/view/costing/quote_view.dart';
import 'package:beacon/ui/view/costing/rate_views.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/notices/notice_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// The Costing module: who sees it, the way through it and where its
/// notifications lead.
void main() {
  setUpAll(loadFonts);

  Future<FakeServers> open(WidgetTester tester, Widget page, {void Function(FakeServers s)? before}) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    before?.call(servers);
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await pumpApp(tester, page, session);
    return servers;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('Home has the tile and it opens Costing, then a quotation', (tester) async {
    await open(tester, const HomeView());
    await tester.ensureVisible(find.text('Costing').first);
    await settle(tester);
    await tester.tap(find.text('Costing').first);
    await settle(tester);
    expect(find.byType(CostingView), findsOneWidget);
    await tester.tap(find.text('With Finance').first);
    await settle(tester);
    expect(find.byType(QuotesView), findsOneWidget);
    await tester.tap(find.text('Sitara Chemicals'));
    await settle(tester);
    expect(find.byType(QuoteView), findsOneWidget);
    expect(find.text('Cost and margin'), findsOneWidget);
    await close(tester);
  });

  testWidgets('without the tick there is no tile and the costing site is not asked', (tester) async {
    final servers = await open(tester, const HomeView(), before: (s) => s.salesOnly = true);
    expect(find.text('Costing'), findsNothing);
    expect(servers.asked.where((u) => u.path.contains('/costing/')), isEmpty);
    await close(tester);
  });

  testWidgets('filters ask the server', (tester) async {
    final servers = await open(tester, const QuotesView());
    await tester.tap(find.text('Approved').first);
    await settle(tester);
    expect(servers.asked.last.queryParameters, {'status': 'approved'});
    await close(tester);
  });

  testWidgets('a PDF that does not come gives a message and can be tried again', (tester) async {
    await open(
      tester,
      PdfPage(title: 'Invoice', name: 'x.pdf', load: () => ParcApi.file('/costing/quotations/99/document.pdf')),
    );
    expect(find.text('Try again'), findsOneWidget);
    await close(tester);
  });

  testWidgets('each notification opens its own screen', (tester) async {
    await open(tester, const HomeView());
    for (final (link, id, page) in const [
      ('quote', '1', QuoteView),
      ('rates', '', RatesView),
      ('dishes', '', DishRequestsView),
      ('policy', '', PricingRulesView),
      ('costing', '', CostingView),
    ]) {
      openNotice(J({'id': '0', 'kind': 'cc_quote', 'title': 'x', 'link': link, 'link_id': id}));
      await settle(tester);
      expect(find.byType(page), findsOneWidget, reason: link);
      expect(tester.takeException(), isNull);
    }
    await close(tester);
  });

  test('short numbers and names', () {
    expect(shortMoney(1489660), '1.49M');
    expect(shortMoney(378400), '378K');
    expect(shortMoney(9500), '9,500');
    expect(percent(34.06), '34.1%');
    expect(itemName('ATTA (WHEAT FLOUR)'), 'Atta (Wheat Flour)');
  });
}
