import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/extensions/routes.dart';
import '../../core/extensions/sizer.dart';
import '../parc/theme.dart';
import '../parc/widgets.dart';

/// The one app bar of the whole app: white running into soft gold, behind the
/// phone's status bar, with the title in the middle as on an iPhone. A screen
/// gives its title and, when it has them, a small heading above it and its
/// buttons.
///
///     Scaffold(appBar: CustomAppBar(title: 'Orders', eyebrow: 'FieldFlo', actions: [...]))
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    super.key,
    required this.title,
    this.eyebrow,
    this.actions,
    this.hasLeading = true,
    this.menu = false,
    this.onTap,
  });

  final String title;

  /// Small gold line above the title, e.g. the module.
  final String? eyebrow;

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
    foregroundColor: P.ink,
    backgroundColor: Colors.white,
    side: const BorderSide(color: P.line),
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
        backgroundColor: P.card,
        surfaceTintColor: Colors.transparent,
        foregroundColor: P.ink,
        centerTitle: true,
        titleSpacing: 2.56.w,
        leadingWidth: hasLeading ? 13.5.r + 5.13.w + 3.21.w : 5.77.w,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: P.cream,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        flexibleSpace: const _BarBack(),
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
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (eyebrow != null)
              Text(
                eyebrow!.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 2.3.sp,
                  height: 1.25,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                  color: P.goldText,
                ),
              ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 5.45.sp,
                height: 1.25,
                letterSpacing: -.2,
                fontWeight: FontWeight.w800,
                color: P.ink,
              ),
            ),
          ],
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

class _BarBack extends StatelessWidget {
  const _BarBack();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFFDF8EC), Color(0xFFF6E3B4)],
        stops: [0, .55, 1],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border(bottom: BorderSide(color: Color(0x66D4A843))),
      boxShadow: [BoxShadow(color: Color(0x0F0F172A), blurRadius: 14, offset: Offset(0, 5))],
    ),
    child: SizedBox.expand(),
  );
}
