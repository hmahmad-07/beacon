import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/sizer.dart';
import 'motion.dart';
import '../../core/resources/resources.dart';

/// The one loading state of the whole app: the round iOS indicator and, under
/// it, what is being loaded ("Loading visits…").
class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key, required this.label, this.dark = false});

  final String label;

  /// On a dark background (photos).
  final bool dark;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 7.69.w),
      child: Semantics(
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSpinner(radius: 4.65.r, dark: dark),
            SizedBox(height: 1.78.h),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: dark ? AppColor.white : AppColor.ink2),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The same indicator without words, inside buttons and photos.
class AppSpinner extends StatelessWidget {
  const AppSpinner({super.key, this.radius, this.color, this.dark = false});

  final double? radius;
  final Color? color;
  final bool dark;

  @override
  Widget build(BuildContext context) =>
      CupertinoActivityIndicator(radius: radius ?? 2.9.r, color: color ?? (dark ? AppColor.white : AppColor.goldDeep));
}

/// A page that is already on screen loads something again (another day, a
/// filter): a thin line under the app bar, and what was there stays.
class LoadingLine extends StatelessWidget {
  const LoadingLine({super.key, required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      child,
      if (on)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: LinearProgressIndicator(
            minHeight: .77.r,
            color: AppColor.goldDeep,
            backgroundColor: AppColor.goldDeep.withValues(alpha: .14),
            semanticsLabel: 'Loading',
          ),
        ),
    ],
  );
}

/// The round indicator until a page's first data is in, then the page with
/// [LoadingLine]. [loading] is read from the controller [T].
class FirstLoading<T extends Listenable> extends StatefulWidget {
  const FirstLoading({super.key, required this.loading, required this.label, required this.child});

  final bool Function(T controller) loading;
  final String label;
  final Widget child;

  @override
  State<FirstLoading<T>> createState() => _FirstLoadingState<T>();
}

class _FirstLoadingState<T extends Listenable> extends State<FirstLoading<T>> {
  late final T _controller = context.read<T>();
  bool _open = false, _was = false, _on = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_look);
  }

  @override
  void dispose() {
    _controller.removeListener(_look);
    super.dispose();
  }

  /// Not in build: a quick answer can come and go between two frames.
  void _look() {
    final on = widget.loading(_controller);
    if (on == _on) return;
    _was = _was || on;
    setState(() {
      _on = on;
      _open = _open || (_was && !on);
    });
  }

  @override
  Widget build(BuildContext context) =>
      _open ? LoadingLine(on: _on, child: widget.child) : AppLoadingView(label: widget.label);
}

/// Indicator and words in one line, when there is already something on screen.
class LoadingPill extends StatelessWidget {
  const LoadingPill(this.label, {super.key, this.turning = true});

  final String label;
  final bool turning;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 4.49.w, vertical: 1.04.h),
    decoration: BoxDecoration(
      color: AppColor.white,
      borderRadius: BorderRadius.circular(AppSize.pill),
      boxShadow: AppShadow.card,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (turning)
          AppSpinner(radius: 2.6.r)
        else
          CupertinoActivityIndicator.partiallyRevealed(radius: 2.6.r, color: AppColor.goldDeep, progress: .7),
        SizedBox(width: 2.56.w),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.small.copyWith(fontWeight: FontWeight.w700, color: AppColor.ink2),
          ),
        ),
      ],
    ),
  );
}

/// Pull down to load again, with the app's own indicator.
class PullRefresh extends StatefulWidget {
  const PullRefresh({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<PullRefresh> createState() => _PullRefreshState();
}

class _PullRefreshState extends State<PullRefresh> {
  final ValueNotifier<RefreshIndicatorStatus?> _status = ValueNotifier(null);

  @override
  void dispose() {
    _status.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      RefreshIndicator.noSpinner(
        onRefresh: widget.onRefresh,
        onStatusChange: (s) {
          if (mounted) _status.value = s;
        },
        child: widget.child,
      ),
      Positioned(
        top: 1.18.h,
        left: 5.77.w,
        right: 5.77.w,
        child: IgnorePointer(
          child: ValueListenableBuilder<RefreshIndicatorStatus?>(
            valueListenable: _status,
            builder: (context, s, _) {
              final text = switch (s) {
                RefreshIndicatorStatus.drag => 'Pull to refresh',
                RefreshIndicatorStatus.armed => 'Release to refresh',
                RefreshIndicatorStatus.snap || RefreshIndicatorStatus.refresh => 'Refreshing…',
                _ => null,
              };
              return AnimatedSwitcher(
                duration: Motion.of(context, Motion.change),
                child: text == null
                    ? const SizedBox.shrink()
                    : Center(
                        key: const ValueKey('refresh'),
                        child: LoadingPill(text, turning: text == 'Refreshing…'),
                      ),
              );
            },
          ),
        ),
      ),
    ],
  );
}
