import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/models/module_model.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../alazeem/sheet_view.dart';
import '../corpguard/device_view.dart';
import '../costing/costing_views.dart';
import '../costing/dish_views.dart';
import '../costing/quote_view.dart';
import '../costing/rate_views.dart';
import '../fieldflo/visit_view.dart';
import '../people/day_view.dart';
import '../shell/business_modules.dart';
import 'notifications_view.dart';

/// Icon and colours of a notification, by what it is about.
(IconData, Section) noticeLook(String? kind) => switch (kind) {
  'ff_check_in' => (Icons.login_rounded, Section.fieldflo),
  'ff_check_out' => (Icons.logout_rounded, Section.fieldflo),
  'ff_order' => (Icons.receipt_long_rounded, Section.fieldflo),
  'ff_visit' => (Icons.storefront_rounded, Section.fieldflo),
  'aa_complete' => (Icons.task_alt_rounded, Section.alazeem),
  'cg_alert' => (Icons.gpp_maybe_rounded, Section.corpguard),
  'cg_change' => (Icons.smartphone_rounded, Section.corpguard),
  'erp_sales' => (Icons.bar_chart_rounded, Section.admin),
  'erp_stock' => (Icons.inventory_2_rounded, Section.admin),
  'erp_attendance' => (Icons.groups_rounded, Section.admin),
  'cc_quote' => (Icons.request_quote_rounded, Section.costing),
  'cc_order' => (Icons.celebration_rounded, Section.costing),
  'cc_alert' => (Icons.trending_down_rounded, Section.costing),
  'cc_rates' => (Icons.price_change_rounded, Section.costing),
  'cc_dish' => (Icons.restaurant_menu_rounded, Section.costing),
  'cc_message' => (Icons.forum_rounded, Section.costing),
  _ => (Icons.notifications_rounded, Section.parc),
};

/// Opens what the notification is about and marks it as read. [notice] is a
/// row of the list, or the data of a notification tapped on the phone.
void openNotice(J notice) {
  final context = AppRoutes.navigatorKey.currentContext;
  if (context == null) return;
  final session = context.read<ParcSession>();
  if (!session.isSignedIn) return;
  final id = int.tryParse('${notice.raw['id']}') ?? 0;
  if (id > 0) unawaited(context.read<NoticesController>().read(id));

  final link = int.tryParse('${notice.raw['link_id']}') ?? 0;
  final module = switch (notice.s('link')) {
    'sales' => AppModule.sales,
    'inventory' => AppModule.inventory,
    'hr' => AppModule.hr,
    _ => null,
  };
  if (module != null) {
    if (session.canOpen(module.id)) openBusinessModule(context, module);
    return;
  }
  final Widget? page = switch (notice.s('link')) {
    'visit' when link > 0 => VisitView(id: link),
    'day' when link > 0 && notice.s('link_date') != null => DayView(userId: link, date: notice.s('link_date')!),
    'sheet' when link > 0 => SheetView(id: link),
    'device' when link > 0 => DeviceView(id: link),
    'quote' when link > 0 => QuoteView(id: link),
    'rates' => const RatesView(show: 'check'),
    'dishes' => const DishRequestsView(),
    'policy' => const PricingRulesView(),
    'costing' => const CostingView(),
    // Tapped on the phone, but nothing special to open.
    _ => notice.has('title') ? null : const NotificationsView(),
  };
  if (page != null) AppRoutes.push(page);
}

/// Slides in at the top while the app is open, like the phone's own banner.
abstract final class NoticeBanner {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(J data, String title, String body) {
    final overlay = AppRoutes.navigatorKey.currentState?.overlay;
    if (overlay == null) return;
    hide();
    _entry = OverlayEntry(
      builder: (context) => _Banner(data: data, title: title, body: body),
    );
    overlay.insert(_entry!);
    _timer = Timer(const Duration(seconds: 5), hide);
  }

  static void hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.data, required this.title, required this.body});

  final J data;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final (icon, section) = noticeLook(data.s('kind'));
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: SafeArea(
        bottom: false,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: -1, end: 0),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          builder: (context, y, child) => FractionalTranslation(translation: Offset(0, y), child: child),
          child: Dismissible(
            key: const ValueKey('notice-banner'),
            direction: DismissDirection.up,
            onDismissed: (_) => NoticeBanner.hide(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3.85.w, vertical: 1.18.h),
                  child: ParcCard(
                    margin: EdgeInsets.zero,
                    edge: P.gold,
                    onTap: () {
                      NoticeBanner.hide();
                      openNotice(data);
                    },
                    child: Row(
                      children: [
                        GradientIcon(icon, section: section, size: 12.18.r),
                        SizedBox(width: 3.85.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: P.title),
                              if (body.isNotEmpty)
                                Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: P.small),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bell with the number of unread notifications.
class NoticeBell extends StatelessWidget {
  const NoticeBell({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.select<NoticesController, int>((n) => n.unread);
    return Semantics(
      label: unread == 0 ? null : '$unread unread',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          RoundIcon(
            unread == 0 ? Icons.notifications_none_rounded : Icons.notifications_rounded,
            tooltip: 'Notifications',
            onTap: () => AppRoutes.push(const NotificationsView()),
          ),
          if (unread > 0)
            Positioned(
              right: -0.64.r,
              top: -0.64.r,
              child: IgnorePointer(
                child: Container(
                  constraints: BoxConstraints(minWidth: 6.09.r),
                  height: 6.09.r,
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: 1.28.r),
                  decoration: BoxDecoration(
                    color: P.bad,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Text(
                    unread > 99 ? '99+' : '$unread',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(fontSize: 2.4.sp, height: 1, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
