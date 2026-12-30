import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/api_query.dart';
import '../../../core/controllers/notices_controller.dart';
import '../../../core/controllers/parc_session.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/services/push_service.dart';
import '../../../core/utils/json_x.dart';
import '../../../core/utils/utils.dart';
import '../../parc/filters.dart';
import '../../parc/page.dart';
import '../../parc/swipe_delete.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import 'notice_links.dart';
import 'package:flutter/cupertino.dart';

const _apps = [
  ('fieldflo', 'FieldFlo'),
  ('alazeem', 'Al Azeem'),
  ('corpguard', 'CorpGuard'),
  ('sales', 'Sales'),
  ('inventory', 'Inventory'),
  ('hr', 'HR'),
  ('costing', 'Costing'),
];

/// What happened, newest first. A tap opens what it is about; a swipe to the
/// left shows Delete, which takes it off this person's list only.
class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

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
      path: '/notifications',
      title: 'Notifications',
      eyebrow: 'What happened',
      actions: (context, q) => const [_BarSwitch()],
      filters: (context, q) => [
        OptionChips(q, 'show', [('', 'All', null), ('unread', 'Unread', q.data?.i('unread'))]),
        if (mine.length > 1) OptionChips(q, 'app', [('', 'Everything', null), ...mine]),
      ],
      blocks: (context, q, d) => [_Live(query: q), if (q.rows.isNotEmpty) _ListActions(query: q)],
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _notices.refresh());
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

/// The switch for this phone, small, in the app bar. Before the phone allows
/// notifications it is "Allow", which asks for the permission.
class _BarSwitch extends StatelessWidget {
  const _BarSwitch();

