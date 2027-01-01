import 'package:flutter/painting.dart';

import '../extensions/sizer.dart';
import 'app_colors.dart';

/// The text styles of the app. Sizes follow the phone (sizer.dart).
abstract final class AppText {
  /// Named in every style, because iOS widgets bring a font of their own.
  static const font = 'PlusJakartaSans';

  static TextStyle get h1 => TextStyle(
    fontFamily: font,
    fontSize: 7.69.sp,
    height: 1.2,
    fontWeight: FontWeight.w800,
    letterSpacing: -.5,
    color: AppColor.ink,
  );
  static TextStyle get h2 => TextStyle(
    fontFamily: font,
    fontSize: 5.45.sp,
    height: 1.25,
    fontWeight: FontWeight.w800,
    letterSpacing: -.2,
    color: AppColor.ink,
  );
  static TextStyle get title =>
      TextStyle(fontFamily: font, fontSize: 4.65.sp, height: 1.3, fontWeight: FontWeight.w700, color: AppColor.ink);
  static TextStyle get body => TextStyle(fontFamily: font, fontSize: 4.2.sp, height: 1.45, color: AppColor.ink2);
  static TextStyle get small =>
      TextStyle(fontFamily: font, fontSize: 3.32.sp, height: 1.4, fontWeight: FontWeight.w400, color: AppColor.muted);
}
