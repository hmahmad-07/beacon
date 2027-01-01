import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/onboarding_controller.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/onboarding_store.dart';
import '../../parc/motion.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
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
          statusBarColor: AppColor.transparent,
          systemNavigationBarColor: AppColor.launch,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: AppColor.launch,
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
        Image.asset(AppImage.mark, height: 8.33.r, semanticLabel: 'PARC'),
        SizedBox(width: 5.w),
        for (var i = 0; i < ob.pageCount; i++)
          Expanded(
            child: Container(
              height: 1.r,
              margin: EdgeInsets.only(right: 1.6.w),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: AppColor.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(AppSize.pill),
              ),
              child: AnimatedFractionallySizedBox(
                duration: Motion.of(context, Motion.enter),
                curve: Motion.curve,
                widthFactor: i <= ob.page ? 1 : 0,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppGradient.gold,
                    borderRadius: BorderRadius.circular(AppSize.pill),
                  ),
                ),
              ),
            ),
          ),
        AnimatedOpacity(
          opacity: ob.isLast ? 0 : 1,
          duration: Motion.change,
          child: TextButton(
            onPressed: ob.isLast ? null : _finish,
            child: Text(
              'Skip',
              style: AppText.body.copyWith(color: AppColor.white.withValues(alpha: .8), fontWeight: FontWeight.w700),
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
            offset: Offset(off * -19.23.r, 0),
            child: Transform.scale(scale: 1 - off.abs().clamp(0, 1) * .16, child: picture),
          ),
        );
      },
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: EdgeInsets.all(6.41.r),
            // A fixed drawing that is only scaled, never laid out again.
            child: MediaQuery.withNoTextScaling(
              child: SizedBox(
                width: 102.56.r,
                height: 96.15.r,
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
        duration: Motion.of(context, Motion.page),
        child: SingleChildScrollView(
          key: ValueKey(ob.page),
          child: Column(
            children: [
              Text(
                page.title,
                textAlign: TextAlign.center,
                style: AppText.h1.copyWith(fontSize: 7.7.sp, color: AppColor.white),
              ),
              SizedBox(height: 1.48.h),
              Text(
                page.text,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(fontSize: 4.2.sp, color: AppColor.white.withValues(alpha: .74)),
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
      constraints: const BoxConstraints(maxWidth: AppSize.buttonMax),
      child: SizedBox(
        width: double.infinity,
        child: PillButton(
          ob.isLast ? 'Get started' : 'Next',
          look: ButtonLook.gold,
          trailing: CupertinoIcons.arrow_right,
          onTap: ob.isLast ? _finish : () => _pages.nextPage(duration: Motion.enter, curve: Motion.curve),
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
          light(Alignment(1.1 - at * .7, -1 + at * .12), AppColor.goldGlow25, 1.15),
          light(Alignment(-1.1 + at * .7, .25), AppColor.paani20, 1),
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
    Widget logo(String unit) => Container(
      width: 29.49.r,
      height: 29.49.r,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.33.r),
        border: Border.all(color: AppColor.white.withValues(alpha: .22), width: AppSize.stroke),
        boxShadow: AppShadow.deep,
        image: DecorationImage(image: AssetImage(unit), fit: BoxFit.cover),
      ),
    );
    Widget ring(double size) => Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColor.gold.withValues(alpha: .16)),
        ),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ring(93.59.r),
        ring(65.38.r),
        Positioned(left: 7.05.r, top: 3.85.r, child: logo(AppImage.cc)),
        Positioned(right: 7.05.r, top: 3.85.r, child: logo(AppImage.paani)),
        Positioned(left: 7.05.r, bottom: 3.85.r, child: logo(AppImage.aa)),
        Positioned(right: 7.05.r, bottom: 3.85.r, child: logo(AppImage.rth)),
        Center(
          child: Container(
            width: 33.33.r,
            height: 33.33.r,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColor.black,
              border: Border.all(color: AppColor.gold, width: AppSize.stroke),
              boxShadow: AppShadow.glow(AppColor.gold, alpha: .35, blur: 34, drop: 0),
            ),
            child: Image.asset(AppImage.mark, height: 17.31.r),
          ),
        ),
      ],
    );
  }
}

/// White card used in the pictures.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? EdgeInsets.all(4.49.r),
    decoration: BoxDecoration(
      color: AppColor.white,
      borderRadius: BorderRadius.circular(6.41.r),
      boxShadow: AppShadow.onNight,
    ),
    child: child,
  );
}

