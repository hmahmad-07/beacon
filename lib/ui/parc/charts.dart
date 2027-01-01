import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/extensions/sizer.dart';
import 'motion.dart';
import '../../core/resources/resources.dart';

/// The charts of every module's first page: bars that say their number when
/// they are touched, and a ring with its parts.

/// Colours of the parts of a ring, apart from each other also for eyes that
/// do not see red and green well.
const chartColors = [AppColor.gold, AppColor.paani, AppColor.teal, AppColor.cc, AppColor.violet, AppColor.plum];

/// One place on a bar chart.
class ChartBar {
  const ChartBar(this.label, this.value, {this.second, this.full, this.note, this.highlight = false});

  /// Under the bar, short: "12", "Dec".
  final String label;
  final double value;

  /// A second bar beside it, when the chart has two.
  final double? second;

  /// What is touched, in full: "Friday, 12 December".
  final String? full;

  /// One more fact about it: "38 bills".
  final String? note;
  final bool highlight;
}

/// Bars on a common scale. The line above says the number of one bar: the
/// highlighted or last one first, then the one that is touched.
class BarChart extends StatefulWidget {
  const BarChart({
    super.key,
    required this.bars,
    required this.color,
    required this.text,
    this.secondColor = AppColor.gold,
    this.names,
    this.height,
  });

  final List<ChartBar> bars;
  final Color color, secondColor;

  /// How a number is written: "PKR 12,400".
  final String Function(double value) text;

  /// What the two bars are, for a chart with two.
  final (String, String)? names;
  final double? height;

