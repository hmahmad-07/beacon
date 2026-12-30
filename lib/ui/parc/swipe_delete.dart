import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../core/extensions/sizer.dart';
import 'motion.dart';
import 'theme.dart';

/// A row that slides to the left, as in the iPhone's Mail, and shows a Delete
/// button behind it. Only a tap on the button deletes. One row is open at a
/// time.
class SwipeDelete extends StatefulWidget {
  const SwipeDelete({super.key, required this.child, required this.onDelete, this.gap = 0});

  final Widget child;
  final VoidCallback onDelete;

  /// Space under the row's card, which the button leaves free too.
  final double gap;

  @override
  State<SwipeDelete> createState() => _SwipeDeleteState();
}

class _SwipeDeleteState extends State<SwipeDelete> with TickerProviderStateMixin {
  static _SwipeDeleteState? _openRow;

  late final AnimationController _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));

  /// Folds the row away after Delete.
  late final AnimationController _fold = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: 1,
  );

  double get _room => 24.r;

  @override
  void dispose() {
    if (_openRow == this) _openRow = null;
    _slide.dispose();
    _fold.dispose();
    super.dispose();
  }

  void _settle(bool open) {
    if (open) {
      if (_openRow != this) _openRow?._settle(false);
      _openRow = this;
    } else if (_openRow == this) {
      _openRow = null;
    }
    _slide.animateTo(open ? 1 : 0, curve: Motion.curve);
  }

  Future<void> _delete() async {
    HapticFeedback.mediumImpact();
    if (_openRow == this) _openRow = null;
    if (!Motion.off(context)) await _fold.reverse();
    if (mounted) widget.onDelete();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _fold,
    // Cut off only while it folds: a row that slides may leave its margins.
    builder: (context, child) => ClipRect(
      clipBehavior: _fold.isCompleted ? Clip.none : Clip.hardEdge,
      child: Align(alignment: Alignment.topCenter, heightFactor: Motion.curve.transform(_fold.value), child: child),
    ),
    child: Semantics(
      customSemanticsActions: {const CustomSemanticsAction(label: 'Delete'): _delete},
      child: GestureDetector(
        onHorizontalDragUpdate: (d) => _slide.value -= d.delta.dx / _room,
        onHorizontalDragEnd: (d) {
          final speed = d.primaryVelocity ?? 0;
          _settle(speed.abs() > 250 ? speed < 0 : _slide.value > .5);
        },
        onHorizontalDragCancel: () => _settle(_slide.value > .5),
        child: AnimatedBuilder(
          animation: _slide,
          builder: (context, child) => Stack(
            children: [
              if (_slide.value > 0)
                Positioned(
                  top: 0,
                  bottom: widget.gap,
                  right: 0,
                  width: _room - 2.56.w,
                  child: Opacity(
                    opacity: _slide.value,
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      color: CupertinoColors.systemRed,
                      borderRadius: BorderRadius.circular(6.41.r),
                      onPressed: _delete,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(CupertinoIcons.trash, color: CupertinoColors.white, size: 6.41.r),
                          SizedBox(height: 0.44.h),
                          Text(
                            'Delete',
                            maxLines: 1,
                            style: P.small.copyWith(color: CupertinoColors.white, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Transform.translate(offset: Offset(-_slide.value * _room, 0), child: child),
              // While it is open, a tap on the row only closes it.
              if (_slide.value > .01)
                Positioned.fill(
                  right: _room,
                  child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _settle(false)),
                ),
            ],
          ),
          child: widget.child,
        ),
      ),
    ),
  );
}
