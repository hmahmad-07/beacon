import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/extensions/routes.dart';
import '../../core/extensions/sizer.dart';
import '../../core/resources/resources.dart';
import '../parc/widgets.dart';

/// The one app bar of the whole app: one title in the middle, as on an iPhone,
/// and the screen's buttons. It has no colour of its own, so the page's curves
/// ([CreamBackdrop]) run through it into the body.
///
///     Scaffold(appBar: CustomAppBar(title: 'Orders', actions: [...]))
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.actions,
    this.hasLeading = true,
    this.menu = false,
    this.onTap,
  });

  final String title;

  /// [RoundIcon]s or [IconButton]s; both take the bar's look by themselves.
  final List<Widget>? actions;
  final bool hasLeading;

  /// The menu button that opens the drawer, instead of Back.
  final bool menu;

  /// Instead of going back.
  final VoidCallback? onTap;

  static double get height => 20.2.r;

  /// [IconButton]s look like [RoundIcon].
  static ButtonStyle get _round => IconButton.styleFrom(
    foregroundColor: AppColor.ink,
    backgroundColor: AppColor.white,
    side: const BorderSide(color: AppColor.line),
    fixedSize: Size.square(13.5.r),
    minimumSize: Size.square(13.5.r),
    iconSize: 6.1.r,
    padding: EdgeInsets.zero,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: OnBar(
      child: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: height,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: AppColor.transparent,
        surfaceTintColor: AppColor.transparent,
        foregroundColor: AppColor.ink,
        centerTitle: true,
        titleSpacing: 2.56.w,
        leadingWidth: hasLeading ? 13.5.r + 5.13.w + 3.21.w : 5.77.w,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: AppColor.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: AppColor.cream,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        leading: hasLeading
            ? Padding(
                padding: EdgeInsets.only(left: 5.13.w, right: 3.21.w),
                child: Center(
                  child: Builder(
                    builder: (context) => menu
                        ? RoundIcon(
                            CupertinoIcons.line_horizontal_3,
                            tooltip: 'Menu',
                            onTap: onTap ?? () => Scaffold.of(context).openDrawer(),
                          )
                        : RoundIcon(CupertinoIcons.back, tooltip: 'Back', onTap: onTap ?? () => AppRoutes.pop()),
                  ),
                ),
              )
            : null,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 5.45.sp,
            height: 1.25,
            letterSpacing: -.2,
            fontWeight: FontWeight.w800,
            color: AppColor.ink,
          ),
        ),
        actions: [
          for (final a in actions ?? const <Widget>[])
            if (a is! SizedBox) ...[
              SizedBox(width: 2.24.w),
              Center(
                child: IconButtonTheme(
                  data: IconButtonThemeData(style: _round),
                  child: a,
                ),
              ),
            ],
          SizedBox(width: 5.13.w),
        ],
      ),
    ),
  );
}
