import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/controllers/onboarding_controller.dart';
import '../../../core/extensions/routes.dart';
import '../../../core/extensions/sizer.dart';
import '../../../core/utils/onboarding_store.dart';
import '../../parc/theme.dart';
import '../../parc/widgets.dart';
import '../splash_view.dart';
import '../startup_flow.dart';

typedef _Page = ({String title, String text, Widget picture});

/// First-run introduction, shown once after the splash: a picture of the app
/// on the night colour, and what it means below it.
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
      title: 'Every module, one tap away',
      text: 'Field visits, checklists, phones, costing, sales, stock and staff. Open a module and see its day.',
      picture: _ModulesPicture(),
    ),
    (
      title: 'Know as it happens',
      text: 'A check-in, an order or an approval reaches you as a notification, also when the app is closed.',
      picture: _NoticesPicture(),
    ),
    (
      title: 'Made for you',
      text: 'Sign in once with your employee code. You see only the modules you are allowed to open.',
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
          systemNavigationBarColor: P.cream,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: SplashView.night,
          body: Column(
            children: [
              Expanded(flex: 19, child: _pictures(ob)),
              Expanded(flex: 11, child: _words(ob)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _pictures(OnboardingController ob) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(center: Alignment.topRight, radius: 1.3, colors: [Color(0x38E5B952), Color(0x00E5B952)]),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.bottomLeft,
          radius: 1.1,
          colors: [Color(0x331C91B5), Color(0x001C91B5)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(5.77.w, 1.18.h, 3.21.w, 0),
              child: Row(
                children: [
                  Image.asset('assets/units/parc-mark.png', height: 8.33.r, semanticLabel: 'PARC'),
                  const Spacer(),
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
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _content.length,
                onPageChanged: ob.setPage,
                itemBuilder: (context, i) => Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      // A fixed drawing that is only scaled, never laid out again.
                      child: MediaQuery.withNoTextScaling(
                        child: SizedBox(width: 320, height: 300, child: _content[i].picture),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _words(OnboardingController ob) {
    final page = _content[ob.page];
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: P.cream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(9.62.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(7.05.w, 3.55.h, 7.05.w, 2.37.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  layoutBuilder: (current, previous) =>
                      Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
                  child: SingleChildScrollView(
                    key: ValueKey(ob.page),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(page.title, style: P.h1.copyWith(fontSize: 8.33.sp)),
                        SizedBox(height: 1.48.h),
                        Text(page.text, style: P.body.copyWith(fontSize: 4.49.sp)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 1.48.h),
              Row(
                children: [
                  for (var i = 0; i < ob.pageCount; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      margin: EdgeInsets.only(right: 1.6.w),
                      width: i == ob.page ? 7.69.r : 2.24.r,
                      height: 2.24.r,
                      decoration: BoxDecoration(
                        color: i == ob.page ? P.goldDeep : const Color(0xFFD9D4C7),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  const Spacer(),
                  PillButton(
                    ob.isLast ? 'Get started' : 'Next',
                    look: ob.isLast ? ButtonLook.gold : ButtonLook.dark,
                    trailing: CupertinoIcons.arrow_right,
                    onTap: ob.isLast
                        ? _finish
                        : () =>
                              _pages.nextPage(duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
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

  _Badge.of(Section s) : icon = s.icon, light = s.light, dark = s.dark, size = 46;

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

/// A piece of Home: six module tiles.
class _ModulesPicture extends StatelessWidget {
  const _ModulesPicture();

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    runAlignment: WrapAlignment.center,
    spacing: 12,
    runSpacing: 12,
    children: [
      for (final (label, badge) in [
        ('FieldFlo', _Badge.of(Section.fieldflo)),
        ('Al Azeem', _Badge.of(Section.alazeem)),
        ('CorpGuard', _Badge.of(Section.corpguard)),
        ('Costing', _Badge.of(Section.costing)),
        ('Sales', const _Badge(CupertinoIcons.chart_bar_fill, Color(0xFF38BDF8), Color(0xFF1D4ED8))),
        ('Inventory', const _Badge(CupertinoIcons.cube_box_fill, Color(0xFFE5B952), Color(0xFFA5741D))),
      ])
        SizedBox(
          width: 98,
          child: _Card(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
            child: Column(
              children: [
                badge,
                const SizedBox(height: 10),
                Text(label, maxLines: 1, style: _title),
              ],
            ),
          ),
        ),
    ],
  );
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
