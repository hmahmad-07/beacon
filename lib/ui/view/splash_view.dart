import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/extensions/routes.dart';
import '../../core/utils/onboarding_store.dart';
import '../parc/theme.dart';
import 'onboarding/onboarding_view.dart';
import 'startup_flow.dart';

/// The first screen. It starts exactly like the phone's own launch screen (the
/// mark on the night colour), then the name and a gold line come in.
class SplashView extends StatefulWidget implements EdgeToEdge {
  const SplashView({super.key});

  /// Colour of the phone's launch screen (launch_colors.xml, LaunchScreen).
  static const night = Color(0xFF0B0E17);

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

  Animation<double> _part(double from, double to) => CurvedAnimation(
    parent: _run,
    curve: Interval(from, to, curve: Curves.easeOutCubic),
  );

  late final Animation<double> _name = _part(.12, .55), _line = _part(.3, 1), _glow = _part(0, .6);

  @override
  void initState() {
    super.initState();
    // The phone's launch screen stays until the mark can be drawn, so it never
    // blinks.
    WidgetsBinding.instance.deferFirstFrame();
  }

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    Future.any([
      precacheImage(const AssetImage('assets/units/parc-mark.png'), context),
      Future<void>.delayed(const Duration(milliseconds: 600)),
    ]).whenComplete(() {
      WidgetsBinding.instance.allowFirstFrame();
      if (!mounted) return;
      _run.forward().whenComplete(_open);
      // Ready for the introduction.
      for (final unit in ['cc', 'paani', 'aa', 'rth']) {
        unawaited(precacheImage(AssetImage('assets/units/$unit.png'), context));
      }
    });
  }

  Future<void> _open() async {
    final seen = await OnboardingStore.isDone();
    if (!mounted) return;
    if (seen) {
      await continueStartup(context);
    } else {
      AppRoutes.pushAndRemoveAll(const OnboardingView());
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: SplashView.night,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: Scaffold(
      backgroundColor: SplashView.night,
      body: AnimatedBuilder(
        animation: _run,
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: _glow.value,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(radius: .8, colors: [Color(0x2EE5B952), Color(0x00E5B952)]),
                ),
              ),
            ),
            Center(
              child: Transform.translate(
                offset: Offset(0, -46 * _name.value),
                child: Image.asset('assets/units/parc-mark.png', height: 118, semanticLabel: 'PARC'),
              ),
            ),
            Center(
              child: Transform.translate(
                offset: Offset(0, 62 + 14 * (1 - _name.value)),
                child: Opacity(
                  opacity: _name.value,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'PARC',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 34,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 9,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ShaderMask(
                        shaderCallback: P.goldFill.createShader,
                        child: const Text(
                          'Enterprise in service of life',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Align(
              alignment: const Alignment(0, .86),
              child: Semantics(
                label: 'Loading',
                child: Container(
                  width: 120,
                  height: 3,
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .1 * _name.value),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: _line.value,
                    child: DecoratedBox(
                      decoration: BoxDecoration(gradient: P.goldFill, borderRadius: BorderRadius.circular(99)),
                      child: const SizedBox.expand(),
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
}
