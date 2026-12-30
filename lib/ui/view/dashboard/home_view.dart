import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/extensions/routes.dart';
import '../../../core/controllers/employes_controller.dart';
import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/services/push_service.dart';
import '../../../core/utils/json_x.dart';
import '../notices/notice_links.dart';
import '../../components/custom_appbar.dart';
import '../../parc/theme.dart';
import '../shell/app_drawer.dart';
import '../shell/home_tab.dart';

/// The app after sign-in: Home with its modules, and the drawer.
class HomeView extends StatefulWidget implements EdgeToEdge {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Sites and departments for HR, Sales and Inventory.
    WidgetsBinding.instance.addPostFrameCallback((_) => _startNotices());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.read<ParcSession>().hasModules) return;
      final emp = context.read<EmployesController>();
      if (emp.shops.isEmpty && !emp.isLoading) emp.getSites(context);
    });
  }

  /// The bell, and notifications on the phone. Asks for permission right after
  /// signing in.
  void _startNotices() {
    if (!mounted) return;
    final notices = context.read<NoticesController>();
    PushService.start(
      onArrived: (data, title, body) {
        notices.arrived();
        NoticeBanner.show(J(data), title, body);
      },
      onOpened: (_) => openNotices(),
    ).whenComplete(notices.refresh);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<NoticesController>().refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final login = context.select<ParcSession, int>((s) => s.user.i('id'));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: P.cream,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const CustomAppBar(title: 'PARC', eyebrow: 'All in one place', menu: true, actions: homeActions),
        drawer: const AppDrawer(),
        drawerScrimColor: P.night2.withValues(alpha: .55),
        // A new login starts Home afresh.
        body: HomeTab(key: ValueKey(login)),
      ),
    );
  }
}
