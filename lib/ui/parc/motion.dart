import 'package:flutter/material.dart';

import '../../core/extensions/sizer.dart';
import 'widgets.dart';
import '../../core/resources/resources.dart';

/// The app's movements. Every one of them runs once and stops, and none of
/// them runs when the phone is set to "remove animations".
abstract final class Motion {
  static const page = Duration(milliseconds: 360);
  static const enter = Duration(milliseconds: 460);
  static const grow = Duration(milliseconds: 900);
  static const press = Duration(milliseconds: 130);
  static const change = Duration(milliseconds: 260);

  /// The first screen: at most this long for its picture, then its run.
  static const splashWait = Duration(milliseconds: 600), splash = Duration(milliseconds: 1900);

  /// How long a banner stays, and a chat waits before it looks for new messages.
  static const banner = Duration(seconds: 5), poll = Duration(seconds: 20);

  /// After Home opens, before the app asks about a new version.
  static const calm = Duration(seconds: 6);

  /// A light over a button, and a bell that rings.
  static const sheen = Duration(milliseconds: 1500), swing = Duration(milliseconds: 900);
  static const curve = Curves.easeOutCubic;

  static bool off(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [time], or nothing when the phone wants no animations.
  static Duration of(BuildContext context, Duration time) => off(context) ? Duration.zero : time;
}

/// Fades and slides its child in when it first appears; [index] makes the
/// things on a page follow each other.
class Enter extends StatefulWidget {
  const Enter({
    super.key,
    required this.child,
    this.index = 0,
    this.from = const Offset(0, 26),
    this.scale = 1,
    this.play = true,
  });

  final Widget child;
  final int index;

  /// Where it starts, in pixels from its place.
  final Offset from;

  /// The size it starts with.
  final double scale;

  /// False shows it at once.
  final bool play;

  @override
  State<Enter> createState() => _EnterState();
}

class _EnterState extends State<Enter> with SingleTickerProviderStateMixin {
  late final int _wait = widget.index.clamp(0, 10) * 55;
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: Motion.enter + Duration(milliseconds: _wait),
  );
  late final Animation<double> _in = CurvedAnimation(
    parent: _run,
    curve: Interval(_wait / _run.duration!.inMilliseconds, 1, curve: Motion.curve),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.play || Motion.off(context)) {
      _run.value = 1;
    } else {
      _run.forward();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _in,
    child: AnimatedBuilder(
      animation: _in,
      builder: (context, child) {
        final left = 1 - _in.value;
        return Transform.translate(
          offset: widget.from * left,
          child: widget.scale == 1 ? child : Transform.scale(scale: 1 - (1 - widget.scale) * left, child: child),
        );
      },
      child: widget.child,
    ),
  );
}

/// The parts of a page, one after another. Plain gaps are left as they are.
List<Widget> entering(List<Widget> children, {int start = 0, Offset from = const Offset(0, 26)}) {
  var i = start;
  Widget? before;
  final shown = <Widget>[];
  for (var c in children) {
    if (c is Heading && c.top == null) {
      // A card already has space under it.
      if (before == null) {
        c = Heading.after(c, 0);
      } else if (before is! Flush && before is! SizedBox && before is! IntrinsicHeight && before is! Row) {
        c = Heading.after(c, .89.h);
      }
    }
    before = c;
    shown.add(c is SizedBox && c.child == null ? c : Enter(index: i++, from: from, child: c));
  }
  return shown;
}

/// A widget without space of its own under it.
abstract interface class Flush {}

/// Gets a little smaller while a finger is on it.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.on = true, this.scale = .97});

  final Widget child;
  final bool on;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (mounted && _down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.on ? (_) => _set(true) : null,
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _down && widget.on ? widget.scale : 1,
      duration: Motion.of(context, Motion.press),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// Runs from 0 to [value], and from the old value to the new one later.
class Grow extends StatelessWidget {
  const Grow(this.value, {super.key, required this.builder});

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value),
    duration: Motion.of(context, Motion.grow),
    curve: Motion.curve,
    builder: (context, v, _) => builder(context, v),
  );
}

/// A number that counts up: "PKR 1,489,660", "82%", "2.4M". Anything else
/// (a time, a name, "2h 05m") is shown as it is.
class CountUp extends StatelessWidget {
  const CountUp(this.text, {super.key, required this.builder});

  final String text;
  final Widget Function(BuildContext context, String text) builder;

  static final _number = RegExp(r'^(PKR )?(\d[\d,]*)(\.\d+)?(%|K|M)?$');

  @override
  Widget build(BuildContext context) {
    final m = _number.firstMatch(text);
    if (m == null) return builder(context, text);
    final decimals = (m[3]?.length ?? 1) - 1;
    final end = double.parse('${m[2]!.replaceAll(',', '')}${m[3] ?? ''}');
    final commas = m[2]!.contains(',');
    return Grow(
      end,
      builder: (context, v) {
        if (v == end) return builder(context, text);
        final parts = v.toStringAsFixed(decimals).split('.');
        final whole = commas ? parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',') : parts[0];
        return builder(context, '${m[1] ?? ''}$whole${parts.length > 1 ? '.${parts[1]}' : ''}${m[4] ?? ''}');
      },
    );
  }
}

/// One soft gold light that passes over a dark card when it appears.
class Sheen extends StatefulWidget {
  const Sheen({super.key});

  @override
  State<Sheen> createState() => _SheenState();
}

class _SheenState extends State<Sheen> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this, duration: Motion.sheen);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    Motion.off(context) ? _run.value = 1 : _run.forward();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _run,
      builder: (context, _) {
        if (_run.isCompleted) return const SizedBox.shrink();
        final x = -2.6 + 5.2 * Curves.easeInOut.transform(_run.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(x - .8, -.6),
              end: Alignment(x + .8, .6),
              colors: const [AppColor.goldLight0, AppColor.goldLight20, AppColor.goldLight0],
            ),
          ),
          child: const SizedBox.expand(),
        );
      },
    ),
  );
}

/// Swings its child like a bell, at the start and whenever [count] grows.
class Swing extends StatefulWidget {
  const Swing({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<Swing> createState() => _SwingState();
}

class _SwingState extends State<Swing> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this, duration: Motion.swing);
  late final Animation<double> _turn = TweenSequence<double>([
    for (final (a, b) in const [(0.0, .05), (.05, -.045), (-.045, .03), (.03, -.015), (-.015, 0.0)])
      TweenSequenceItem(
        tween: Tween(begin: a, end: b),
        weight: 1,
      ),
  ]).animate(_run);
  int _seen = 0;

  void _check() {
    if (widget.count > _seen && !Motion.off(context)) _run.forward(from: 0);
    _seen = widget.count;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check();
  }

  @override
  void didUpdateWidget(Swing old) {
    super.didUpdateWidget(old);
    _check();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(turns: _turn, child: widget.child);
}
