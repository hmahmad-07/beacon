import 'package:provider/provider.dart';

import '../../../core/controllers/api_query.dart';
import '../../../core/controllers/hr_scope.dart' show plainName;
import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/services/push_service.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../components/site_design.dart' show siteAssetForShop;
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/swipe_delete.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import 'notice_links.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show InkWell;
import '../../../core/network/api_paths.dart';

const _apps = [
  ('fieldflo', 'FieldFlo'),
  ('alazeem', 'Al Azeem'),
  ('whatsapp', 'WhatsApp'),
  ('sales', 'Sales'),
  ('inventory', 'Inventory and purchasing'),
  ('hr', 'HR'),
  ('finance', 'Finance'),
  ('costing', 'Costing'),
];

/// What happened, newest first. A tap opens what it is about; a swipe to the
/// left shows Delete, which takes it off this person's list only.
class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key, this.app = ''});

  /// Opens with this module's notifications.
  final String app;

  /// Whether this page is the one on screen.
  static bool get inFront => _LiveState.route?.isCurrent ?? false;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<ParcSession>();
    final mine = [
      for (final (key, label) in _apps)
        if (session.canOpen(key)) (key, label, null),
    ];
    return ApiPage(
      path: ApiPath.notifications,
      params: {if (app.isNotEmpty) 'app': app},
      title: 'Notifications',
      filters: (context, q) => [
        OptionChips(q, 'show', [('', 'All', null), ('unread', 'Unread', q.data?.i('unread'))]),
        if (mine.length > 1) OptionChips(q, 'app', [('', 'Everything', null), ...mine]),
      ],
      blocks: (context, q, d) => [_Live(query: q), const _AllowCard(), _ReadAll(q)],
      empty: 'No notifications.',
      row: (context, n) => _NoticeRow(n),
    );
  }
}

/// Loads the list again when something arrives or the app comes back.
class _Live extends StatefulWidget {
  const _Live({required this.query});

  final ApiQuery query;

  @override
  State<_Live> createState() => _LiveState();
}

class _LiveState extends State<_Live> with WidgetsBindingObserver {
  static ModalRoute<Object?>? route;

  late final NoticesController _notices = context.read<NoticesController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notices.arrivals.addListener(widget.query.load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _notices.refresh(ask: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    route = null;
    _notices.arrivals.removeListener(widget.query.load);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    route = ModalRoute.of(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _notices.refresh();
      widget.query.load();
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Still not allowed after the phone's question: a card with "Allow", which
/// asks again or opens the phone's settings when the phone no longer asks.
class _AllowCard extends StatelessWidget {
  const _AllowCard();

  @override
  Widget build(BuildContext context) {
    final notices = context.watch<NoticesController>();
    if (notices.phone == PushState.on) return const SizedBox.shrink();
    return ParcCard(
      edge: AppColor.gold,
      padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 1.48.h),
      onTap: notices.allow,
      child: Row(
        children: [
          Icon(CupertinoIcons.bell_slash_fill, size: 7.05.r, color: AppColor.muted),
          SizedBox(width: 3.85.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notifications are not allowed', style: AppText.title.copyWith(fontSize: 4.36.sp)),
                Text('Tap Allow to get them on this phone', style: AppText.small),
              ],
            ),
          ),
          SizedBox(width: 2.56.w),
          PillButton('Allow', onTap: notices.allow),
        ],
      ),
    );
  }
}

/// "3 unread" and, small beside it, "Mark all read". Not there when everything is read.
class _ReadAll extends StatelessWidget {
  const _ReadAll(this.query);

  final ApiQuery query;

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NoticesController>().unread;
    if (unread == 0) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 1.2.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$unread unread',
              style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.ink2),
            ),
          ),
          Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppSize.pill),
              onTap: () => _all(context),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 1.6.w, vertical: .7.h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.checkmark_alt, size: 4.17.r, color: AppColor.goldText),
                    SizedBox(width: 1.w),
                    Text(
                      'Mark all read',
                      style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.goldText),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _all(BuildContext context) async {
    final problem = await context.read<NoticesController>().readAll();
    await query.load();
    final top = AppRoutes.navigatorKey.currentContext;
    if (problem != null && top != null && top.mounted) Utils.showSnackBar(top, problem.message);
  }
}

