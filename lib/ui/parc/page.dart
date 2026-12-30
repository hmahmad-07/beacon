import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/extensions/sizer.dart';
import '../../core/controllers/api_query.dart';
import '../../core/network/parc_api.dart';
import '../../core/utils/json_x.dart';
import '../../core/utils/utils.dart';
import 'theme.dart';
import 'widgets.dart';
import '../../core/extensions/routes.dart';

/// A screen filled by one address of the unified backend: header, filters,
/// blocks made from the data, then (for lists) its rows, page after page.
class ApiPage extends StatelessWidget {
  const ApiPage({
    super.key,
    required this.path,
    this.params = const {},
    required this.title,
    this.eyebrow,
    this.section = Section.parc,
    this.fresh = false,
    this.filters,
    this.blocks,
    this.row,
    this.empty = 'Nothing here for these filters.',
    this.export,
    this.header,
    this.actions,
  });

  final String path;
  final Map<String, String> params;
  final String title;
  final String? eyebrow;
  final Section section;

  /// Loads again when the page is shown again after a while or the app returns
  /// to the front, so "today" is really today.
  final bool fresh;

  /// Chips and search under the title. They reach the screen's edges.
  final List<Widget> Function(BuildContext context, ApiQuery query)? filters;

  /// Cards made from the loaded data.
  final List<Widget> Function(BuildContext context, ApiQuery query, J data)? blocks;

  /// One line of a list.
  final Widget Function(BuildContext context, J row)? row;
  final String empty;

  /// Name of the Excel report with the same filters.
  final String? export;

  /// Replaces the standard title row.
  final Widget? header;
  final List<Widget> Function(BuildContext context, ApiQuery query)? actions;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ApiQuery(path, params)..load(),
    child: Consumer<ApiQuery>(
      builder: (context, q, _) {
        final body = _body(context, q);
        final page = AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          child: SafeArea(child: body),
        );
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: fresh ? _KeepFresh(query: q, child: page) : page,
        );
      },
    ),
  );

  Widget _body(BuildContext context, ApiQuery q) {
    final data = q.data;
    final rows = row == null ? <J>[] : q.rows;
    final bottom = MediaQuery.paddingOf(context).bottom + 4.15.h;
    final side = EdgeInsets.symmetric(horizontal: 5.77.w);

    return RefreshIndicator(
      color: P.goldDeep,
      backgroundColor: Colors.white,
      onRefresh: q.load,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 500) {
            q.loadMore();
          }
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(child: header ?? _title(context, q)),
            for (final f in filters?.call(context, q) ?? <Widget>[])
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 1.48.h),
                  child: f,
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 4.49.r,
                child: q.loading && data != null
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 5.77.w),
                          child: LinearProgressIndicator(
                            minHeight: 0.8.r,
                            color: P.goldDeep,
                            backgroundColor: P.goldSoft,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
            if (q.error != null)
              SliverToBoxAdapter(
                child: Message(
                  q.error!.message,
                  icon: q.error!.code == 'offline' ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
                  action: 'Try again',
                  onAction: q.load,
                ),
              )
            else if (data == null)
              const SliverToBoxAdapter(child: _Loading())
            else ...[
              if (blocks != null)
                SliverPadding(
                  padding: side,
                  sliver: SliverList.list(children: blocks!(context, q, data)),
                ),
              if (row != null && rows.isEmpty) SliverToBoxAdapter(child: Message(empty)),
              SliverPadding(
                padding: side,
                sliver: SliverList.builder(itemCount: rows.length, itemBuilder: (context, i) => row!(context, rows[i])),
              ),
              if (q.loadingMore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(5.77.r),
                    child: const Center(child: CircularProgressIndicator(color: P.goldDeep, strokeWidth: 2.5)),
                  ),
                ),
            ],
            SliverToBoxAdapter(child: SizedBox(height: bottom)),
          ],
        ),
      ),
    );
  }

  Widget _title(BuildContext context, ApiQuery q) => Padding(
    padding: EdgeInsets.fromLTRB(5.77.w, 1.48.h, 5.77.w, 0.59.h),
    child: Row(
      children: [
        RoundIcon(Icons.arrow_back_ios_new_rounded, tooltip: 'Back', onTap: () => AppRoutes.pop()),
        SizedBox(width: 3.85.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null)
                Text(
                  eyebrow!.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 2.45.sp,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                    color: P.goldText,
                  ),
                ),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: P.h1.copyWith(fontSize: 6.41.sp),
              ),
            ],
          ),
        ),
        for (final a in actions?.call(context, q) ?? <Widget>[]) ...[SizedBox(width: 2.56.w), a],
        if (export != null) ...[
          SizedBox(width: 2.56.w),
          DownloadButton(
            icon: Icons.download_rounded,
            tooltip: 'Download Excel',
            path: '/export/$export',
            query: () => q.params,
            name: '$export-${isoDay(pkToday())}.xlsx',
          ),
        ],
      ],
    ),
  );
}

