import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/extensions/routes.dart';
import '../../core/extensions/sizer.dart';
import '../../core/utils/onboarding_store.dart';
import '../../core/resources/resources.dart';
import '../parc/motion.dart';
import 'onboarding/onboarding_view.dart';
import 'startup_flow.dart';

/// The first screen. It starts exactly like the phone's own launch screen (the
/// mark on the night colour), then the name and a gold line come in.
class SplashView extends StatefulWidget implements EdgeToEdge {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this, duration: Motion.splash);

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
      precacheImage(const AssetImage(AppImage.mark), context),
      Future<void>.delayed(Motion.splashWait),
    ]).whenComplete(() {
      WidgetsBinding.instance.allowFirstFrame();
      if (!mounted) return;
      _run.forward().whenComplete(_open);
      // Ready for the introduction.
      for (final unit in AppImage.units) {
        unawaited(precacheImage(AssetImage(unit), context));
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
      statusBarColor: AppColor.transparent,
      systemNavigationBarColor: AppColor.launch,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: Scaffold(
      backgroundColor: AppColor.launch,
      body: AnimatedBuilder(
        animation: _run,
        builder: (context, _) => Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: _glow.value,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(radius: .8, colors: [AppColor.goldGlow18, AppColor.goldGlow0]),
                ),
              ),
            ),
            Center(
              child: Transform.translate(
                offset: Offset(0, -14.74.r * _name.value),
                child: Image.asset(AppImage.mark, height: AppSize.launchMark, semanticLabel: 'PARC'),
              ),
            ),
            Center(
              child: Transform.translate(
                offset: Offset(0, 19.87.r + 4.49.r * (1 - _name.value)),
                child: Opacity(
                  opacity: _name.value,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'PARC',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontSize: 10.9.sp,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.88.r,
                          color: AppColor.white,
                        ),
                      ),
                      SizedBox(height: 1.92.r),
                      ShaderMask(
                        shaderCallback: AppGradient.gold.createShader,
                        child: Text(
                          'Enterprise in service of life',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(fontSize: 4.49.sp, fontWeight: FontWeight.w600, color: AppColor.white),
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
                  width: 38.46.r,
                  height: 0.96.r,
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: AppColor.white.withValues(alpha: .1 * _name.value),
                    borderRadius: BorderRadius.circular(AppSize.pill),
                  ),
                  child: FractionallySizedBox(
                    widthFactor: _line.value,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppGradient.gold,
                        borderRadius: BorderRadius.circular(AppSize.pill),
                      ),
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