/// The picture of the place a notification is from: the unit's logo, the
/// shop's own, or the module's icon when it is from no place.
class NoticePlace extends StatelessWidget {
  const NoticePlace(this.notice, {super.key, required this.size});

  final J notice;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, section) = noticeLook(notice.s('kind'));
    final site = notice.j('site'), key = site.s('key');
    final logo = key == 'parc' ? AppImage.parc : unitBrand(key).logo ?? siteAssetForShop(site.s('id'));
    if (logo == null) return GradientIcon(icon, section: section, size: size);
    return SizedBox(
      width: size + 1.28.r,
      height: size + .96.r,
      child: Stack(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColor.white,
              borderRadius: BorderRadius.circular(size * .3),
              border: Border.all(color: AppColor.line),
              image: DecorationImage(image: AssetImage(logo), fit: BoxFit.cover),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.all(.5.r),
              decoration: BoxDecoration(color: AppColor.white, borderRadius: BorderRadius.circular(2.4.r)),
              child: GradientIcon(icon, section: section, size: size * .42),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeRow extends StatefulWidget {
  const _NoticeRow(this.notice);

  final J notice;

  @override
  State<_NoticeRow> createState() => _NoticeRowState();
}

class _NoticeRowState extends State<_NoticeRow> {
  /// Lines of a long list that are shown at first.
  static const _few = 4;

  bool _whole = false;

  @override
  Widget build(BuildContext context) {
    final notice = widget.notice;
    final q = context.read<ApiQuery>();
    final id = notice.i('id');
    final unread = !notice.b('read');
    final details = notice.l('details'), person = notice.j('person');
    final module = notice.s('kind') == 'erp_orders'
        ? 'Purchasing'
        : notice.s('app') == 'inventory'
        ? 'Inventory'
        : _apps.where((a) => a.$1 == notice.s('app')).firstOrNull?.$2;
    final place = notice.j('site').s('name');
    final from = [?place, ?module].join(' · ');
    return SwipeDelete(
      key: ValueKey('notice-$id'),
      gap: 1.78.h,
      onDelete: () => _remove(context, q, id),
      child: ParcCard(
        edge: unread ? AppColor.gold : null,
        padding: EdgeInsets.fromLTRB(4.17.w, 1.78.h, 4.17.w, 1.78.h),
        onTap: () {
          q.change(id, {'read': true});
          openNotice(notice);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NoticePlace(notice, size: 13.46.r),
                SizedBox(width: 3.2.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (from.isNotEmpty)
                        Text(
                          from,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.small.copyWith(
                            fontSize: 3.03.sp,
                            fontWeight: FontWeight.w700,
                            color: unread ? AppColor.goldText : AppColor.muted,
                          ),
                        ),
                      Text(
                        // The place stands above it already.
                        (notice.s('title') ?? '').replaceFirst(RegExp('^${RegExp.escape(place ?? '-')}: '), ''),
                        style: AppText.title.copyWith(
                          fontSize: 4.36.sp,
                          fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                          color: unread ? AppColor.ink : AppColor.ink2,
                        ),
                      ),
                      // The list below says the same with every record.
                      if (details.isEmpty && notice.s('body') != null)
                        Padding(
                          padding: EdgeInsets.only(top: .2.h),
                          child: Text(notice.s('body')!, style: AppText.small),
                        ),
                      SizedBox(height: .45.h),
                      Text(_ago(notice.s('at')), style: AppText.small.copyWith(fontSize: 3.03.sp)),
                    ],
                  ),
                ),
                if (unread)
                  Container(
                    width: 2.24.r,
                    height: 2.24.r,
                    margin: EdgeInsets.only(left: 2.w, top: .6.h),
                    decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradient.gold),
                  ),
              ],
            ),
            if (details.isNotEmpty) ...[SizedBox(height: 1.3.h), _list(notice, details)],
            if (!person.isEmpty) ...[
              SizedBox(height: 1.2.h),
              Row(
                children: [
                  Avatar(person, size: 7.05.r),
                  SizedBox(width: 2.w),
                  Expanded(
                    child: Text(
                      [person.s('name') ?? '', ?person.s('designation')].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(fontWeight: FontWeight.w600, color: AppColor.ink2),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// "by SAJID.MEHMOOD", the ERP's user name, as "by Sajid Mehmood".
  static String _plain(String part) =>
      part.startsWith('by ') ? 'by ${plainName(part.substring(3).replaceAll('.', ' '))}' : plainName(part);

  /// Every record: who, what and how much.
  Widget _list(J notice, List<J> details) {
    final shown = _whole ? details : details.take(_few).toList();
    final hidden = details.length - shown.length, more = notice.i('more');
    final strong = AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.ink);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 3.2.r, vertical: .5.h),
      decoration: BoxDecoration(color: AppColor.cream, borderRadius: BorderRadius.circular(3.85.r)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, d) in shown.indexed) ...[
            if (i > 0)
              const SizedBox(
                height: 1,
                width: double.infinity,
                child: ColoredBox(color: AppColor.line),
              ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: .8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(plainName(d.s('name')), style: strong),
                        if (d.s('note') != null)
                          Text(
                            d.s('note')!.split(' · ').map(_plain).join(' · '),
                            style: AppText.small.copyWith(fontSize: 3.03.sp),
                          ),
                      ],
                    ),
                  ),
                  if (d.s('value') != null) ...[SizedBox(width: 2.w), Text(d.s('value')!, style: strong)],
                ],
              ),
            ),
          ],
          if (_whole && more > 0)
            Padding(
              padding: EdgeInsets.symmetric(vertical: .8.h),
              child: Text('and $more more', style: AppText.small),
            ),
          if (notice.s('total') != null) ...[
            const SizedBox(
              height: 1,
              width: double.infinity,
              child: ColoredBox(color: AppColor.line),
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: .8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Total', style: strong.copyWith(color: AppColor.goldText)),
                  ),
                  Text(notice.s('total')!, style: strong.copyWith(color: AppColor.goldText)),
                ],
              ),
            ),
          ],
          if (hidden > 0 || _whole && details.length > _few)
            InkWell(
              onTap: () => setState(() => _whole = !_whole),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: .9.h),
                child: Row(
                  children: [
                    Text(
                      _whole ? 'Show less' : 'Show all ${details.length + more}',
                      style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.goldText),
                    ),
                    SizedBox(width: 1.w),
                    Icon(
                      _whole ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down,
                      size: 3.2.r,
                      color: AppColor.goldText,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _remove(BuildContext context, ApiQuery q, int id) async {
    final notices = context.read<NoticesController>();
    q.remove(id);
    final problem = await notices.remove(id);
    if (problem == null) return;
    await q.load(); // it is still there
    final top = AppRoutes.navigatorKey.currentContext;
    if (top != null && top.mounted) Utils.showSnackBar(top, problem.message);
  }

  /// When it was done, not when the phone sent it: "09:21 AM · 12 min ago",
  /// then the date and time.
  static String _ago(String? iso) {
    final at = iso == null ? null : DateTime.tryParse(iso);
    if (at == null) return '';
    final gone = DateTime.now().difference(at);
    if (gone.inMinutes < 1) return 'Just now';
    if (gone.inMinutes < 60) return '${when(iso, 'hh:mm a')} · ${gone.inMinutes} min ago';
    if (gone.inHours < 12) return '${when(iso, 'hh:mm a')} · ${gone.inHours} h ago';
    return when(iso);
  }
}
