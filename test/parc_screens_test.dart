import 'dart:convert';
import 'dart:typed_data';

import 'package:beacon/core/controllers/parc_session.dart';
import 'package:beacon/core/controllers/profile_controller.dart';
import 'package:beacon/core/extensions/routes.dart';
import 'package:beacon/ui/parc/widgets.dart';
import 'package:beacon/ui/view/admin/admin_views.dart';
import 'package:beacon/ui/view/alazeem/alazeem_views.dart';
import 'package:beacon/ui/view/alazeem/sheet_view.dart';
import 'package:beacon/ui/view/auth/login_view.dart';
import 'package:beacon/ui/view/costing/costing_views.dart';
import 'package:beacon/ui/view/costing/dish_views.dart';
import 'package:beacon/ui/view/costing/quote_view.dart';
import 'package:beacon/ui/view/costing/rate_views.dart';
import 'package:beacon/ui/view/dashboard/home_view.dart';
import 'package:beacon/ui/view/fieldflo/fieldflo_views.dart';
import 'package:beacon/ui/view/fieldflo/visit_view.dart';
import 'package:beacon/ui/view/notices/notifications_view.dart';
import 'package:beacon/ui/view/people/day_view.dart';
import 'package:beacon/ui/view/people/month_view.dart';
import 'package:beacon/ui/view/people/people_view.dart';
import 'package:beacon/ui/view/privacy/privacy_policy_view.dart';
import 'package:beacon/ui/view/privacy/terms_conditions_view.dart';
import 'package:beacon/ui/view/profile/edit_profile_view.dart';
import 'package:beacon/ui/view/profile/profile_view.dart';
import 'package:beacon/ui/view/shell/app_drawer.dart';
import 'package:beacon/ui/view/shell/business_modules.dart';
import 'package:beacon/ui/view/whatsapp/chat_view.dart';
import 'package:beacon/ui/view/whatsapp/whatsapp_view.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'parc_harness.dart';

/// A picture of one dot.
const _dot = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

