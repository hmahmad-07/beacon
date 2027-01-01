import 'package:flutter/cupertino.dart';

import '../../../core/controllers/api_query.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/json_x.dart';
import '../../parc/loading.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import 'notice_links.dart';
import 'notifications_view.dart';
import '../../../core/network/api_paths.dart';

/// What was done today, on top of a module's first screen: the latest few,
/// newest first. A tap opens the thing itself, "See all" the whole list.
class DayActivity extends StatefulWidget {
  const DayActivity(this.path, {super.key, this.params = const {}, this.make, this.day, this.tick, required this.onAll})
    : rows = null;

  /// The module's first screen already has the rows.
  const DayActivity.of(this.rows, {super.key, this.day, required this.onAll})
    : path = '',
      params = const {},
      make = null,
      tick = null;

  /// Sales, Inventory, HR and Costing: what was announced today.
  DayActivity.office(String app, {super.key, String? business, String? shop, this.tick})
    : path = ApiPath.activity,
      rows = null,
      make = null,
      day = null,
      params = {'app': app, 'business': ?business, 'shop': ?shop},
      onAll = (() => AppRoutes.push(NotificationsView(app: app)));

  final String path;
  final Map<String, String> params;
  final List<J>? rows;

  /// Makes a notification's shape from a row of another list, or null to
  /// leave the row out.
  final J? Function(J row)? make;

  /// The day shown, when it may be another than today.
  final String? day;

  /// Something that changes when the page around it was loaded again.
  final Object? tick;
  final VoidCallback onAll;

  static const most = 5;

  @override
  State<DayActivity> createState() => _DayActivityState();
}

class _DayActivityState extends State<DayActivity> {
  late ApiQuery _query = ApiQuery(widget.path, widget.params);

  @override
  void initState() {
    super.initState();
    if (widget.rows == null) _query.load();
  }

  @override
  void didUpdateWidget(DayActivity old) {
    super.didUpdateWidget(old);
    if (widget.rows != null) return;
    if ('${old.params}' != '${widget.params}') {
      _query.dispose();
      _query = ApiQuery(widget.path, widget.params)..load();
    } else if (!identical(old.tick, widget.tick)) {
      _query.load();
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool get _today => widget.day == null || widget.day == isoDay(pkToday());

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _query,
    builder: (context, _) {
      final loaded = widget.rows != null || _query.data != null;
      // Without an answer the page goes on without this part.
      if (!loaded && _query.error != null) return const SizedBox.shrink();
      final make = widget.make;
      final rows = [
        for (final r in widget.rows ?? _query.rows)
          if ((make == null ? r : make(r)) case final J row) row,
      ].take(DayActivity.most).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Heading(
            _today ? "Today's activity" : 'Activity on ${dayText(widget.day, 'd MMM')}',
            top: 2.67.h,
            onMore: rows.isEmpty ? null : widget.onAll,
          ),
          ParcCard(
            padding: EdgeInsets.symmetric(horizontal: 4.17.w, vertical: .59.h),
            child: rows.isEmpty
                ? _Nothing(loading: !loaded, text: _today ? 'Nothing yet today.' : 'Nothing on this day.')
                : TileGroup([for (final r in rows) _ActivityTile(r)]),
          ),
        ],
      );
    },
  );
}

class _Nothing extends StatelessWidget {
  const _Nothing({required this.loading, required this.text});

  final bool loading;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 1.93.h),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) AppSpinner(radius: 2.6.r) else Icon(CupertinoIcons.moon_zzz, size: 5.13.r, color: AppColor.muted),
        SizedBox(width: 2.56.w),
        Flexible(child: Text(loading ? 'Loading activity…' : text, style: AppText.small)),
      ],
    ),
  );
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile(this.r);

  final J r;

  @override
  Widget build(BuildContext context) {
    final (icon, section) = noticeLook(r.s('kind'));
    return AppTile(
      leading: TileIcon(icon, color: section.dark),
      title: r.s('title') ?? '',
      note: r.s('body'),
      noteLines: 1,
      trailing: Text(
        when(r.s('at'), 'hh:mm a'),
        style: AppText.small.copyWith(fontSize: 3.03.sp, fontWeight: FontWeight.w700, color: AppColor.goldText),
      ),
      onTap: r.has('link') ? () => openNotice(r) : null,
    );
  }
}