  @override
  State<BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<BarChart> {
  int? _touched;

  @override
  void didUpdateWidget(BarChart old) {
    super.didUpdateWidget(old);
    if (old.bars.length != widget.bars.length) _touched = null;
  }

  int get _at {
    final t = _touched;
    if (t != null && t < widget.bars.length) return t;
    final marked = widget.bars.indexWhere((b) => b.highlight);
    if (marked >= 0 && (widget.bars[marked].value != 0 || (widget.bars[marked].second ?? 0) != 0)) return marked;
    final last = widget.bars.lastIndexWhere((b) => b.value != 0 || (b.second ?? 0) != 0);
    return last < 0 ? widget.bars.length - 1 : last;
  }

  @override
  Widget build(BuildContext context) {
    final bars = widget.bars;
    final top = bars.fold<double>(0, (m, b) => math.max(m, math.max(b.value, b.second ?? 0)));
    final at = _at, one = bars[at];
    final strong = AppText.title.copyWith(fontSize: 4.2.sp, fontFeatures: const [FontFeature.tabularFigures()]);
    Widget key(Color color, String name, double value) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 2.56.r,
          height: 2.56.r,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(.8.r)),
        ),
        SizedBox(width: 1.4.w),
        Text('$name ', style: AppText.small),
        Text(widget.text(value), style: strong.copyWith(fontSize: 3.61.sp)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                one.full ?? one.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.small.copyWith(fontWeight: FontWeight.w600, color: AppColor.ink2),
              ),
            ),
            SizedBox(width: 2.w),
            if (widget.names == null)
              Text(widget.text(one.value), style: strong)
            else if (one.note != null)
              Text(
                one.note!,
                style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.ink),
              ),
          ],
        ),
        if (widget.names case (final a, final b)) ...[
          SizedBox(height: .5.h),
          Wrap(
            spacing: 4.w,
            runSpacing: .3.h,
            children: [key(widget.color, a, one.value), key(widget.secondColor, b, one.second ?? 0)],
          ),
        ] else if (one.note != null)
          Text(one.note!, style: AppText.small.copyWith(fontSize: 3.03.sp)),
        SizedBox(height: 1.4.h),
        LayoutBuilder(
          builder: (context, box) {
            void touch(double x) {
              final i = (x / box.maxWidth * bars.length).floor().clamp(0, bars.length - 1);
              if (i != _touched) setState(() => _touched = i);
            }

            return Semantics(
              label: [
                for (final b in bars.where((b) => b.value != 0 || (b.second ?? 0) != 0))
                  '${b.full ?? b.label}: ${widget.text(b.value)}${b.second == null ? '' : ', ${widget.text(b.second!)}'}',
              ].join('; '),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => touch(d.localPosition.dx),
                onHorizontalDragStart: (d) => touch(d.localPosition.dx),
                onHorizontalDragUpdate: (d) => touch(d.localPosition.dx),
                child: _bars(top, at),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _bars(double top, int at) {
    final bars = widget.bars, height = widget.height ?? 36.r;
    final every = bars.length <= 12
        ? 1
        : bars.length <= 16
        ? 2
        : 5;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Stack(
            children: [
              for (final part in const [0.0, .5, 1.0])
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: part * (height - 1),
                  child: Container(height: 1, color: part == 0 ? AppColor.line : AppColor.line.withValues(alpha: .6)),
                ),
              Grow(
                1,
                builder: (context, grown) => Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (i, b) in bars.indexed)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: bars.length > 16 ? .35.w : .9.w),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _bar(b.value, top, height * grown, widget.color, i == at),
                              if (b.second != null) ...[
                                SizedBox(width: .4.w),
                                _bar(b.second!, top, height * grown, widget.secondColor, i == at),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: .7.h),
        SizedBox(
          height: 2.4.h,
          child: Row(
            children: [
              for (final (i, b) in bars.indexed)
                Expanded(
                  child: (every == 1 || i % every == 0)
                      ? OverflowBox(
                          // A label may be wider than its bar where the next ones have none.
                          minWidth: 0,
                          maxWidth: every == 1 ? null : 12.w,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              b.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 2.74.sp,
                                fontWeight: i == at ? FontWeight.w800 : FontWeight.w500,
                                color: i == at ? AppColor.ink : AppColor.muted,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bar(double value, double top, double height, Color color, bool on) => Flexible(
    child: Container(
      constraints: BoxConstraints(maxWidth: 6.4.r),
      height: value <= 0 || top <= 0 ? 0 : math.max(2, height * value / top),
      decoration: BoxDecoration(
        color: on ? color : color.withValues(alpha: .5),
        borderRadius: BorderRadius.vertical(top: Radius.circular(1.6.r)),
      ),
    ),
  );
}

/// One part of a ring.
typedef RingPart = ({String name, double value, String text, Color color});

/// The largest [most] parts and the rest as one, so that a ring stays easy to
/// read. What is zero or less has no place on a ring.
List<RingPart> ringParts(
  List<(String name, double value)> all,
  String Function(double value) text, {
  int most = 5,
  String rest = 'Others',
  double? total,
}) {
  final parts = [
    for (final p in all)
      if (p.$2 > 0) p,
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  final first = parts.take(parts.length == most + 1 ? most + 1 : most).toList();
  final sum = parts.fold<double>(0, (s, p) => s + p.$2);
  final left = math.max(sum, total ?? 0) - first.fold<double>(0, (s, p) => s + p.$2);
  return [
    for (final (i, p) in first.indexed)
      (name: p.$1, value: p.$2, text: text(p.$2), color: i < chartColors.length ? chartColors[i] : AppColor.rest),
    if (left > .5) (name: rest, value: left, text: text(left), color: AppColor.rest),
  ];
}

/// A ring: how the whole is divided, with every part named beside it.
class RingChart extends StatelessWidget {
  const RingChart({super.key, required this.parts, required this.center, required this.note, this.shares = true});

  final List<RingPart> parts;

  /// In the middle: the whole, and what it is.
  final String center, note;

  /// Whether the parts also say their percent.
  final bool shares;

  @override
  Widget build(BuildContext context) {
    final sum = parts.fold<double>(0, (s, p) => s + p.value);
    final size = 31.r;
    final ring = SizedBox(
      width: size,
      height: size,
      child: Grow(
        1,
        builder: (context, grown) => CustomPaint(
          painter: _RingPainter(parts, grown),
          child: Center(
            child: SizedBox(
              width: size * .62,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      center,
                      maxLines: 1,
                      style: AppText.h2.copyWith(fontSize: 5.2.sp, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(note, maxLines: 1, style: AppText.small.copyWith(fontSize: 2.9.sp)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final names = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final p in parts)
          Padding(
            padding: EdgeInsets.symmetric(vertical: .5.h),
            child: Row(
              children: [
                Container(
                  width: 2.56.r,
                  height: 2.56.r,
                  decoration: BoxDecoration(color: p.color, borderRadius: BorderRadius.circular(.8.r)),
                ),
                SizedBox(width: 2.w),
                Expanded(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.small.copyWith(color: AppColor.ink2),
                  ),
                ),
                SizedBox(width: 1.6.w),
                Text(
                  shares && sum > 0 ? '${(100 * p.value / sum).toStringAsFixed(0)}%' : p.text,
                  style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.ink),
                ),
              ],
            ),
          ),
      ],
    );
    return Semantics(
      label: [for (final p in parts) '${p.name}: ${p.text}'].join('; '),
      excludeSemantics: true,
      child: Row(
        children: [
          ring,
          SizedBox(width: 4.5.w),
          Expanded(child: names),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.parts, this.grown);

  final List<RingPart> parts;
  final double grown;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * .145;
    final arc = (Offset.zero & size).deflate(width / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = AppColor.track;
    final sum = parts.fold<double>(0, (s, p) => s + p.value);
    if (sum <= 0) {
      canvas.drawArc(arc, 0, 2 * math.pi, false, line);
      return;
    }
    // A small space between the parts.
    final gap = parts.length < 2 ? 0.0 : .035;
    var at = -math.pi / 2;
    for (final p in parts) {
      final sweep = 2 * math.pi * p.value / sum * grown;
      canvas.drawArc(arc, at + gap / 2, math.max(sweep - gap, .004), false, line..color = p.color);
      at += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.grown != grown || old.parts != parts;
}
