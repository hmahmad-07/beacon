import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Scaffold;
import 'package:provider/provider.dart';

import '../../parc/motion.dart';
import '../../../core/resources/resources.dart';
import '../../parc/widgets.dart';
import '../../../core/controllers/connectivity_controller.dart';
import '../../../core/extensions/sizer.dart';

/// Over the whole app while the phone has no internet. It goes away by itself
/// as soon as the internet is back, and the page behind it is as it was left.
class NoInternetView extends StatelessWidget {
  const NoInternetView({super.key});

  @override
  Widget build(BuildContext context) {
    final net = context.watch<ConnectivityController>();
    return Scaffold(
      backgroundColor: AppColor.cream,
      body: CreamBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSize.buttonMax),
                child: Column(
                  children: [
                    Enter(
                      scale: .8,
                      from: Offset.zero,
                      child: _Picture(size: 46.r),
                    ),
                    SizedBox(height: 3.6.h),
                    Enter(
                      index: 1,
                      child: Text(
                        'No internet',
                        textAlign: TextAlign.center,
                        style: AppText.h1.copyWith(fontSize: 7.05.sp),
                      ),
                    ),
                    SizedBox(height: 1.2.h),
                    Enter(
                      index: 2,
                      child: Text(
                        'Check your Wi-Fi or mobile data. PARC goes on by itself as soon as you are back online.',
                        textAlign: TextAlign.center,
                        style: AppText.body.copyWith(color: AppColor.muted),
                      ),
                    ),
                    SizedBox(height: 3.6.h),
                    Enter(
                      index: 3,
                      child: SizedBox(
                        width: double.infinity,
                        child: PillButton(
                          'Try again',
                          look: ButtonLook.gold,
                          icon: CupertinoIcons.arrow_clockwise,
                          busy: net.checking,
                          onTap: net.check,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The mark of no signal on the night colour, in soft gold rings.
class _Picture extends StatelessWidget {
  const _Picture({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    Widget ring(double part, double alpha) => Container(
      width: size * part,
      height: size * part,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColor.gold.withValues(alpha: alpha * .35),
        border: Border.all(color: AppColor.gold.withValues(alpha: alpha)),
      ),
    );
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(1, .18),
          ring(.78, .3),
          Container(
            width: size * .54,
            height: size * .54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColor.night, AppColor.night2],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(color: AppColor.gold, width: AppSize.stroke),
              boxShadow: [...AppShadow.glow(AppColor.goldDeep, blur: 26, drop: 12)],
            ),
            child: Icon(CupertinoIcons.wifi_slash, size: size * .25, color: AppColor.goldLight),
          ),
        ],
      ),
    );
  }
}
