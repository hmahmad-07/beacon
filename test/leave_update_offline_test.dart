import 'dart:async';

import 'package:app_update_kit/app_update_kit.dart';
import 'package:beacon/core/controllers/connectivity_controller.dart';
import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/core/extensions/sizer.dart';
import 'package:beacon/ui/parc/cupertino.dart';
import 'package:beacon/ui/view/offline/no_internet_view.dart';
import 'package:beacon/core/services/update_service.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/shell/app_drawer.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'parc_harness.dart';

/// Leaving the app, a new version of it, and no internet.
class FakeStore extends AppUpdatePlatform {
  PlatformUpdateInfo info = const PlatformUpdateInfo(updateAvailable: false);
  final List<String> did = [];
  final events = StreamController<FlexibleUpdateProgress>.broadcast();

  @override
  Future<InstalledAppInfo> getInstalledAppInfo() async =>
      const InstalledAppInfo(version: '1.0.0', buildNumber: '1', packageName: 'com.erp.app.admin.parc');

  @override
  Future<PlatformUpdateInfo> checkPlatformUpdate({String? countryCode, String? bundleId}) async => info;

  @override
  Future<UpdateFlowResult> startFlexibleUpdate() async {
    did.add('download');
    return UpdateFlowResult.accepted;
  }

  @override
  Future<UpdateFlowResult> startImmediateUpdate() async {
    did.add('now');
    return UpdateFlowResult.accepted;
  }

  @override
  Future<void> completeFlexibleUpdate() async => did.add('install');

  @override
  Future<UpdateFlowResult> openStore({String? appStoreId, String? storeUrl}) async {
    did.add('store $appStoreId');
    return UpdateFlowResult.storeOpened;
  }

  @override
  Stream<FlexibleUpdateProgress> get progressStream => events.stream;
}

void main() {
  setUpAll(loadFonts);

  Future<void> open(WidgetTester tester) async {
    setSize(tester, const Size(390, 844));
    SharedPreferences.setMockInitialValues({});
    useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await pumpApp(tester, const HomeView(), session);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 8));
  }

  testWidgets('back on Home asks before the app closes; the drawer closes first', (tester) async {
    final left = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') left.add(call.method);
      return null;
    });
    await open(tester);
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(AppDrawer), findsNothing);
    expect(find.text('Close PARC?'), findsNothing);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(left, isEmpty);

    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('Close'));
    await settle(tester);
    expect(left, hasLength(1));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    await close(tester);
  });

  (UpdateService, FakeStore) service(TargetPlatform platform) {
    UpdateService.enabled = true;
    final store = FakeStore();
    return (
      UpdateService(
        ask: askOverApp,
        platform: platform,
        kit: AppUpdateKit(platform: store, targetPlatform: platform),
      ),
      store,
    );
  }

  testWidgets('Android: a new version is downloaded, then put in place', (tester) async {
    await open(tester);
    final (updates, store) = service(TargetPlatform.android);
    final now = DateTime(2027, 1, 5, 9);
    await updates.check(now: now);
    expect(store.did, isEmpty); // nothing new

    store.info = const PlatformUpdateInfo(updateAvailable: true, flexibleAllowed: true, availableVersionCode: 2);
    await updates.check(now: now.add(const Duration(minutes: 5)));
    expect(store.did, isEmpty); // not every time the app comes to the front
    await updates.check(now: now.add(const Duration(hours: 1)));
    expect(store.did, ['download']);
    store.events.add(const FlexibleUpdateProgress(status: FlexibleUpdateStatus.downloaded));
    await settle(tester);
    expect(find.text('The update is ready'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await settle(tester);
    expect(store.did, ['download']);
    updates.left(); // the app is left: now nobody is disturbed
    await tester.pump();
    expect(store.did, ['download', 'install']);
    updates.left();
    expect(store.did, hasLength(2));
    await updates.check(now: now.add(const Duration(hours: 3)));
    expect(store.did, hasLength(2)); // asked today already
    await close(tester);
  });

  testWidgets('iPhone: asks, then opens the App Store over the app', (tester) async {
    await open(tester);
    final (updates, store) = service(TargetPlatform.iOS);
    store.info = const PlatformUpdateInfo(updateAvailable: true, latestVersion: '1.1.0', appStoreId: '42');
    final done = updates.check(now: DateTime(2027, 1, 5, 9));
    await settle(tester);
    expect(find.text('A new version is ready'), findsOneWidget);
    await tester.tap(find.text('Update'));
    await settle(tester);
    await done;
    expect(store.did, ['store 42']);
    await close(tester);
  });

  for (final (name, size, scale) in const [
    ('small phone', Size(320, 640), 1.0),
    ('phone, large text', Size(360, 780), 1.35),
    ('tablet', Size(800, 1200), 1.0),
  ]) {
    testWidgets('no internet on $name', (tester) async {
      setSize(tester, size);
      useFakeServers();
      const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
      var answer = ['none'];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => answer);
      final net = ConnectivityController();
      await pumpApp(
        tester,
        ChangeNotifierProvider.value(
          value: net,
          child: Builder(
            builder: (context) {
              SizeConfig.init(context);
              return context.watch<ConnectivityController>().isOnline
                  ? const Text('Back again', textDirection: TextDirection.ltr)
                  : const NoInternetView();
            },
          ),
        ),
        ParcSession(),
        textScale: scale,
      );
      await settle(tester);
      expect(find.text('No internet'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('No internet'), findsOneWidget);
      answer = [ConnectivityResult.wifi.name];
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('Back again'), findsOneWidget);
      await close(tester);
      expect(AppRoutes.navigatorKey.currentState, isNull);
    });
  }
}