/// Every screen of the unified backend, on small and large phones and with
/// large text: it must show its data and nothing may run out of its place.
void main() {
  setUpAll(loadFonts);

  final screens = <String, (Widget, String)>{
    'login': (const LoginView(), 'Welcome back'),
    'home': (const HomeView(), 'Other modules'),
    'people': (const PeopleView(), 'Hamza Tariq'),
    'month': (const MonthView(userId: 2, app: 'fieldflo'), 'Month summary'),
    'month aa': (const MonthView(userId: 10, app: 'alazeem'), 'Month summary'),
    'day': (const DayView(userId: 2, date: '2026-12-30'), 'Attendance'),
    'daily': (const DailyView(), 'Booked value'),
    'attendance': (const AttendanceView(), 'Hamza Tariq'),
    'visits': (const VisitsView(), 'Visits'),
    'visit': (const VisitView(id: 1), 'Order'),
    'orders': (const OrdersView(), 'By salesman'),
    'skus': (const SkusView(), '19L BOTTLE'),
    'shops': (const ShopsView(), 'Al Noor General Store'),
    'progress': (const ProgressView(), 'Nadeem Akhtar'),
    'tasks': (const TasksView(), 'Tasks ticked'),
    'checklists': (const ChecklistsView(), 'Reports to'),
    'sheet': (const SheetView(id: 1), 'Rizwan Haider'),
    'whatsapp': (const WhatsAppView(), 'Company numbers'),
    'chats': (const ChatsView(), 'Sitara Chemicals'),
    'chat': (const ChatView(id: 7), 'Quotation.pdf'),
    'users': (const UsersView(), 'Demo Admin'),
    'sites': (const ListsView(kind: 'sites', title: 'Sites'), 'Paani'),
    'activity': (const ActivityView(), 'Activity log'),
    'costing': (const CostingView(), 'Pricing rules'),
    'costing reports': (const CostingReportsView(), 'Most quoted dishes'),
    'coming events': (const ComingEventsView(), 'Rafhan Maize Products'),
    'quotations': (const QuotesView(), 'Kohinoor Weaving'),
    'margin watch': (const QuotesView(low: true), 'Margin watch'),
    'quotation': (const QuoteView(id: 9), 'Ingredients needed'),
    'quotation, order': (const QuoteView(id: 1), 'Advance received'),
    'quotation, by quantity': (const QuoteView(id: 6), 'Order by quantity'),
    'quotation, sent back': (const QuoteView(id: 7), 'Sent back by Finance'),
    'dishes': (const DishesView(), 'Aloo Bhujia with Roti'),
    'dish': (const DishView(id: 1), 'Batch cost'),
    'dish requests': (const DishRequestsView(), 'Mutton Sajji'),
    'rates': (const RatesView(), 'Atta (Wheat Flour)'),
    'rate': (const RateView(id: 29), 'At the market'),
    'pricing rules': (const PricingRulesView(), 'Target gross profit'),
    'admin': (const AdminView(), 'Designations'),
    'profile': (const ProfileView(), 'Employee code'),
    'edit profile': (const EditProfileView(), 'Save changes'),
    'notifications': (const NotificationsView(), 'Hamza Tariq booked an order'),
  };

  for (final (name, size, scale) in const [
    ('small phone', Size(320, 640), 1.0),
    ('phone, large text', Size(360, 780), 1.35),
    ('tablet', Size(800, 1200), 1.0),
    ('large tablet', Size(1032, 1376), 1.0),
  ]) {
    screens.forEach((title, screen) {
      testWidgets('$title on $name', (tester) async {
        setSize(tester, size);
        useFakeServers();
        final session = ParcSession();
        if (title != 'login') {
          expect(await tester.runAsync(() => session.signIn('100', 'x')), isNull);
        }
        await pumpApp(tester, screen.$1, session, textScale: scale);
        for (var i = 0; i < 40 && find.textContaining(screen.$2).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.textContaining(screen.$2), findsWidgets);
        // To the end of the page, so everything is laid out once.
        for (var i = 0; i < 30; i++) {
          await tester.dragFrom(Offset(size.width / 2, size.height * .6), const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 60));
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    });

    testWidgets('every module and drawer page on $name', (tester) async {
      setSize(tester, size);
      useFakeServers();
      final session = ParcSession();
      await tester.runAsync(() => session.signIn('100', 'x'));
      await pumpApp(tester, const HomeView(), session, textScale: scale);
      expect(find.byType(BottomNavigationBar), findsNothing);
      Future<void> back() async {
        AppRoutes.pop();
        await settle(tester);
      }

      for (final (title, text) in const [
        ('FieldFlo', 'Booked value'),
        ('Al Azeem', 'Average progress'),
        ('WhatsApp', 'Waiting for an answer'),
        ('Costing', 'Quoted and confirmed'),
        ('Admin', 'All users'),
      ]) {
        final tile = find.descendant(of: find.byType(ModuleList), matching: find.text(title));
        await tester.ensureVisible(tile);
        await tester.pump();
        await tester.tap(tile);
        await settle(tester);
        expect(find.textContaining(RegExp(text, caseSensitive: false)), findsWidgets, reason: title);
        expect(find.byTooltip('Back'), findsOneWidget, reason: title);
        expect(tester.takeException(), isNull, reason: title);
        await back();
      }
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await settle(tester);
      for (final (link, page) in const [
        ('My profile', ProfileView),
        ('Notifications', NotificationsView),
        ('Privacy policy', PrivacyPolicyView),
        ('Terms and conditions', TermsConditionsView),
      ]) {
        await tester.tap(find.byTooltip('Menu'));
        await settle(tester);
        final line = find.descendant(of: find.byType(AppDrawer), matching: find.text(link));
        await tester.ensureVisible(line);
        await tester.pump();
        await tester.tap(line);
        await settle(tester);
        expect(find.byType(page), findsOneWidget, reason: link);
        expect(find.byType(AppDrawer), findsNothing, reason: link);
        expect(tester.takeException(), isNull, reason: link);
        await back();
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('only an admin sees the admin portal', (tester) async {
    setSize(tester, const Size(390, 844));
    useFakeServers().salesOnly = true;
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('9', 'x'));
    expect(session.isAdmin, isFalse);
    await pumpApp(tester, const HomeView(), session);
    expect(find.text('Admin'), findsNothing);
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
    expect(find.byTooltip('Close menu'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a person changes their own profile', (tester) async {
    setSize(tester, const Size(390, 1100));
    final servers = useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await pumpApp(tester, const ProfileView(), session);
    expect(find.text('You may open'), findsNothing);
    await tester.tap(find.text('Edit profile'));
    await settle(tester);
    Finder field(String label) =>
        find.byWidgetPredicate((w) => w is CupertinoTextField && w.placeholder == 'Add your ${label.toLowerCase()}');

    // Nothing changed yet: nothing to save.
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    expect(servers.changes, isEmpty);

    await tester.enterText(field('Email'), 'taken@example.com');
    await tester.enterText(field('Phone'), '0321 2222222');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    expect(find.text('Another user already has this email.'), findsOneWidget);
    expect(find.byType(EditProfileView), findsOneWidget);

    // Going back asks first.
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Stay'));
    await settle(tester);

    await tester.enterText(field('Email'), 'new@example.com');
    ProfileController.pick = (_) async => Uint8List.fromList(base64Decode(_dot));
    await tester.tap(find.text('Change photo'));
    await settle(tester);
    await tester.tap(find.text('Choose from photos'));
    await settle(tester);
    await tester.tap(find.text('Save changes'));
    await settle(tester);
    expect(servers.changes.last, 'profile {phone: 0321 2222222, email: new@example.com} photo');
    expect(find.byType(EditProfileView), findsNothing);
    expect(find.text('0321 2222222'), findsOneWidget);
    expect(session.user.s('email'), 'new@example.com');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('an unreadable answer shows a message, not a crash', (tester) async {
    setSize(tester, const Size(390, 844));
    useFakeServers();
    final session = ParcSession();
    await tester.runAsync(() => session.signIn('100', 'x'));
    await pumpApp(tester, const VisitView(id: 999), session);
    expect(find.text('Not found.'), findsOneWidget);
    expect(find.byType(PillButton), findsOneWidget);
  });
}
