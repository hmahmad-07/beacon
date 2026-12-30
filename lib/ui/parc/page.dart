import 'package:flutter/cupertino.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/extensions/sizer.dart';
import '../../core/controllers/api_query.dart';
import '../../core/network/parc_api.dart';
import '../../core/utils/json_x.dart';
import '../../core/utils/utils.dart';
import '../components/custom_appbar.dart';
import 'motion.dart';
import 'theme.dart';
import 'widgets.dart';
import 'loading.dart';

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
    this.actions,
    this.loading,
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

  final List<Widget> Function(BuildContext context, ApiQuery query)? actions;

  /// Under the loading indicator; "Loading visits…" is made from the title.
  final String? loading;

  static const _names = ['FieldFlo', 'Al Azeem', 'CorpGuard', 'SKUs'];

  String get _loading {
    if (loading != null) return loading!;
    final name = _names.any(title.startsWith);
    return 'Loading ${name ? title : title[0].toLowerCase() + title.substring(1)}…';
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => ApiQuery(path, params)..load(),
    child: Consumer<ApiQuery>(
      builder: (context, q, _) {
        final page = SafeArea(child: _body(context, q));
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: CustomAppBar(
            title: title,
            eyebrow: eyebrow,
            actions: [
              ...?actions?.call(context, q),
              if (export != null)
                DownloadButton(
                  icon: CupertinoIcons.arrow_down_to_line,
                  tooltip: 'Download Excel',
                  path: '/export/$export',
                  query: () => q.params,
                  name: '$export-${isoDay(pkToday())}.xlsx',
                ),
            ],
          ),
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

    return PullRefresh(
      onRefresh: () => q.load(quiet: true),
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
            for (final f in filters?.call(context, q) ?? <Widget>[])
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: 1.48.h),
                  child: f,
                ),
              ),
            SliverToBoxAdapter(
              child: AnimatedSize(
                duration: Motion.of(context, Motion.change),
                curve: Motion.curve,
                alignment: Alignment.topCenter,
                child: q.loading && !q.quiet && data != null
                    ? Padding(
                        padding: EdgeInsets.fromLTRB(5.77.w, 1.78.h, 5.77.w, 1.48.h),
                        child: Center(child: LoadingPill(_loading)),
                      )
                    : SizedBox(height: 1.93.h, width: double.infinity),
              ),
            ),
            if (q.error != null)
              SliverToBoxAdapter(
                child: Message(
                  q.error!.message,
                  icon: q.error!.code == 'offline' ? CupertinoIcons.wifi_slash : CupertinoIcons.exclamationmark_circle,
                  action: 'Try again',
                  onAction: q.load,
                ),
              )
            else if (data == null)
              SliverFillRemaining(hasScrollBody: false, child: AppLoadingView(label: _loading))
            else ...[
              if (blocks != null)
                SliverPadding(
                  padding: side,
                  sliver: SliverList.list(children: entering(blocks!(context, q, data))),
                ),
              if (row != null && rows.isEmpty) SliverToBoxAdapter(child: Message(empty)),
              SliverPadding(
                padding: side,
                sliver: SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    // A list for other filters comes in afresh; one that was only
                    // loaded again, or scrolled back to, stays still.
                    final place = q.arrival(i);
                    return Enter(
                      key: ValueKey('${q.version}-$i'),
                      index: place ?? 0,
                      play: place != null,
                      child: row!(context, rows[i]),
                    );
                  },
                ),
              ),
              if (q.loadingMore)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(5.77.r),
                    child: const Center(child: LoadingPill('Loading more…')),
                  ),
                ),
            ],
            SliverToBoxAdapter(child: SizedBox(height: bottom)),
          ],
        ),
      ),
    );
  }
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
      {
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
    child: Grow(
      percent.toDouble(),
      builder: (context, v) => CustomPaint(
        painter: _RingPainter(v / 100, dark),
        child: Center(
          child: Text(
            '${v.round()}%',
            style: TextStyle(fontSize: size * .23, fontWeight: FontWeight.w800, color: dark ? Colors.white : P.ink),
          ),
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