  @override
  Widget build(BuildContext context) {
    final notices = context.watch<NoticesController>();
    if (notices.phone == PushState.notAllowed) {
      return CupertinoButton(
        padding: EdgeInsets.symmetric(horizontal: 3.85.w),
        minimumSize: Size(0, 10.26.r),
        borderRadius: BorderRadius.circular(99),
        color: P.goldDeep,
        onPressed: () => notices.ring(true),
        child: Text(
          'Allow',
          style: P.small.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      );
    }
    return Semantics(
      label: 'Notifications on this phone',
      child: SizedBox(
        width: 14.4.r,
        height: 9.r,
        child: FittedBox(
          child: CupertinoSwitch(
            value: notices.phone == PushState.on,
            activeTrackColor: P.goldDeep,
            onChanged: (on) async {
              await notices.ring(on);
              if (!context.mounted) return;
              Utils.showSnackBar(
                context,
                notices.phone == PushState.on
                    ? 'Notifications are on for this phone.'
                    : 'Notifications are off for this phone. You still see them here.',
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The one switch for this phone. When the phone does not allow the app to
/// ring, it has "Allow" instead, which asks for the permission.
class PhoneSwitch extends StatelessWidget {
  const PhoneSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final notices = context.watch<NoticesController>();
    final state = notices.phone;
    return ParcCard(
      edge: state == PushState.notAllowed ? P.gold : null,
      padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 1.48.h),
      onTap: state == PushState.notAllowed ? () => notices.ring(true) : null,
      child: MergeSemantics(
        child: Row(
          children: [
            Icon(
              state == PushState.on ? CupertinoIcons.bell_fill : CupertinoIcons.bell_slash_fill,
              size: 7.05.r,
              color: state == PushState.on ? P.goldDeep : P.muted,
            ),
            SizedBox(width: 3.85.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notifications on this phone', style: P.title.copyWith(fontSize: 4.36.sp)),
                  Text(switch (state) {
                    PushState.on => 'On, also when the app is closed',
                    PushState.off => 'Off. You still see them here',
                    PushState.notAllowed => 'Not allowed yet. Tap Allow to get them',
                  }, style: P.small),
                ],
              ),
            ),
            SizedBox(width: 2.56.w),
            if (state == PushState.notAllowed)
              PillButton('Allow', onTap: () => notices.ring(true))
            else
              CupertinoSwitch(value: state == PushState.on, activeTrackColor: P.goldDeep, onChanged: notices.ring),
          ],
        ),
      ),
    );
  }
}

class _ListActions extends StatelessWidget {
  const _ListActions({required this.query});

  final ApiQuery query;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 1.18.h),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      children: [
        _TextAction(
          CupertinoIcons.checkmark_alt_circle,
          'Mark all as read',
          context.watch<NoticesController>().unread == 0
              ? null
              : () async {
                  await context.read<NoticesController>().read();
                  await query.load();
                },
        ),
        _TextAction(CupertinoIcons.trash, 'Clear all', () => _confirmClear(context)),
      ],
    ),
  );

  void _confirmClear(BuildContext context) => showParcSheet(
    context,
    title: 'Clear all notifications?',
    child: Padding(
      padding: EdgeInsets.fromLTRB(6.41.w, 0, 6.41.w, 3.55.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Your list is emptied. The visits, orders and other records stay.', style: P.body),
          SizedBox(height: 2.37.h),
          PillButton(
            'Clear all',
            wide: true,
            look: ButtonLook.dark,
            icon: CupertinoIcons.trash,
            onTap: () async {
              AppRoutes.pop();
              final problem = await context.read<NoticesController>().remove();
              if (problem != null && context.mounted) Utils.showSnackBar(context, problem.message);
              await query.load();
            },
          ),
        ],
      ),
    ),
  );
}

class _TextAction extends StatelessWidget {
  const _TextAction(this.icon, this.text, this.onTap);

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: P.goldText,
      disabledForegroundColor: P.muted.withValues(alpha: .6),
      padding: EdgeInsets.symmetric(horizontal: 2.56.w),
    ),
    icon: Icon(icon, size: 5.45.r),
    label: Text(
      text,
      style: TextStyle(fontSize: 3.61.sp, fontWeight: FontWeight.w700),
    ),
  );
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow(this.notice);

  final J notice;

  @override
  Widget build(BuildContext context) {
    final q = context.read<ApiQuery>();
    final id = notice.i('id');
    final unread = !notice.b('read');
    final (icon, section) = noticeLook(notice.s('kind'));
    return SwipeDelete(
      key: ValueKey('notice-$id'),
      gap: 1.78.h,
      onDelete: () => _remove(context, q, id),
      child: ParcCard(
        edge: unread ? P.gold : null,
        padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 1.78.h),
        onTap: () {
          q.change(id, {'read': true});
          openNotice(notice);
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notice.has('person'))
              SizedBox(
                width: 14.1.r,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Avatar(notice.j('person'), size: 12.82.r),
                    Positioned(
                      right: 0,
                      bottom: -0.96.r,
                      child: GradientIcon(icon, section: section, size: 6.41.r),
                    ),
                  ],
                ),
              )
            else
              GradientIcon(icon, section: section, size: 14.1.r),
            SizedBox(width: 3.85.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notice.s('title') ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: P.title.copyWith(
                      fontSize: 4.36.sp,
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                      color: unread ? P.ink : P.ink2,
                    ),
                  ),
                  if (notice.s('body') != null)
                    Text(notice.s('body')!, maxLines: 2, overflow: TextOverflow.ellipsis, style: P.small),
                  SizedBox(height: 0.59.h),
                  Text(
                    _ago(notice.s('at')),
                    style: P.small.copyWith(
                      fontSize: 3.03.sp,
                      fontWeight: FontWeight.w700,
                      color: unread ? P.goldText : P.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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

  /// "Just now", "12 min ago", "3 h ago", then the date and time.
  static String _ago(String? iso) {
    final at = iso == null ? null : DateTime.tryParse(iso);
    if (at == null) return '';
    final gone = DateTime.now().difference(at);
    if (gone.inMinutes < 1) return 'Just now';
    if (gone.inMinutes < 60) return '${gone.inMinutes} min ago';
    if (gone.inHours < 12) return '${gone.inHours} h ago';
    return when(iso);
  }
}
