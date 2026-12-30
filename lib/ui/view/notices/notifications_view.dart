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
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import 'notice_links.dart';

const _apps = [
  ('fieldflo', 'FieldFlo'),
  ('alazeem', 'Al Azeem'),
  ('corpguard', 'CorpGuard'),
  ('sales', 'Sales'),
  ('inventory', 'Inventory'),
  ('hr', 'HR'),
  ('costing', 'Costing'),
];

/// What happened, newest first. A swipe removes a notification from this
/// person's list only.
class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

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
      filters: (context, q) => [
        OptionChips(q, 'show', [('', 'All', null), ('unread', 'Unread', q.data?.i('unread'))]),
        if (mine.length > 1) OptionChips(q, 'app', [('', 'Everything', null), ...mine]),
      ],
      blocks: (context, q, d) => [_Live(query: q), const PhoneSwitch(), if (q.rows.isNotEmpty) _ListActions(query: q)],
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
    _notices.arrivals.removeListener(widget.query.load);
    super.dispose();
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
              state == PushState.on ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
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
              Switch(value: state == PushState.on, activeTrackColor: P.goldDeep, onChanged: notices.ring),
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
          Icons.done_all_rounded,
          'Mark all as read',
          context.watch<NoticesController>().unread == 0
              ? null
              : () async {
                  await context.read<NoticesController>().read();
                  await query.load();
                },
        ),
        _TextAction(Icons.delete_sweep_rounded, 'Clear all', () => _confirmClear(context)),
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
            icon: Icons.delete_sweep_rounded,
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
    return Dismissible(
      key: ValueKey('notice-$id'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: EdgeInsets.only(bottom: 1.78.h),
        padding: EdgeInsets.only(right: 7.05.w),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(color: P.bad, borderRadius: BorderRadius.circular(6.41.r)),
        child: Icon(Icons.delete_outline_rounded, color: Colors.white, size: 7.05.r),
      ),
      onDismissed: (_) => _remove(context, q, id),
      child: ParcCard(
        edge: unread ? P.gold : null,
        padding: EdgeInsets.fromLTRB(4.49.w, 1.78.h, 1.28.w, 1.78.h),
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
            IconButton(
              tooltip: 'Delete',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 5.13.r, color: P.muted),
              onPressed: () => _remove(context, q, id),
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