class _Badge extends StatelessWidget {
  const _Badge(this.icon, this.light, this.dark, {required this.size});

  _Badge.of(Section s, {required this.size}) : icon = s.icon, light = s.light, dark = s.dark;

  final IconData icon;
  final Color light, dark;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .32),
      gradient: AppGradient.slant(light, dark),
    ),
    child: Icon(icon, size: size * .52, color: AppColor.white),
  );
}

TextStyle get _title => TextStyle(fontSize: 4.2.sp, height: 1.25, fontWeight: FontWeight.w700, color: AppColor.ink);
TextStyle get _note => TextStyle(fontSize: 3.03.sp, height: 1.35, color: AppColor.muted);

/// A module's first page in small: the figure, the days and how it is divided.
class _FiguresPicture extends StatelessWidget {
  const _FiguresPicture();

  static const _days = [.42, .58, .5, .74, .62, .86, 1.0];

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: 4.49.r,
        right: 4.49.r,
        top: 2.56.r,
        child: _Card(
          padding: EdgeInsets.all(5.77.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Badge(CupertinoIcons.chart_bar_fill, AppColor.goldLight, AppColor.goldDeep, size: 12.82.r),
                  SizedBox(width: 3.85.r),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sales', style: _title),
                        Text('Day by day', style: _note),
                      ],
                    ),
                  ),
                  Icon(CupertinoIcons.arrow_up_right, size: 6.41.r, color: AppColor.ok),
                ],
              ),
              SizedBox(height: 5.77.r),
              SizedBox(
                height: 33.33.r,
                child: Grow(
                  1,
                  builder: (context, v) => Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final (i, d) in _days.indexed)
                        Expanded(
                          child: Container(
                            height: 33.33.r * d * v,
                            margin: EdgeInsets.symmetric(horizontal: 1.6.r),
                            decoration: BoxDecoration(
                              gradient: i == _days.length - 1 ? AppGradient.gold : null,
                              color: i == _days.length - 1 ? null : AppColor.goldBar,
                              borderRadius: BorderRadius.vertical(top: Radius.circular(2.24.r)),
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
        width: 53.r,
        child: _Card(
          child: Row(
            children: [
              SizedBox(
                width: 17.31.r,
                height: 17.31.r,
                child: Grow(1, builder: (context, v) => CustomPaint(painter: _SmallRing(v))),
              ),
              SizedBox(width: 3.85.r),
              Expanded(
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
        bottom: 4.49.r,
        width: 46.8.r,
        child: _Card(
          child: Row(
            children: [
              _Badge.of(Section.whatsapp, size: 11.54.r),
              SizedBox(width: 3.21.r),
              Expanded(child: Text('WhatsApp', style: _title, maxLines: 1)),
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
    final arc = (Offset.zero & size).deflate(1.6.r);
    var at = -1.57;
    for (final (part, color) in const [(.5, AppColor.gold), (.3, AppColor.paani), (.2, AppColor.teal)]) {
      final sweep = 6.283 * part * grown;
      canvas.drawArc(
        arc,
        at,
        sweep - .08 * grown,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.21.r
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
          padding: EdgeInsets.only(
            left: i.isOdd ? 8.97.r : 0,
            right: i.isOdd ? 0 : 8.97.r,
            bottom: i == 2 ? 0 : 4.49.r,
          ),
          child: _Card(
            child: Row(
              children: [
                _Badge(icon, section.light, section.dark, size: 13.46.r),
                SizedBox(width: 3.85.r),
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
                  width: 2.56.r,
                  height: 2.56.r,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColor.goldDeep),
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
      padding: EdgeInsets.only(top: 3.85.r),
      child: Row(
        children: [
          Icon(
            open ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.lock_fill,
            size: 6.41.r,
            color: open ? AppColor.ok : AppColor.locked,
          ),
          SizedBox(width: 3.21.r),
          Text(text, style: _title.copyWith(color: open ? AppColor.ink : AppColor.lockedText)),
        ],
      ),
    );
    return Center(
      child: SizedBox(
        width: 80.13.r,
        child: _Card(
          padding: EdgeInsets.all(7.05.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 16.03.r,
                    height: 16.03.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradient.gold,
                      boxShadow: AppShadow.glow(AppColor.gold, alpha: .4, blur: 16, drop: 0),
                    ),
                    child: Icon(CupertinoIcons.person_fill, color: AppColor.night, size: 8.97.r),
                  ),
                  SizedBox(width: 4.49.r),
                  Expanded(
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
              SizedBox(height: 2.56.r),
              Divider(color: AppColor.line),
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
