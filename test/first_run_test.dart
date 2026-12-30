import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/ui/view/auth/login_view.dart';
import 'package:beacon/ui/view/onboarding/onboarding_view.dart';
import 'package:beacon/ui/view/splash_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'parc_harness.dart';

/// The splash, the introduction (once) and then the login.
void main() {
  setUpAll(loadFonts);

  for (final (name, size, scale) in const [
    ('small phone', Size(320, 640), 1.0),
    ('phone, large text', Size(360, 780), 1.35),
    ('tablet', Size(800, 1200), 1.0),
  ]) {
    testWidgets('first start on $name', (tester) async {
      SharedPreferences.setMockInitialValues({});
      setSize(tester, size);
      useFakeServers();
      await pumpApp(tester, const SplashView(), ParcSession(), textScale: scale);
      await tester.pump(const Duration(seconds: 2));
      await settle(tester);
      expect(find.byType(OnboardingView), findsOneWidget);
      for (final title in ['Every module, one tap away', 'Know as it happens', 'Made for you']) {
        await tester.tap(find.text('Next'));
        await settle(tester);
        expect(find.text(title), findsOneWidget);
        expect(tester.takeException(), isNull, reason: title);
      }
      await tester.tap(find.text('Get started'));
      await settle(tester);
      await settle(tester);
      expect(find.byType(LoginView), findsOneWidget);
      expect((await SharedPreferences.getInstance()).getKeys(), hasLength(1));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('the second time it goes straight on', (tester) async {
    SharedPreferences.setMockInitialValues({'parc_onboarding_done_v2': true});
    setSize(tester, const Size(390, 844));
    useFakeServers();
    await pumpApp(tester, const SplashView(), ParcSession());
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.byType(OnboardingView), findsNothing);
    expect(find.byType(LoginView), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
