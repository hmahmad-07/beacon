import 'package:flutter/cupertino.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/models/module_model.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/motion.dart';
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
import 'office_links.dart';

/// Icon and colours of a notification, by what it is about.
(IconData, Section) noticeLook(String? kind) => switch (kind) {
  'ff_check_in' => (CupertinoIcons.square_arrow_left, Section.fieldflo),
  'ff_check_out' => (CupertinoIcons.square_arrow_right, Section.fieldflo),
  'ff_order' => (CupertinoIcons.doc_text_fill, Section.fieldflo),
  'ff_visit' => (Icons.storefront_rounded, Section.fieldflo),
  'aa_complete' => (CupertinoIcons.checkmark_circle, Section.alazeem),
  'aa_tick' => (CupertinoIcons.checkmark_rectangle, Section.alazeem),
  'admin' => (CupertinoIcons.pencil, Section.admin),
  'cg_alert' => (CupertinoIcons.exclamationmark_shield_fill, Section.corpguard),
  'cg_change' => (CupertinoIcons.device_phone_portrait, Section.corpguard),
  'erp_sales' => (CupertinoIcons.chart_bar_fill, Section.admin),
  'erp_stock' => (CupertinoIcons.cube_box_fill, Section.admin),
  'erp_attendance' => (CupertinoIcons.person_3_fill, Section.admin),
  'erp_finance' => (CupertinoIcons.money_dollar_circle_fill, Section.admin),
  'cc_quote' => (CupertinoIcons.doc_text_fill, Section.costing),
  'cc_order' => (CupertinoIcons.gift_fill, Section.costing),
  'cc_alert' => (CupertinoIcons.arrow_down_right, Section.costing),
  'cc_rates' => (CupertinoIcons.money_dollar_circle, Section.costing),
  'cc_dish' => (Icons.restaurant_menu_rounded, Section.costing),
  'cc_message' => (CupertinoIcons.chat_bubble_2_fill, Section.costing),
  _ => (CupertinoIcons.bell_fill, Section.parc),
};

/// A notification was tapped on the phone, or on the banner in the app: the
/// list opens, and a tap there opens what it is about.
void openNotices() {
  final context = AppRoutes.navigatorKey.currentContext;
  if (context == null || !context.read<ParcSession>().isSignedIn) return;
  // The list is already in front: it only loads again.
  if (NotificationsView.inFront) {
    context.read<NoticesController>().arrivals.value++;
    return;
  }
  AppRoutes.push(const NotificationsView());
}

/// Opens what a row of the list is about and marks it as read.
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
    'finance' => AppModule.finance,
    _ => null,
  };
  if (module != null) {
    if (!session.canOpen(module.id)) return;
    final page = officePage(context, notice);
    page == null ? openBusinessModule(context, module) : AppRoutes.push(page);
    return;
  }
  final Widget? page = switch (notice.s('link')) {
    'visit' when link > 0 => VisitView(id: link),
    'day' when link > 0 && notice.s('link_date') != null => DayView(
      userId: link,
      date: notice.s('link_date')!,
    ),
    'sheet' when link > 0 => SheetView(id: link),
    'device' when link > 0 => DeviceView(id: link),
    'quote' when link > 0 => QuoteView(id: link),
    'rates' => const RatesView(show: 'check'),
    'dishes' => const DishRequestsView(),
    'policy' => const PricingRulesView(),
    'costing' => const CostingView(),
    _ => null,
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
          builder: (context, y, child) =>
              FractionalTranslation(translation: Offset(0, y), child: child),
          child: Dismissible(
            key: const ValueKey('notice-banner'),
            direction: DismissDirection.up,
            onDismissed: (_) => NoticeBanner.hide(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 3.85.w,
                    vertical: 1.18.h,
                  ),
                  child: ParcCard(
                    margin: EdgeInsets.zero,
                    edge: P.gold,
                    onTap: () {
                      NoticeBanner.hide();
                      openNotices();
                    },
                    child: Row(
                      children: [
                        GradientIcon(icon, section: section, size: 12.18.r),
                        SizedBox(width: 3.85.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: P.title,
                              ),
                              if (body.isNotEmpty)
                                Text(
                                  body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: P.small,
                                ),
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
          Swing(
            count: unread,
            child: RoundIcon(
              unread == 0 ? CupertinoIcons.bell : CupertinoIcons.bell_fill,
              tooltip: 'Notifications',
              onTap: () => AppRoutes.push(const NotificationsView()),
            ),
          ),
          if (unread > 0)
            Positioned(
              right: -0.64.r,
              top: -0.64.r,
              child: IgnorePointer(
                child: Enter(
                  from: Offset.zero,
                  scale: .2,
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
                      style: TextStyle(
                        fontSize: 2.4.sp,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