/// Loads the page again when it is back in front, from another page or from
/// another app.
class _KeepFresh extends StatefulWidget {
  const _KeepFresh({required this.query, required this.child});

  final ApiQuery query;
  final Widget child;

  @override
  State<_KeepFresh> createState() => _KeepFreshState();
}

class _KeepFreshState extends State<_KeepFresh> with WidgetsBindingObserver {
  bool _inFront = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inFront = ModalRoute.isCurrentOf(context) ?? true;
    if (inFront && !_inFront) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    }
    _inFront = inFront;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _inFront) _check();
  }

  void _check() {
    if (mounted) widget.query.refreshIfOld();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Grey card shapes while the first data arrives.
class _Loading extends StatefulWidget {
  const _Loading();

  @override
  State<_Loading> createState() => _LoadingState();
}

class _LoadingState extends State<_Loading> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 5.77.w),
      child: FadeTransition(
        opacity: _pulse.drive(Tween(begin: .45, end: 1)),
        child: Column(
          children: [
            for (final h in [37.8.r, 24.4.r, 24.4.r, 24.4.r, 24.4.r])
              Container(
                height: h,
                margin: EdgeInsets.only(bottom: 1.78.h),
                decoration: BoxDecoration(color: const Color(0xFFEAE6DC), borderRadius: BorderRadius.circular(6.41.r)),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Gets a file from the server, then opens the phone's share / save sheet.
class DownloadButton extends StatefulWidget {
  const DownloadButton({
    super.key,
    required this.icon,
    required this.path,
    required this.name,
    this.query,
    this.tooltip,
    this.label,
  });

  final IconData icon;
  final String path, name;
  final Map<String, String> Function()? query;
  final String? tooltip;

  /// Shown as a gold button with text instead of a round icon.
  final String? label;

  @override
  State<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<DownloadButton> {
  final ValueNotifier<bool> _busy = ValueNotifier(false);

  @override
  void dispose() {
    _busy.dispose();
    super.dispose();
  }

  Future<void> _get() async {
    _busy.value = true;
    try {
      final data = await ParcApi.file(widget.path, widget.query?.call() ?? const {});
      if (widget.name.endsWith('.pdf')) {
        await Printing.sharePdf(bytes: data, filename: widget.name);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                data,
                name: widget.name,
                mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              ),
            ],
            fileNameOverrides: [widget.name],
          ),
        );
      }
    } on ParcError catch (e) {
      if (mounted) Utils.showSnackBar(context, e.message);
    } catch (_) {
      if (mounted) Utils.showSnackBar(context, 'The file could not be opened.');
    }
    if (mounted) _busy.value = false;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _busy,
    builder: (context, busy, _) => widget.label == null
        ? RoundIcon(widget.icon, tooltip: widget.tooltip, busy: busy, onTap: _get)
        : PillButton(widget.label!, icon: widget.icon, busy: busy, onTap: _get),
  );
}

/// Ring with a percentage in the middle.
class PercentRing extends StatelessWidget {
  const PercentRing(this.percent, {super.key, double? size, this.dark = false}) : _size = size;

  final int percent;
  final double? _size;
  double get size => _size ?? 20.51.r;
  final bool dark;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: _RingPainter(percent / 100, dark),
      child: Center(
        child: Text(
          '$percent%',
          style: TextStyle(fontSize: size * .23, fontWeight: FontWeight.w800, color: dark ? Colors.white : P.ink),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.value, this.dark);

  final double value;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final width = size.width * .11;
    final arc = rect.deflate(width / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = dark ? const Color(0x33FFFFFF) : const Color(0xFFEDEAE2);
    canvas.drawArc(arc, 0, 2 * math.pi, false, line);
    if (value <= 0) return;
    line
      ..color = P.gold
      ..shader = P.goldFill.createShader(rect);
    canvas.drawArc(arc, -math.pi / 2, 2 * math.pi * value.clamp(0, 1), false, line);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.dark != dark;
}
