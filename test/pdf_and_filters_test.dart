import 'package:flutter/material.dart';
import 'dart:async';
import 'package:beacon/ui/view/dashboard/HR/attendance_report_view.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/ui/components/custom_appbar.dart';
import 'package:beacon/ui/parc/loading.dart';
import 'package:beacon/ui/parc/pdf_page.dart';
import 'package:beacon/ui/view/alazeem/alazeem_views.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/people/month_view.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// The PDF page, the filters, the date wheels and the loading state.
void main() {
  setUpAll(loadFonts);

  Future<FakeServers> open(WidgetTester tester, Widget page) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await pumpApp(tester, page, session);
    return servers;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  testWidgets('the monthly PDF opens in the app; nothing is shared by itself', (tester) async {
    final shared = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('net.nfet.printing'), (
      call,
    ) async {
      shared.add(call.method);
      return 1;
    });
    final servers = await open(tester, const MonthView(userId: 2, app: 'fieldflo'));
    await tester.tap(find.text('Monthly PDF'));
    await settle(tester);
    expect(find.byType(PdfPage), findsOneWidget);
    expect(servers.asked.last.path, endsWith('/report.pdf'));
    expect(shared, isEmpty);
    await close(tester);
  });

  testWidgets('the PDF is on the page, and Share shares it', (tester) async {
    final shared = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('net.nfet.printing'), (
      call,
    ) async {
      shared.add('${call.method} ${(call.arguments as Map)['name']}');
      return 1;
    });
    await open(
      tester,
      PdfPage(
        title: 'Monthly PDF',
        name: 'fieldflo-138-2026-12.pdf',
        load: () async => Uint8List.fromList([1, 2, 3]),
        viewer: (data) => Text('${data.length} bytes'),
      ),
    );
    expect(find.text('3 bytes'), findsOneWidget);
    expect(shared, isEmpty);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(shared, ['sharePdf fieldflo-138-2026-12.pdf']);
    await close(tester);
  });

  testWidgets('filters have the site and the person, no role', (tester) async {
    await open(tester, const ProgressView());
    await tester.tap(find.byTooltip('Filters'));
    await settle(tester);
    expect(find.text('Site'), findsOneWidget);
    expect(find.text('Person'), findsOneWidget);
    expect(find.text('Role'), findsNothing);
    await close(tester);
  });

  testWidgets('own dates come from the wheel', (tester) async {
    final servers = await open(tester, const ProgressView());
    await tester.drag(find.text('This month'), const Offset(-300, 0));
    await settle(tester);
    await tester.tap(find.text('Choose dates'));
    await settle(tester);
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    final sent = servers.asked.last.queryParameters;
    expect(sent['from'], isNotEmpty);
    expect(sent['to'], sent['from']);
    await close(tester);
  });

  testWidgets('every page has the one app bar and the same loading state', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, const HomeView(), session);
    expect(find.byType(CustomAppBar), findsOneWidget);
    final answer = Completer<void>();
    servers.wait = answer.future;
    await tester.tap(find.text('FieldFlo'));
    await settle(tester);
    expect(find.byType(AppLoadingView), findsOneWidget);
    expect(find.text('Loading FieldFlo…'), findsOneWidget);
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    answer.complete();
    await settle(tester);
    expect(find.byType(AppLoadingView), findsNothing);

    // Another day on the same page: only the line under the app bar.
    final next = Completer<void>();
    servers.wait = next.future;
    await tester.tap(find.byIcon(CupertinoIcons.chevron_left).first);
    await settle(tester);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(AppLoadingView), findsNothing);
    expect(find.text('Menu'), findsOneWidget);
    next.complete();
    await settle(tester);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await close(tester);
  });

  testWidgets('HR: a page opens with the round indicator, another month shows the line', (tester) async {
    setSize(tester, const Size(390, 844));
    final servers = useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    final first = Completer<void>();
    servers.wait = first.future;
    await pumpApp(
      tester,
      const AttendanceReportView(siteName: 'Paani.', siteID: 'POS-0003', deptName: 'Management', deptID: 1),
      session,
    );
    expect(find.byType(AppLoadingView), findsOneWidget);
    first.complete();
    await settle(tester);
    expect(find.text('Hamza Tariq'), findsWidgets);
    final next = Completer<void>();
    servers.wait = next.future;
    await tester.tap(find.byIcon(CupertinoIcons.arrow_clockwise));
    await settle(tester);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byType(AppLoadingView), findsNothing);
    expect(find.text('Hamza Tariq'), findsWidgets);
    next.complete();
    await settle(tester);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await close(tester);
  });
}
