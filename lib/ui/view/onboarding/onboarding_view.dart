import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/onboarding_controller.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/onboarding_store.dart';
import '../../parc/motion.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../splash_view.dart';
import '../startup_flow.dart';

typedef _Page = ({String title, String text, Widget picture});

/// The introduction, shown only when the app is opened for the first time:
/// what it holds, in four pictures that move with the finger.
class OnboardingView extends StatefulWidget implements EdgeToEdge {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  final PageController _pages = PageController();

  static const List<_Page> _content = [
    (
      title: 'All of PARC in one app',
      text: 'Corporate Canteen, Paani, Al Azeem Foundation and Rabia Trust Hospital, together on your phone.',
      picture: _UnitsPicture(),
    ),
    (
      title: 'The whole picture first',
      text: 'Every module opens with its figures and graphs. The details are one tap further.',
      picture: _FiguresPicture(),
    ),
    (
      title: 'Know as it happens',
      text: 'A sale, a check-in or an approval reaches you as a notification, also when the app is closed.',
      picture: _NoticesPicture(),
    ),
    (
      title: 'Made for you',
      text: 'Sign in once with your employee code. You see only what you are allowed to open.',
      picture: _LoginPicture(),
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await OnboardingStore.markDone();
    if (mounted) await continueStartup(context);
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => OnboardingController(pageCount: _content.length),
    child: Consumer<OnboardingController>(
      builder: (context, ob, _) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: SplashView.night,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: SplashView.night,
          body: Stack(
            children: [
              Positioned.fill(child: _Glow(_pages)),
              SafeArea(
                child: Column(
                  children: [
                    _top(ob),
                    Expanded(flex: 20, child: _pictures(ob)),
                    Expanded(flex: 11, child: _words(ob)),
                    _button(ob),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  /// The mark, and how far one is, as lines that fill.
  Widget _top(OnboardingController ob) => Padding(
    padding: EdgeInsets.fromLTRB(6.41.w, 1.18.h, 3.85.w, 0),
    child: Row(
      children: [
        Image.asset('assets/units/parc-mark.png', height: 8.33.r, semanticLabel: 'PARC'),
        SizedBox(width: 5.w),
        for (var i = 0; i < ob.pageCount; i++)
          Expanded(
            child: Container(
              height: 1.r,
              margin: EdgeInsets.only(right: 1.6.w),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(99),
              ),
              child: AnimatedFractionallySizedBox(
                duration: Motion.of(context, const Duration(milliseconds: 420)),
                curve: Motion.curve,
                widthFactor: i <= ob.page ? 1 : 0,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: P.goldFill, borderRadius: BorderRadius.circular(99)),
                ),
              ),
            ),
          ),
        AnimatedOpacity(
          opacity: ob.isLast ? 0 : 1,
          duration: const Duration(milliseconds: 250),
          child: TextButton(
            onPressed: ob.isLast ? null : _finish,
            child: Text(
              'Skip',
              style: P.body.copyWith(color: Colors.white.withValues(alpha: .8), fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _pictures(OnboardingController ob) => PageView.builder(
    controller: _pages,
    itemCount: _content.length,
    onPageChanged: ob.setPage,
    itemBuilder: (context, i) => AnimatedBuilder(
      animation: _pages,
      builder: (context, picture) {
        final off = _offset(i);
        // A page that leaves goes a little slower, smaller and paler.
        return Opacity(
          opacity: (1 - off.abs() * .8).clamp(0, 1),
          child: Transform.translate(
            offset: Offset(off * -60, 0),
            child: Transform.scale(scale: 1 - off.abs().clamp(0, 1) * .16, child: picture),
          ),
        );
      },
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(20),
            // A fixed drawing that is only scaled, never laid out again.
            child: MediaQuery.withNoTextScaling(
              child: SizedBox(
                width: 320,
                height: 300,
                child: Enter(key: ValueKey('$i-${ob.page == i}'), scale: .9, child: _content[i].picture),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  double _offset(int i) {
    if (!_pages.hasClients || !_pages.position.haveDimensions) return 0;
    return (_pages.page ?? 0) - i;
  }

  Widget _words(OnboardingController ob) {
    final page = _content[ob.page];
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 7.69.w),
      child: AnimatedSwitcher(
        duration: Motion.of(context, const Duration(milliseconds: 320)),
        child: SingleChildScrollView(
          key: ValueKey(ob.page),
          child: Column(
            children: [
              Text(
                page.title,
                textAlign: TextAlign.center,
                style: P.h1.copyWith(fontSize: 7.7.sp, color: Colors.white),
              ),
              SizedBox(height: 1.48.h),
              Text(
                page.text,
                textAlign: TextAlign.center,
                style: P.body.copyWith(fontSize: 4.2.sp, color: Colors.white.withValues(alpha: .74)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(OnboardingController ob) => Padding(
    padding: EdgeInsets.fromLTRB(7.69.w, 1.2.h, 7.69.w, 2.6.h),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: SizedBox(
        width: double.infinity,
        child: PillButton(
          ob.isLast ? 'Get started' : 'Next',
          look: ButtonLook.gold,
          trailing: CupertinoIcons.arrow_right,
          onTap: ob.isLast
              ? _finish
              : () => _pages.nextPage(duration: const Duration(milliseconds: 480), curve: Curves.easeOutCubic),
        ),
      ),
    ),
  );
}

/// Gold and blue light on the night colour, which wanders as the pages turn.
class _Glow extends StatelessWidget {
  const _Glow(this.pages);

  final PageController pages;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: pages,
    builder: (context, _) {
      final at = pages.hasClients && pages.position.haveDimensions ? pages.page ?? 0 : 0.0;
      Widget light(Alignment place, Color color, double radius) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: place, radius: radius, colors: [color, color.withValues(alpha: 0)]),
        ),
        child: const SizedBox.expand(),
      );
      return Stack(
        children: [
          light(Alignment(1.1 - at * .7, -1 + at * .12), const Color(0x40E5B952), 1.15),
          light(Alignment(-1.1 + at * .7, .25), const Color(0x331C91B5), 1),
        ],
      );
    },
  );
}

// ------------------------------------------------------------------ pictures, drawn on 320 x 300

/// The four units around the PARC mark.
class _UnitsPicture extends StatelessWidget {
  const _UnitsPicture();

  @override
  Widget build(BuildContext context) {
    Widget logo(String key) => Container(
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: .22), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 22, offset: Offset(0, 12))],
        image: DecorationImage(image: AssetImage('assets/units/$key.png'), fit: BoxFit.cover),
      ),
    );
    Widget ring(double size) => Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: P.gold.withValues(alpha: .16)),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ring(292),
        ring(204),
        Positioned(left: 22, top: 12, child: logo('cc')),
        Positioned(right: 22, top: 12, child: logo('paani')),
        Positioned(left: 22, bottom: 12, child: logo('aa')),
        Positioned(right: 22, bottom: 12, child: logo('rth')),
        Center(
          child: Container(
            width: 104,
            height: 104,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF111111),
              border: Border.all(color: P.gold, width: 1.5),
              boxShadow: [BoxShadow(color: P.gold.withValues(alpha: .35), blurRadius: 34)],
            ),
            child: Image.asset('assets/units/parc-mark.png', height: 54),
          ),
        ),
      ],
    );
  }
}

/// White card used in the pictures.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 24, offset: Offset(0, 12))],
    ),
    child: child,
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.light, this.dark, {this.size = 46});

  _Badge.of(Section s, {this.size = 46}) : icon = s.icon, light = s.light, dark = s.dark;

  final IconData icon;
  final Color light, dark;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .32),
      gradient: LinearGradient(colors: [light, dark], begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Icon(icon, size: size * .52, color: Colors.white),
  );
}

const _title = TextStyle(fontSize: 13.5, height: 1.25, fontWeight: FontWeight.w700, color: P.ink);
const _note = TextStyle(fontSize: 11.5, height: 1.35, color: P.muted);

/// A module's first page in small: the figure, the days and how it is divided.
class _FiguresPicture extends StatelessWidget {
  const _FiguresPicture();

  static const _days = [.42, .58, .5, .74, .62, .86, 1.0];

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: 14,
        right: 14,
        top: 8,
        child: _Card(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  _Badge(CupertinoIcons.chart_bar_fill, P.goldLight, P.goldDeep, size: 40),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sales', style: _title),
                        Text('Day by day', style: _note),
                      ],
                    ),
                  ),
                  Icon(CupertinoIcons.arrow_up_right, size: 20, color: P.ok),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 104,
                child: Grow(
                  1,
                  builder: (context, v) => Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (i, d) in _days.indexed)
                        Expanded(
                          child: Container(
                            height: 104 * d * v,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              gradient: i == _days.length - 1 ? P.goldFill : null,
                              color: i == _days.length - 1 ? null : const Color(0xFFF0E2BD),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: 0,
        bottom: 0,
        width: 176,
        child: _Card(
          child: Row(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: Grow(1, builder: (context, v) => CustomPaint(painter: _SmallRing(v))),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Stock', style: _title),
                    Text('What it is', style: _note),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        right: 0,
        bottom: 14,
        width: 132,
        child: _Card(
          child: Row(
            children: [
              _Badge.of(Section.whatsapp, size: 36),
              const SizedBox(width: 10),
              const Expanded(child: Text('WhatsApp', style: _title, maxLines: 1)),
            ],
          ),
        ),
      ),
    ],
  );
}

class _SmallRing extends CustomPainter {
  const _SmallRing(this.grown);

  final double grown;

  @override
  void paint(Canvas canvas, Size size) {
    final arc = (Offset.zero & size).deflate(5);
    var at = -1.57;
    for (final (part, color) in const [(.5, P.gold), (.3, Color(0xFF1C91B5)), (.2, Color(0xFF0F766E))]) {
      final sweep = 6.283 * part * grown;
      canvas.drawArc(
        arc,
        at,
        sweep - .08 * grown,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = color,
      );
      at += sweep;
    }
  }

  @override
  bool shouldRepaint(_SmallRing old) => old.grown != grown;
}

/// Three notifications, the newest in front.
class _NoticesPicture extends StatelessWidget {
  const _NoticesPicture();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final (i, (section, icon, title, note)) in const [
        (Section.fieldflo, CupertinoIcons.square_arrow_left, 'Checked in', 'Field staff, 9:03 AM'),
        (Section.costing, CupertinoIcons.checkmark_circle, 'Order confirmed', 'Corporate Canteen, 250 guests'),
        (Section.alazeem, CupertinoIcons.checkmark_rectangle_fill, 'Checklist complete', 'Al Azeem, every task done'),
      ].indexed)
        Padding(
          padding: EdgeInsets.only(left: i.isOdd ? 28 : 0, right: i.isOdd ? 0 : 28, bottom: i == 2 ? 0 : 14),
          child: _Card(
            child: Row(
              children: [
                _Badge(icon, section.light, section.dark, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: _title),
                      Text(note, style: _note),
                    ],
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: P.goldDeep),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

/// One login that opens the person's own modules.
class _LoginPicture extends StatelessWidget {
  const _LoginPicture();

  @override
  Widget build(BuildContext context) {
    Widget line(String text, {bool open = true}) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Icon(
            open ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.lock_fill,
            size: 20,
            color: open ? P.ok : const Color(0xFFB6BCC7),
          ),
          const SizedBox(width: 10),
          Text(text, style: _title.copyWith(color: open ? P.ink : const Color(0xFF9AA2B1))),
        ],
      ),
    );
    return Center(
      child: SizedBox(
        width: 250,
        child: _Card(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: P.goldFill,
                      boxShadow: [BoxShadow(color: P.gold.withValues(alpha: .4), blurRadius: 16)],
                    ),
                    child: const Icon(CupertinoIcons.person_fill, color: P.night, size: 28),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Your account', style: _title),
                        Text('One login for everything', style: _note),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(color: P.line),
              line('FieldFlo'),
              line('Costing'),
              line('HR', open: false),
            ],
          ),
        ),
      ),
    );
  }
}
